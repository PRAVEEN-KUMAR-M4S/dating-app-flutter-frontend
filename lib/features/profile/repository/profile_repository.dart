import '../model/profile_model.dart';

/// Profile contract backed by Cloud Firestore.
abstract class ProfileRepository {
  /// Returns null when the user has not created a profile yet.
  Future<ProfileModel?> fetchProfile(String userId);

  Future<void> saveProfile(ProfileModel profile);
}
