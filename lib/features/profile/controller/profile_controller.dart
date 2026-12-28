import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/age/age_calculator.dart';
import '../../../core/cloudinary/cloudinary_service.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/state/screen_status.dart';
import '../../../core/state/ui_message.dart';
import '../../../core/validators/validators.dart';
import '../../auth/controller/auth_controller.dart';
import '../../auth/model/private_user_model.dart';
import '../model/profile_model.dart';
import '../repository/firebase_profile_repository.dart';

/// Controller for the Profile screen.
class ProfileController extends GetxController {
  ProfileController(
    this._repository,
    this._session,
    this._cloudinary, {
    Future<String?> Function()? pickImagePath,
  }) : _pickImagePath = pickImagePath ?? _pickFromGallery;

  final ProfileRepository _repository;
  final AuthController _session;
  final CloudinaryService _cloudinary;
  final Future<String?> Function() _pickImagePath;

  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController bioController = TextEditingController();

  final Rx<ScreenStatus> status = ScreenStatus.loading.obs;
  final RxBool editing = false.obs;
  final RxBool submitting = false.obs;
  final RxBool uploadingPhoto = false.obs;
  final RxMap<String, String> fieldErrors = <String, String>{}.obs;
  final RxString errorMessage = ''.obs;
  final RxString selectedGender = ''.obs;
  final RxSet<String> selectedInterests = <String>{}.obs;
  final RxInt age = 0.obs;
  final RxString avatarUrl = ''.obs;
  final RxString avatarPublicId = ''.obs;

  /// Local photo chosen on the phone. It uploads only on save.
  final RxString pendingPhotoPath = ''.obs;
  final RxString displayName = 'You'.obs;
  final Rxn<UiMessage> message = Rxn<UiMessage>();

  int _messageSeq = 0;

  static Future<String?> _pickFromGallery() async {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );
    return file?.path;
  }

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  @override
  void onClose() {
    fullNameController.dispose();
    cityController.dispose();
    bioController.dispose();
    super.onClose();
  }

  Future<void> loadProfile() async {
    status.value = ScreenStatus.loading;
    errorMessage.value = '';
    fieldErrors.clear();
    pendingPhotoPath.value = '';
    final PrivateUserModel? user = _session.user.value;
    if (user == null) {
      errorMessage.value = ErrorMessages.sessionExpired;
      status.value = ScreenStatus.error;
      return;
    }
    age.value = user.dateOfBirth == null
        ? 0
        : AgeCalculator.age(user.dateOfBirth!);
    try {
      final ProfileModel? profile = await _repository.fetchProfile(user.id);
      if (isClosed) return;
      if (profile != null) {
        fullNameController.text = profile.fullName;
        cityController.text = profile.city;
        bioController.text = profile.bio;
        selectedGender.value = profile.gender;
        selectedInterests.assignAll(profile.interests);
        avatarUrl.value = profile.avatarUrl;
        avatarPublicId.value = profile.avatarPublicId;
        age.value = profile.age;
        displayName.value = profile.fullName;
        editing.value = !profile.isComplete;
      } else {
        fullNameController.clear();
        cityController.clear();
        bioController.clear();
        selectedGender.value = '';
        selectedInterests.clear();
        avatarUrl.value = '';
        avatarPublicId.value = '';
        displayName.value = 'You';
        editing.value = true;
      }
      status.value = ScreenStatus.success;
    } on AppException catch (e) {
      errorMessage.value = e.message;
      status.value = ScreenStatus.error;
    } catch (_) {
      errorMessage.value = ErrorMessages.profileLoad;
      status.value = ScreenStatus.error;
    }
  }

  void startEditing() {
    if (submitting.value || uploadingPhoto.value) return;
    editing.value = true;
  }

  /// Closes edit mode and reloads the saved profile.
  Future<void> cancelEditing() async {
    if (submitting.value || uploadingPhoto.value) return;
    await loadProfile();
  }

  void selectGender(String value) {
    selectedGender.value = value;
    _setFieldError('gender', Validators.gender(value));
  }

  void toggleInterest(String interest) {
    if (selectedInterests.contains(interest)) {
      selectedInterests.remove(interest);
    } else {
      selectedInterests.add(interest);
    }
    _setFieldError(
      'interests',
      Validators.interests(selectedInterests.toList()),
    );
  }

  /// Pick a photo from the phone. It shows as a preview.
  /// The upload starts only when the user taps Save changes.
  Future<void> pickPhoto() async {
    if (submitting.value || uploadingPhoto.value) return;
    String? path;
    try {
      path = await _pickImagePath();
    } catch (_) {
      _emit(ErrorMessages.photoPick);
      return;
    }
    if (path == null || path.isEmpty) return;
    if (isClosed) return;
    pendingPhotoPath.value = path;
  }

  Future<void> saveProfile() async {
    if (submitting.value) return;
    final PrivateUserModel? user = _session.user.value;
    if (user == null) {
      _emit(ErrorMessages.sessionExpired);
      return;
    }

    final Map<String, String> errors = <String, String>{};
    void check(String key, String? value) {
      if (value != null) errors[key] = value;
    }

    check('fullName', Validators.fullName(fullNameController.text));
    check('gender', Validators.gender(selectedGender.value));
    check('city', Validators.city(cityController.text));
    check('bio', Validators.bio(bioController.text));
    check('interests', Validators.interests(selectedInterests.toList()));
    fieldErrors.clear();
    fieldErrors.addAll(errors);
    if (errors.isNotEmpty) return;

    submitting.value = true;
    try {
      // Upload the selected photo only now. The backend saves the photo
      // fields in Firestore and deletes the old image.
      final String pendingPath = pendingPhotoPath.value;
      if (pendingPath.isNotEmpty) {
        uploadingPhoto.value = true;
        try {
          final CloudinaryImage image = await _cloudinary.uploadImage(
            pendingPath,
          );
          if (isClosed) return;
          avatarUrl.value = image.secureUrl;
          avatarPublicId.value = image.publicId;
          pendingPhotoPath.value = '';
        } on AppException catch (e) {
          _emit(e.message);
          return;
        } catch (_) {
          _emit(ErrorMessages.photoUpload);
          return;
        } finally {
          uploadingPhoto.value = false;
        }
      }

      final ProfileModel profile = ProfileModel(
        id: user.id,
        fullName: fullNameController.text.trim(),
        gender: selectedGender.value,
        city: cityController.text.trim(),
        bio: bioController.text.trim(),
        dateOfBirth: user.dateOfBirth ?? DateTime(2000, 1, 1),
        interests: selectedInterests.toList(),
        avatarUrl: avatarUrl.value,
        avatarPublicId: avatarPublicId.value,
      );
      await _repository.saveProfile(profile);
      if (isClosed) return;
      displayName.value = profile.fullName;
      editing.value = false;
      _emit(
        pendingPath.isEmpty
            ? ErrorMessages.profileSaved
            : '${ErrorMessages.profileSaved}. ${ErrorMessages.photoUploaded}',
      );
    } on AppException catch (e) {
      _emit(e.message);
    } catch (_) {
      _emit(ErrorMessages.profileSave);
    } finally {
      submitting.value = false;
    }
  }

  Future<void> logout() async {
    if (submitting.value) return;
    await _session.signOut();
  }

  void _emit(String text) {
    message.value = UiMessage(_messageSeq++, text);
  }

  void _setFieldError(String key, String? message) {
    if (message == null) {
      fieldErrors.remove(key);
    } else {
      fieldErrors[key] = message;
    }
  }
}
