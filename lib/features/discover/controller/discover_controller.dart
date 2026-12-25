import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/state/screen_status.dart';
import '../../../core/state/ui_message.dart';
import '../../auth/controller/session_controller.dart';
import '../../profile/model/profile_model.dart';
import '../repository/discover_repository.dart';

/// Controller for the Discover deck.
class DiscoverController extends GetxController {
  DiscoverController(this._repository, this._session);

  final DiscoverRepository _repository;
  final SessionController _session;

  final Rx<ScreenStatus> status = ScreenStatus.loading.obs;
  final RxList<ProfileModel> deck = <ProfileModel>[].obs;
  final RxBool submitting = false.obs;
  final Rxn<ProfileModel> matchedProfile = Rxn<ProfileModel>();
  final Rxn<UiMessage> message = Rxn<UiMessage>();
  final RxString errorMessage = ''.obs;

  int _messageSeq = 0;

  @override
  void onInit() {
    super.onInit();
    loadCandidates();
  }

  String get _userId => _session.user.value?.id ?? '';

  Future<void> loadCandidates() async {
    status.value = ScreenStatus.loading;
    errorMessage.value = '';
    final String userId = _userId;
    if (userId.isEmpty) {
      errorMessage.value = ErrorMessages.sessionExpired;
      status.value = ScreenStatus.error;
      return;
    }
    try {
      final List<ProfileModel> list = await _repository.fetchCandidates(
        userId,
      );
      if (isClosed) return;
      deck.assignAll(list);
      status.value = list.isEmpty ? ScreenStatus.empty : ScreenStatus.success;
    } on AppException catch (e) {
      if (isClosed) return;
      errorMessage.value = e.message;
      status.value = ScreenStatus.error;
    } catch (_) {
      if (isClosed) return;
      errorMessage.value = ErrorMessages.discoverLoad;
      status.value = ScreenStatus.error;
    }
  }

  /// Saves my choice for the top card. Ignores calls while busy.
  Future<void> decide(Decision decision) async {
    if (submitting.value || deck.isEmpty) return;
    final String userId = _userId;
    if (userId.isEmpty) return;
    final ProfileModel top = deck.first;

    submitting.value = true;
    try {
      final bool isMatch = await _repository.decide(
        userId: userId,
        profileId: top.id,
        decision: decision,
      );
      if (isClosed) return;
      if (deck.isNotEmpty && deck.first.id == top.id) {
        deck.removeAt(0);
      }
      if (isMatch) {
        matchedProfile.value = top;
      } else if (decision == Decision.accept) {
        _emit('You liked ${top.firstName}');
      }
      status.value = deck.isEmpty ? ScreenStatus.empty : ScreenStatus.success;
    } on AppException catch (e) {
      if (!isClosed) _emit(e.message);
    } catch (_) {
      if (!isClosed) _emit(ErrorMessages.decideFailed);
    } finally {
      if (!isClosed) submitting.value = false;
    }
  }

  void dismissMatch() {
    matchedProfile.value = null;
  }

  /// Brings back declined profiles and loads the deck again.
  Future<void> reload() async {
    if (submitting.value) return;
    final String userId = _userId;
    if (userId.isEmpty) return;
    status.value = ScreenStatus.loading;
    try {
      await _repository.restoreDeclined(userId);
    } catch (_) {
      // The reload below shows any error.
    }
    if (isClosed) return;
    await loadCandidates();
  }

  void _emit(String text) {
    message.value = UiMessage(_messageSeq++, text);
  }
}
