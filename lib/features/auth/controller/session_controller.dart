import 'package:get/get.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/state/screen_status.dart';
import '../../../routes/app_routes.dart';
import '../../discover/controller/discover_controller.dart';
import '../../home/controller/home_controller.dart';
import '../../matches/controller/matches_controller.dart';
import '../../profile/controller/profile_controller.dart';
import '../../profile/model/profile_model.dart';
import '../../profile/repository/profile_repository.dart';
import '../model/private_user_model.dart';
import '../repository/auth_repository.dart';

/// Permanent controller that owns the signed-in session.
class SessionController extends GetxController {
  SessionController(this._authRepository, this._profileRepository);

  final AuthRepository _authRepository;
  final ProfileRepository _profileRepository;

  /// Status for the splash screen restore step.
  final Rx<ScreenStatus> status = ScreenStatus.loading.obs;
  final Rxn<PrivateUserModel> user = Rxn<PrivateUserModel>();
  final RxString errorMessage = ''.obs;

  bool get isSignedIn => user.value != null;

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
      status.value = ScreenStatus.success;
      Get.offAllNamed(Routes.completeSignup);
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

  /// Stores the user after login, register or a profile change.
  Future<void> signIn(PrivateUserModel next) async {
    user.value = next;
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
}
