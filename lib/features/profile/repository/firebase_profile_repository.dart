import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/firebase/firestore_mappers.dart';
import '../../../core/utils/iso_date.dart';
import '../../../core/utils/name_utils.dart';
import '../model/profile_model.dart';

/// Profile contract backed by Cloud Firestore.
abstract class ProfileRepository {
  /// Returns null when the user has not created a profile yet.
  Future<ProfileModel?> fetchProfile(String userId);

  Future<void> saveProfile(ProfileModel profile);
}

/// Profile storage in Cloud Firestore, guarded by the security rules.
///
/// users/{uid} holds the private fullName. profiles/{uid} holds the public
/// fields. The server sets age, so the client never sends it.
class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Future<ProfileModel?> fetchProfile(String userId) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> profileSnap =
          await _firestore.collection(kProfilesCollection).doc(userId).get();
      if (!profileSnap.exists) return null;
      final DocumentSnapshot<Map<String, dynamic>> userSnap = await _firestore
          .collection(kUsersCollection)
          .doc(userId)
          .get();
      final Map<String, dynamic>? userData = userSnap.data();
      final Object? rawName = userData?['fullName'];
      final Object? rawDob = userData?['dob'];
      return profileFromFirestore(
        userId,
        profileSnap.data() ?? const <String, dynamic>{},
        fullName: rawName is String ? rawName : null,
        dateOfBirth: rawDob is String ? IsoDate.parse(rawDob) : null,
      );
    } on FirebaseException {
      throw const AppException(ErrorMessages.profileLoad);
    }
  }

  @override
  Future<void> saveProfile(ProfileModel profile) async {
    final String fullName = profile.fullName.trim();
    final String firstName = NameUtils.firstName(fullName);
    try {
      final WriteBatch batch = _firestore.batch();
      batch.update(
        _firestore.collection(kUsersCollection).doc(profile.id),
        <String, dynamic>{'fullName': fullName},
      );
      batch.update(
        _firestore.collection(kProfilesCollection).doc(profile.id),
        <String, dynamic>{
          'firstName': firstName,
          'gender': profile.gender,
          'city': profile.city.trim(),
          'bio': profile.bio.trim(),
          'interests': profile.interests,
          'photoUrl': profile.avatarUrl,
          'photoPublicId': profile.avatarPublicId,
          'profileComplete': true,
        },
      );
      await batch.commit();
    } on FirebaseException {
      throw const AppException(ErrorMessages.profileSave);
    }
  }
}
