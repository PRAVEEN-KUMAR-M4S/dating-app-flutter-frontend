import 'dart:async';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/fake/fake_backend.dart';
import '../model/match_model.dart';

/// Matches contract. Matches arrive as a stream and update on new decisions.
abstract class MatchRepository {
  Stream<List<MatchModel>> watchMatches(String userId);
}

class FakeMatchRepository implements MatchRepository {
  FakeMatchRepository(this._backend);

  final FakeBackend _backend;

  @override
  Stream<List<MatchModel>> watchMatches(String userId) {
    late final StreamController<List<MatchModel>> controller;
    StreamSubscription<void>? changesSub;
    Timer? startTimer;

    controller = StreamController<List<MatchModel>>(
      onListen: () {
        startTimer = Timer(AppConfig.apiDelay, () {
          if (controller.isClosed) return;
          if (AppConfig.forceMatchesError) {
            controller.addError(
              const AppException(ErrorMessages.matchesLoad),
            );
            return;
          }
          controller.add(_backend.matchesFor(userId));
          changesSub = _backend.changes.listen((_) {
            if (!controller.isClosed) {
              controller.add(_backend.matchesFor(userId));
            }
          });
        });
      },
      onCancel: () async {
        startTimer?.cancel();
        await changesSub?.cancel();
      },
    );
    return controller.stream;
  }
}
