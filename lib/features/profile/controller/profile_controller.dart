import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/age/age_calculator.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/state/screen_status.dart';
import '../../../core/state/ui_message.dart';
import '../../../core/validators/validators.dart';
import '../../auth/controller/session_controller.dart';
import '../../auth/model/private_user_model.dart';
import '../model/profile_model.dart';
import '../repository/profile_repository.dart';

/// Controller for the Profile screen.
class ProfileController extends GetxController {
  ProfileController(this._repository, this._session);

  final ProfileRepository _repository;
  final SessionController _session;

  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController bioController = TextEditingController();

  final Rx<ScreenStatus> status = ScreenStatus.loading.obs;
  final RxBool submitting = false.obs;
  final RxMap<String, String> fieldErrors = <String, String>{}.obs;
  final RxString errorMessage = ''.obs;
  final RxString selectedGender = ''.obs;
  final RxSet<String> selectedInterests = <String>{}.obs;
  final RxInt age = 0.obs;
  final RxString avatarUrl = ''.obs;
  final RxString displayName = 'You'.obs;
  final Rxn<UiMessage> message = Rxn<UiMessage>();

  int _messageSeq = 0;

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
        age.value = profile.age;
        displayName.value = profile.fullName;
      } else {
        fullNameController.clear();
        cityController.clear();
        bioController.clear();
        selectedGender.value = '';
        selectedInterests.clear();
        avatarUrl.value = '';
        displayName.value = 'You';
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

  void selectGender(String value) {
    selectedGender.value = value;
    fieldErrors.remove('gender');
  }

  void toggleInterest(String interest) {
    if (selectedInterests.contains(interest)) {
      selectedInterests.remove(interest);
    } else {
      selectedInterests.add(interest);
    }
    fieldErrors.remove('interests');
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
      final ProfileModel profile = ProfileModel(
        id: user.id,
        fullName: fullNameController.text.trim(),
        gender: selectedGender.value,
        city: cityController.text.trim(),
        bio: bioController.text.trim(),
        dateOfBirth: user.dateOfBirth ?? DateTime(2000, 1, 1),
        interests: selectedInterests.toList(),
        avatarUrl: avatarUrl.value,
      );
      await _repository.saveProfile(profile);
      if (isClosed) return;
      displayName.value = profile.fullName;
      _emit(ErrorMessages.profileSaved);
    } on AppException catch (e) {
      _emit(e.message);
    } catch (_) {
      _emit(ErrorMessages.profileSave);
    } finally {
      submitting.value = false;
    }
  }

  void showPhotoNotice() => _emit(ErrorMessages.photoSoon);

  Future<void> logout() async {
    if (submitting.value) return;
    await _session.signOut();
  }

  void _emit(String text) {
    message.value = UiMessage(_messageSeq++, text);
  }
}
