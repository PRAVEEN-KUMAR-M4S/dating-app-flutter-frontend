import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/fake/fake_backend.dart';
import '../model/profile_model.dart';

/// Profile contract.
abstract class ProfileRepository {
  /// Returns null when the user has not created a profile yet.
  Future<ProfileModel?> fetchProfile(String userId);

  Future<void> saveProfile(ProfileModel profile);
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository(this._backend);

  final FakeBackend _backend;

  Future<void> _wait() => Future<void>.delayed(AppConfig.apiDelay);

  @override
  Future<ProfileModel?> fetchProfile(String userId) async {
    await _wait();
    if (AppConfig.forceProfileLoadError) {
      throw const AppException(ErrorMessages.profileLoad);
    }
    return _backend.profileFor(userId);
  }

  @override
  Future<void> saveProfile(ProfileModel profile) async {
    await _wait();
    if (AppConfig.forceProfileSaveError) {
      throw const AppException(ErrorMessages.profileSave);
    }
    await _backend.saveProfile(profile);
  }
}
