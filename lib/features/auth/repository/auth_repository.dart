import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/fake/fake_backend.dart';
import '../../../core/fake/fake_seed_data.dart';
import '../model/private_user_model.dart';

/// Auth contract. Replace the fake with a real API later.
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

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository(this._backend);

  final FakeBackend _backend;

  Future<void> _wait() => Future<void>.delayed(AppConfig.apiDelay);

  PrivateUserModel _toUser(FakeAccount account) {
    return PrivateUserModel(
      id: account.id,
      email: account.email,
      dateOfBirth: account.dateOfBirth,
      createdAt: account.createdAt,
    );
  }

  @override
  Future<PrivateUserModel?> restoreSession() async {
    await _wait();
    final String? id = _backend.sessionUserId;
    if (id == null) return null;
    final FakeAccount? account = _backend.accountById(id);
    if (account == null) {
      await _backend.setSession(null);
      return null;
    }
    return _toUser(account);
  }

  @override
  Future<PrivateUserModel> login({
    required String email,
    required String password,
  }) async {
    await _wait();
    if (AppConfig.forceAuthError) {
      throw const AppException(ErrorMessages.network);
    }
    final FakeAccount? account = _backend.accountByEmail(email);
    if (account == null || account.password != password) {
      throw const AppException(ErrorMessages.invalidCredentials);
    }
    await _backend.setSession(account.id);
    return _toUser(account);
  }

  @override
  Future<PrivateUserModel> register({
    required String email,
    required String password,
    required DateTime dateOfBirth,
  }) async {
    await _wait();
    if (AppConfig.forceAuthError) {
      throw const AppException(ErrorMessages.network);
    }
    final String normalized = email.trim().toLowerCase();
    if (_backend.accountByEmail(normalized) != null) {
      throw const AppException(ErrorMessages.emailInUse);
    }
    final DateTime now = DateTime.now();
    final FakeAccount account = FakeAccount(
      id: 'u_${now.microsecondsSinceEpoch}',
      email: normalized,
      password: password,
      dateOfBirth: AppConfig.simulateHalfSignup ? null : dateOfBirth,
      createdAt: now,
    );
    await _backend.upsertAccount(account);
    await _backend.setSession(account.id);
    return _toUser(account);
  }

  @override
  Future<PrivateUserModel> saveDateOfBirth({
    required String userId,
    required DateTime dateOfBirth,
  }) async {
    await _wait();
    if (AppConfig.forceAuthError) {
      throw const AppException(ErrorMessages.network);
    }
    final FakeAccount? account = _backend.accountById(userId);
    if (account == null) {
      throw const AppException(ErrorMessages.sessionExpired);
    }
    final FakeAccount updated = account.copyWith(dateOfBirth: dateOfBirth);
    await _backend.upsertAccount(updated);
    return _toUser(updated);
  }

  @override
  Future<void> logout() async {
    await _wait();
    await _backend.setSession(null);
  }
}
