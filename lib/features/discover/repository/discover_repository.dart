import '../../../core/config/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/fake/fake_backend.dart';
import '../../../core/fake/fake_seed_data.dart';
import '../../profile/model/profile_model.dart';

/// Discover contract.
abstract class DiscoverRepository {
  /// Profiles I have not decided on yet.
  Future<List<ProfileModel>> fetchCandidates(String userId);

  /// Saves my choice. Returns true when the other person also accepted me.
  Future<bool> decide({
    required String userId,
    required String profileId,
    required Decision decision,
  });

  /// Brings back profiles I declined (used by "Reload profiles").
  Future<void> restoreDeclined(String userId);
}

class FakeDiscoverRepository implements DiscoverRepository {
  FakeDiscoverRepository(this._backend);

  final FakeBackend _backend;

  Future<void> _wait() => Future<void>.delayed(AppConfig.apiDelay);

  @override
  Future<List<ProfileModel>> fetchCandidates(String userId) async {
    await _wait();
    if (AppConfig.forceDiscoverError) {
      throw const AppException(ErrorMessages.discoverLoad);
    }
    final Set<String> decided = _backend.decisionsFor(userId).keys.toSet();
    return _backend
        .candidates()
        .where((ProfileModel p) => !decided.contains(p.id))
        .toList();
  }

  @override
  Future<bool> decide({
    required String userId,
    required String profileId,
    required Decision decision,
  }) async {
    await _wait();
    if (AppConfig.forceDecideError) {
      throw const AppException(ErrorMessages.decideFailed);
    }
    await _backend.saveDecision(userId, profileId, decision, DateTime.now());
    return decision == Decision.accept &&
        FakeSeedData.acceptedMeIds.contains(profileId);
  }

  @override
  Future<void> restoreDeclined(String userId) async {
    await _wait();
    await _backend.clearDeclines(userId);
  }
}
