import 'package:dating_app/core/config/app_config.dart';
import 'package:dating_app/core/constants/app_constants.dart';
import 'package:dating_app/core/errors/error_messages.dart';
import 'package:dating_app/core/fake/fake_backend.dart';
import 'package:dating_app/core/state/screen_status.dart';
import 'package:dating_app/features/auth/controller/session_controller.dart';
import 'package:dating_app/features/auth/model/private_user_model.dart';
import 'package:dating_app/features/auth/repository/auth_repository.dart';
import 'package:dating_app/features/discover/controller/discover_controller.dart';
import 'package:dating_app/features/discover/repository/discover_repository.dart';
import 'package:dating_app/features/profile/repository/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../helpers/test_harness.dart';

void main() {
  late FakeBackend backend;
  late DiscoverController controller;

  Future<DiscoverController> buildController({
    String userId = 'u_arjun',
  }) async {
    Get.put<AuthRepository>(FakeAuthRepository(backend));
    Get.put<ProfileRepository>(FakeProfileRepository(backend));
    Get.put<DiscoverRepository>(FakeDiscoverRepository(backend));
    final SessionController session = Get.put<SessionController>(
      SessionController(
        Get.find<AuthRepository>(),
        Get.find<ProfileRepository>(),
      ),
    );
    await session.signIn(
      PrivateUserModel(
        id: userId,
        email: '$userId@example.com',
        dateOfBirth: DateTime(1995, 1, 1),
        createdAt: DateTime(2026, 12, 1),
      ),
    );
    return Get.put<DiscoverController>(
      DiscoverController(Get.find<DiscoverRepository>(), session),
    );
  }

  setUp(() async {
    Get.testMode = true;
    AppConfig.apiDelay = Duration.zero;
    AppConfig.resetDebugFlags();
    backend = await createBackend();
  });

  tearDown(() {
    Get.reset();
    AppConfig.resetDebugFlags();
    AppConfig.apiDelay = const Duration(milliseconds: 650);
  });

  testWidgets('loads remaining candidates for the test account', (
    WidgetTester tester,
  ) async {
    controller = await buildController();
    await settleTimers(tester);

    expect(controller.status.value, ScreenStatus.success);
    expect(controller.deck.length, 5);
    expect(controller.deck.first.firstName, 'Maya');
    expect(controller.deck.first.age, 27);
  });

  testWidgets('decline removes the card and does not match', (
    WidgetTester tester,
  ) async {
    controller = await buildController();
    await settleTimers(tester);

    await drive(tester, () => controller.decide(Decision.decline));

    expect(controller.deck.length, 4);
    expect(controller.deck.first.firstName, 'Rohan');
    expect(controller.matchedProfile.value, isNull);
    expect(controller.submitting.value, isFalse);
    expect(controller.status.value, ScreenStatus.success);
    expect(backend.decisionsFor('u_arjun')['p_maya']?.decision, Decision.decline);
  });

  testWidgets('accept on a profile that liked me creates a match', (
    WidgetTester tester,
  ) async {
    controller = await buildController();
    await settleTimers(tester);

    await drive(tester, () => controller.decide(Decision.accept));

    expect(controller.matchedProfile.value?.firstName, 'Maya');
    expect(controller.deck.length, 4);
    expect(controller.status.value, ScreenStatus.success);

    controller.dismissMatch();
    expect(controller.matchedProfile.value, isNull);
  });

  testWidgets('accept on a profile that did not like me only shows a notice', (
    WidgetTester tester,
  ) async {
    controller = await buildController();
    await settleTimers(tester);
    await drive(tester, () => controller.decide(Decision.decline));

    await drive(tester, () => controller.decide(Decision.accept));

    expect(controller.deck.first.id, 'p_ananya');
    expect(backend.decisionsFor('u_arjun')['p_rohan']?.decision, Decision.accept);
    expect(controller.matchedProfile.value, isNull);
    expect(controller.message.value?.text, 'You liked Rohan');
  });

  testWidgets('second decide is ignored while the first is in flight', (
    WidgetTester tester,
  ) async {
    controller = await buildController();
    await settleTimers(tester);

    final Future<void> first = controller.decide(Decision.decline);
    final Future<void> second = controller.decide(Decision.decline);
    await drive(tester, () => first);
    await second;

    expect(controller.deck.length, 4);
  });

  testWidgets('forced swipe error keeps the card', (WidgetTester tester) async {
    controller = await buildController();
    await settleTimers(tester);
    AppConfig.forceDecideError = true;

    await drive(tester, () => controller.decide(Decision.accept));

    expect(controller.deck.length, 5);
    expect(controller.deck.first.id, 'p_maya');
    expect(controller.message.value?.text, ErrorMessages.decideFailed);
    expect(controller.submitting.value, isFalse);
  });

  testWidgets('load error shows error state, retry loads the deck', (
    WidgetTester tester,
  ) async {
    AppConfig.forceDiscoverError = true;
    controller = await buildController();
    await settleTimers(tester);

    expect(controller.status.value, ScreenStatus.error);
    expect(controller.errorMessage.value, ErrorMessages.discoverLoad);

    AppConfig.forceDiscoverError = false;
    await drive(tester, controller.loadCandidates);
    expect(controller.status.value, ScreenStatus.success);
    expect(controller.deck.length, 5);
  });

  testWidgets('empty deck shows empty status and reload restores declines', (
    WidgetTester tester,
  ) async {
    controller = await buildController();
    await settleTimers(tester);

    for (int i = 0; i < 5; i++) {
      await drive(tester, () => controller.decide(Decision.decline));
    }
    expect(controller.status.value, ScreenStatus.empty);
    expect(controller.deck, isEmpty);

    await drive(tester, controller.reload);
    expect(controller.status.value, ScreenStatus.success);
    expect(controller.deck.length, 5);
  });
}
