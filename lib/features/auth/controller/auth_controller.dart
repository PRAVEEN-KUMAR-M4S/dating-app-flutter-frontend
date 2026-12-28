import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/state/screen_status.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/validators/validators.dart';
import '../../../routes/app_routes.dart';
import '../../discover/controller/discover_controller.dart';
import '../../home/controller/home_controller.dart';
import '../../matches/controller/matches_controller.dart';
import '../../profile/controller/profile_controller.dart';
import '../../profile/model/profile_model.dart';
import '../../profile/repository/firebase_profile_repository.dart';
import '../model/private_user_model.dart';
import '../repository/firebase_auth_repository.dart';

/// One controller for the auth flow and the signed-in session.
///
/// Screens: Splash, Login, Register.
/// Keeps the session state used by every feature.
class AuthController extends GetxController {
  AuthController(this._authRepository, this._profileRepository);

  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;

  // ------------------------------------------------------------- session state

  /// Status for the splash screen restore step.
  final Rx<ScreenStatus> status = ScreenStatus.loading.obs;
  final Rxn<PrivateUserModel> user = Rxn<PrivateUserModel>();
  final RxString errorMessage = ''.obs;

  bool get isSignedIn => user.value != null;

  // --------------------------------------------------------------- form state

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController dobController = TextEditingController();

  final RxMap<String, String> fieldErrors = <String, String>{}.obs;
  final RxBool submitting = false.obs;
  final RxString formError = ''.obs;

  DateTime? _dateOfBirth;

  DateTime? get dateOfBirth => _dateOfBirth;

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    dobController.dispose();
    super.onClose();
  }

  // ---------------------------------------------------------------- session

  /// Reads the saved session and opens the right first screen.
  Future<void> restore() async {
    status.value = ScreenStatus.loading;
    errorMessage.value = '';
    try {
      final PrivateUserModel? current = await _authRepository.restoreSession();
      if (current == null) {
        user.value = null;
        status.value = ScreenStatus.success;
        Get.offAllNamed(Routes.login);
        return;
      }
      user.value = current;
      await _routeForUser(current);
    } on AppException catch (e) {
      errorMessage.value = e.message;
      status.value = ScreenStatus.error;
    } catch (_) {
      errorMessage.value = ErrorMessages.unexpected;
      status.value = ScreenStatus.error;
    }
  }

  Future<void> _routeForUser(PrivateUserModel current) async {
    if (current.needsDateOfBirth) {
      // The account exists but the date of birth was not saved yet.
      // The Register screen finishes the signup.
      status.value = ScreenStatus.success;
      Get.offAllNamed(Routes.register);
      return;
    }
    ProfileModel? profile;
    try {
      profile = await _profileRepository.fetchProfile(current.id);
    } catch (_) {
      profile = null;
    }
    status.value = ScreenStatus.success;
    final bool needsProfile = profile == null || !profile.isComplete;
    Get.offAllNamed(
      Routes.homeTab(needsProfile ? HomeTabs.profile : HomeTabs.discover),
    );
  }

  /// Clears the session and all user-specific controllers.
  Future<void> signOut() async {
    try {
      await _authRepository.logout();
    } catch (_) {
      // The local session is cleared even if the logout call fails.
    }
    user.value = null;
    Get.offAllNamed(Routes.login);
    _deleteUserControllers();
  }

  void _deleteUserControllers() {
    if (Get.isRegistered<DiscoverController>()) {
      Get.delete<DiscoverController>(force: true);
    }
    if (Get.isRegistered<MatchesController>()) {
      Get.delete<MatchesController>(force: true);
    }
    if (Get.isRegistered<ProfileController>()) {
      Get.delete<ProfileController>(force: true);
    }
    if (Get.isRegistered<HomeController>()) {
      Get.delete<HomeController>(force: true);
    }
  }

  // ------------------------------------------------------------ screen setup

  /// Clears the auth form. Each auth screen calls this on open.
  void resetForm() {
    emailController.clear();
    passwordController.clear();
    dobController.clear();
    _dateOfBirth = null;
    fieldErrors.clear();
    formError.value = '';
    submitting.value = false;
  }

  void setDateOfBirth(DateTime? date) {
    _dateOfBirth = date;
    dobController.text = date == null ? '' : DateFormatter.shortDate(date);
    _setFieldError('dateOfBirth', Validators.dateOfBirth(date));
  }

  // ------------------------------------------------------------------ login

  Future<void> submitLogin() async {
    if (submitting.value) return;
    // Final guard. The Login form calls validate() before this method.
    if (Validators.email(emailController.text) != null ||
        Validators.loginPassword(passwordController.text) != null) {
      return;
    }

    formError.value = '';
    submitting.value = true;
    try {
      final PrivateUserModel current = await _authRepository.login(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      user.value = current;
      _routeAfterSignIn(current, afterSignup: false);
    } on AppException catch (e) {
      formError.value = e.message;
    } catch (_) {
      formError.value = ErrorMessages.unexpected;
    } finally {
      submitting.value = false;
    }
  }

  // --------------------------------------------------------------- register

  Future<void> submitRegister() async {
    if (submitting.value) return;
    final String? dobError = Validators.dateOfBirth(_dateOfBirth);
    _setFieldError('dateOfBirth', dobError);
    if (dobError != null) return;
    // Final guard. The Register form calls validate() before this method.
    if (Validators.email(emailController.text) != null ||
        Validators.registerPassword(passwordController.text) != null) {
      return;
    }

    formError.value = '';
    submitting.value = true;
    try {
      final PrivateUserModel current = await _authRepository.register(
        email: emailController.text.trim(),
        password: passwordController.text,
        dateOfBirth: _dateOfBirth!,
      );
      user.value = current;
      _routeAfterSignIn(current, afterSignup: true);
    } on AppException catch (e) {
      formError.value = e.message;
    } catch (_) {
      formError.value = ErrorMessages.unexpected;
    } finally {
      submitting.value = false;
    }
  }

  // ----------------------------------------------------------------- helpers

  void _setFieldError(String key, String? message) {
    if (message == null) {
      fieldErrors.remove(key);
    } else {
      fieldErrors[key] = message;
    }
    formError.value = '';
  }

  void _routeAfterSignIn(PrivateUserModel current, {required bool afterSignup}) {
    if (current.needsDateOfBirth) {
      Get.offAllNamed(Routes.register);
      return;
    }
    if (afterSignup) {
      Get.offAllNamed(Routes.homeTab(HomeTabs.profile));
    } else {
      Get.offAllNamed(Routes.home);
    }
  }
}
