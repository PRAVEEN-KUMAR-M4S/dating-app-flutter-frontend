import '../../../core/constants/app_constants.dart';
import '../../profile/model/profile_model.dart';

/// Discover contract backed by Cloud Firestore and the Express API.
abstract class DiscoverRepository {
  /// Profiles I have not decided on yet.
  Future<List<ProfileModel>> fetchCandidates(String userId);

  /// Saves my choice. Returns true when the other person also accepted me.
  Future<bool> decide({
    required String userId,
    required String profileId,
    required Decision decision,
  });
}
