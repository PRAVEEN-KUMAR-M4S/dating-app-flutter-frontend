import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/api/api_client.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/utils/iso_date.dart';
import '../model/private_user_model.dart';
import 'auth_repository.dart';

/// Auth with Firebase Auth plus the Express signup endpoint.
///
/// Firebase Auth owns email and password. The date of birth and the 18+ check
/// live on the server in POST /signup/complete.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    required ApiClient apiClient,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _api = apiClient;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final ApiClient _api;

  @override
  Future<PrivateUserModel?> restoreSession() async {
    final User? user = _auth.currentUser;
    if (user == null) return null;
    return _loadUser(user);
  }

  @override
  Future<PrivateUserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final User? user = credential.user;
      if (user == null) {
        throw const AppException(ErrorMessages.invalidCredentials);
      }
      return await _loadUser(user);
    } on FirebaseAuthException catch (e) {
      throw AppException(_mapAuthError(e));
    }
  }

  @override
  Future<PrivateUserModel> register({
    required String email,
    required String password,
    required DateTime dateOfBirth,
  }) async {
    final UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AppException(_mapAuthError(e));
    }
    final User? user = credential.user;
    if (user == null) {
      throw const AppException(ErrorMessages.unexpected);
    }

    try {
      final Map<String, dynamic> result = await _api.postJson(
        '/signup/complete',
        <String, dynamic>{'dob': IsoDate.format(dateOfBirth)},
      );
      return _userFromSignup(user, result, dateOfBirth);
    } on ApiException catch (e) {
      if (e.code == 'failed_precondition' ||
          e.code == 'unauthorized' ||
          e.code == 'invalid_argument') {
        // Under 18: the server deleted the Auth account. Clear the local
        // session too, then show the server message.
        await _safeSignOut();
        throw AppException(e.message);
      }
      // The Auth account exists, but the date of birth is not saved yet.
      // The Complete signup screen asks for the date again.
      return _userWithoutDob(user);
    } on AppException {
      return _userWithoutDob(user);
    }
  }

  @override
  Future<PrivateUserModel> saveDateOfBirth({
    required String userId,
    required DateTime dateOfBirth,
  }) async {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw const AppException(ErrorMessages.sessionExpired);
    }
    try {
      final Map<String, dynamic> result = await _api.postJson(
        '/signup/complete',
        <String, dynamic>{'dob': IsoDate.format(dateOfBirth)},
      );
      return _userFromSignup(user, result, dateOfBirth);
    } on ApiException catch (e) {
      if (e.code == 'failed_precondition') {
        // Under 18: the server deleted the Auth account.
        await _safeSignOut();
      }
      throw AppException(e.message);
    }
  }

  @override
  Future<void> logout() async {
    await _auth.signOut();
  }

  /// Reads the private user document for the date of birth.
  Future<PrivateUserModel> _loadUser(User user) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot = await _firestore
          .collection(kUsersCollection)
          .doc(user.uid)
          .get();
      final Map<String, dynamic>? data = snapshot.data();
      final Object? rawDob = data?['dob'];
      final DateTime? dob = rawDob is String ? IsoDate.parse(rawDob) : null;
      return PrivateUserModel(
        id: user.uid,
        email: user.email ?? '',
        dateOfBirth: dob,
        createdAt: user.metadata.creationTime ?? DateTime.now(),
      );
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
        throw const AppException(ErrorMessages.network);
      }
      throw const AppException(ErrorMessages.unexpected);
    }
  }

  PrivateUserModel _userFromSignup(
    User user,
    Map<String, dynamic> result,
    DateTime fallbackDob,
  ) {
    final String? resultUid = result['uid'] is String
        ? result['uid'] as String
        : null;
    final Object? rawDob = result['dob'];
    final DateTime dob =
        (rawDob is String ? IsoDate.parse(rawDob) : null) ?? fallbackDob;
    return PrivateUserModel(
      id: resultUid != null && resultUid.isNotEmpty ? resultUid : user.uid,
      email: user.email ?? '',
      dateOfBirth: dob,
      createdAt: user.metadata.creationTime ?? DateTime.now(),
    );
  }

  PrivateUserModel _userWithoutDob(User user) {
    return PrivateUserModel(
      id: user.uid,
      email: user.email ?? '',
      dateOfBirth: null,
      createdAt: user.metadata.creationTime ?? DateTime.now(),
    );
  }

  Future<void> _safeSignOut() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // The local session is cleared on the next app start.
    }
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-credential':
      case 'invalid-email':
      case 'user-disabled':
        return ErrorMessages.invalidCredentials;
      case 'email-already-in-use':
        return ErrorMessages.emailInUse;
      case 'weak-password':
        return ErrorMessages.weakPassword;
      case 'too-many-requests':
        return ErrorMessages.tooManyAttempts;
      case 'network-request-failed':
        return ErrorMessages.network;
      default:
        return ErrorMessages.unexpected;
    }
  }
}
