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
      final List<ProfileModel> list = await _repository.fetchCandidates(userId);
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

  /// Saves my choice for the top card.
  ///
  /// The card leaves the deck at once, so the next card shows without waiting
  /// for the network. If the request fails, the card comes back.
  Future<void> decide(Decision decision) async {
    if (deck.isEmpty) return;
    final String userId = _userId;
    if (userId.isEmpty) return;
    final ProfileModel top = deck.first;

    deck.removeAt(0);
    status.value = deck.isEmpty ? ScreenStatus.empty : ScreenStatus.success;

    try {
      final bool isMatch = await _repository.decide(
        userId: userId,
        profileId: top.id,
        decision: decision,
      );
      if (isClosed) return;
      if (isMatch) {
        matchedProfile.value = top;
      } else if (decision == Decision.accept) {
        _emit('You liked ${top.firstName}');
      }
    } on AppException catch (e) {
      if (isClosed) return;
      _restore(top);
      _emit(e.message);
    } catch (_) {
      if (isClosed) return;
      _restore(top);
      _emit(ErrorMessages.decideFailed);
    }
  }

  /// Puts a card back on top after a failed save.
  void _restore(ProfileModel profile) {
    if (deck.any((ProfileModel p) => p.id == profile.id)) return;
    deck.insert(0, profile);
    status.value = ScreenStatus.success;
  }

  void dismissMatch() {
    matchedProfile.value = null;
  }

  /// Loads the remaining profiles again.
  Future<void> reload() async {
    await loadCandidates();
  }

  void _emit(String text) {
    message.value = UiMessage(_messageSeq++, text);
  }
}
