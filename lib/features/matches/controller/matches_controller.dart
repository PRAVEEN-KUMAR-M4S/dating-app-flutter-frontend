import 'dart:async';

import 'package:get/get.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/state/screen_status.dart';
import '../../auth/controller/session_controller.dart';
import '../model/match_model.dart';
import '../repository/match_repository.dart';

/// Controller for the Matches screen. Listens to a stream of matches.
class MatchesController extends GetxController {
  MatchesController(this._repository, this._session);

  final MatchRepository _repository;
  final SessionController _session;

  final Rx<ScreenStatus> status = ScreenStatus.loading.obs;
  final RxList<MatchModel> matches = <MatchModel>[].obs;
  final RxString errorMessage = ''.obs;

  /// A match that showed up while the app was open. HomeView shows the
  /// "It's a match!" overlay for it, so the other user sees it at once.
  final Rxn<MatchModel> newMatch = Rxn<MatchModel>();

  StreamSubscription<List<MatchModel>>? _subscription;
  Set<String>? _previousIds;
  final Set<String> _seenIds = <String>{};

  @override
  void onInit() {
    super.onInit();
    watchMatches();
  }

  @override
  void onClose() {
    _subscription?.cancel();
    _subscription = null;
    super.onClose();
  }

  void watchMatches() {
    _subscription?.cancel();
    _subscription = null;
    _previousIds = null;
    status.value = ScreenStatus.loading;
    errorMessage.value = '';
    final String? userId = _session.user.value?.id;
    if (userId == null || userId.isEmpty) {
      errorMessage.value = ErrorMessages.sessionExpired;
      status.value = ScreenStatus.error;
      return;
    }
    _subscription = _repository.watchMatches(userId).listen(
      _onData,
      onError: _onError,
    );
  }

  /// Retry re-subscribes to the stream.
  Future<void> reloadMatches() async {
    watchMatches();
  }

  void _onData(List<MatchModel> list) {
    if (isClosed) return;
    final Set<String> ids = list
        .map((MatchModel match) => match.id)
        .toSet();
    final Set<String>? previous = _previousIds;
    if (previous != null) {
      for (final MatchModel match in list) {
        if (previous.contains(match.id) || _seenIds.contains(match.id)) {
          continue;
        }
        _seenIds.add(match.id);
        newMatch.value = match;
        break;
      }
    }
    _previousIds = ids;
    matches.assignAll(list);
    status.value = list.isEmpty ? ScreenStatus.empty : ScreenStatus.success;
  }

  /// Call when the new-match overlay for [profileId] is closed.
  void markMatchSeen(String profileId) {
    _seenIds.add(profileId);
    if (newMatch.value?.id == profileId) newMatch.value = null;
  }

  void _onError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    errorMessage.value = error is AppException
        ? error.message
        : ErrorMessages.matchesLoad;
    status.value = ScreenStatus.error;
  }
}
