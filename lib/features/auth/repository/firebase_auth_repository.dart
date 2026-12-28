import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/utils/iso_date.dart';
import '../model/private_user_model.dart';

/// Auth contract backed by Firebase Auth and the Express API.
abstract class AuthRepository {
  /// The signed-in user, or null when there is no saved session.
  Future<PrivateUserModel?> restoreSession();

  Future<PrivateUserModel> login({
    required String email,
    required String password,
  });

  /// Creates the account and saves the date of birth (18+ check on server).
  /// A retry after a failed save reuses the signed-in account.
  Future<PrivateUserModel> register({
    required String email,
    required String password,
    required DateTime dateOfBirth,
  });

  Future<void> logout();
}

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
    final String cleanEmail = email.trim();
    User? user = _auth.currentUser;
    // A retry after a failed save. The Auth account already exists and is
    // signed in, so do not create it again.
    final bool reuseAccount =
        user != null &&
        (user.email ?? '').toLowerCase() == cleanEmail.toLowerCase();
    if (!reuseAccount) {
      try {
        final UserCredential credential = await _auth
            .createUserWithEmailAndPassword(
              email: cleanEmail,
              password: password,
            );
        user = credential.user;
      } on FirebaseAuthException catch (e) {
        throw AppException(_mapAuthError(e));
      }
      if (user == null) {
        throw const AppException(ErrorMessages.unexpected);
      }
    }

    try {
      final Map<String, dynamic> result = await _api
          .post<Map<String, dynamic>>(
            ApiRoutes.signupComplete,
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
      // The request may have timed out after the server saved the date.
      final PrivateUserModel? saved = await _savedDobOrNull(user);
      if (saved != null) return saved;
      // Stay on the Register screen and show the error. A retry reuses the
      // signed-in account above.
      throw AppException(e.message);
    } on AppException catch (e) {
      final PrivateUserModel? saved = await _savedDobOrNull(user);
      if (saved != null) return saved;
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
      return PrivateUserModel(id: user.uid, dateOfBirth: dob);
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
      dateOfBirth: dob,
    );
  }

  /// The Auth account exists but the signup call failed. Returns the user
  /// when the server saved the date of birth anyway (for example after a
  /// timeout).
  Future<PrivateUserModel?> _savedDobOrNull(User user) async {
    try {
      final PrivateUserModel saved = await _loadUser(user);
      if (!saved.needsDateOfBirth) return saved;
    } catch (_) {
      // Firestore is not reachable either.
    }
    return null;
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
