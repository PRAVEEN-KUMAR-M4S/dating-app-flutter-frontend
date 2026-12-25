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

  StreamSubscription<List<MatchModel>>? _subscription;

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
    matches.assignAll(list);
    status.value = list.isEmpty ? ScreenStatus.empty : ScreenStatus.success;
  }

  void _onError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    errorMessage.value = error is AppException
        ? error.message
        : ErrorMessages.matchesLoad;
    status.value = ScreenStatus.error;
  }
}
