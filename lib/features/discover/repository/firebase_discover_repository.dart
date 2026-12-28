import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/firebase/firestore_mappers.dart';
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

/// Discover: reads complete profiles from Firestore and sends swipes to the
/// Express API, which writes the decision and creates the match.
class FirebaseDiscoverRepository implements DiscoverRepository {
  FirebaseDiscoverRepository({
    FirebaseFirestore? firestore,
    required ApiClient apiClient,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _api = apiClient;

  final FirebaseFirestore _firestore;
  final ApiClient _api;

  @override
  Future<List<ProfileModel>> fetchCandidates(String userId) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> profilesSnap = await _firestore
          .collection(kProfilesCollection)
          .where('profileComplete', isEqualTo: true)
          .get();

      final QuerySnapshot<Map<String, dynamic>> decisionsSnap = await _firestore
          .collection(kSwipesCollection)
          .doc(userId)
          .collection(kDecisionsCollection)
          .get();
      final Set<String> decided = decisionsSnap.docs
          .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) => doc.id)
          .toSet();
      final List<ProfileModel> candidates = <ProfileModel>[];

      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in profilesSnap.docs) {
        if (doc.id == userId || decided.contains(doc.id)) continue;
        final Map<String, dynamic> data = doc.data();
        final Object? rawFirstName = data['firstName'];
        final String firstName = rawFirstName is String
            ? rawFirstName.trim()
            : '';
        if (firstName.isEmpty) continue;
        candidates.add(profileFromFirestore(doc.id, data));
      }
      return candidates;
    } on FirebaseException {
      throw const AppException(ErrorMessages.discoverLoad);
    }
  }

  @override
  Future<bool> decide({
    required String userId,
    required String profileId,
    required Decision decision,
  }) async {
    final Map<String, dynamic> result = await _api.post<Map<String, dynamic>>(
      ApiRoutes.swipes,
      <String, dynamic>{'targetId': profileId, 'decision': decision.name},
    );
    return decision == Decision.accept && result['matched'] == true;
  }
}
