import '../model/private_user_model.dart';

/// Auth contract backed by Firebase Auth and the Express API.
abstract class AuthRepository {
  /// The signed-in user, or null when there is no saved session.
  Future<PrivateUserModel?> restoreSession();

  Future<PrivateUserModel> login({
    required String email,
    required String password,
  });

  /// Creates the account and starts the session.
  /// When signup stops halfway, the returned user has no date of birth.
  Future<PrivateUserModel> register({
    required String email,
    required String password,
    required DateTime dateOfBirth,
  });

  Future<PrivateUserModel> saveDateOfBirth({
    required String userId,
    required DateTime dateOfBirth,
  });

  Future<void> logout();
}
