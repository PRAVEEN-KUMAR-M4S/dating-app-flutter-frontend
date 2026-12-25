import 'package:dating_app/core/config/app_config.dart';
import 'package:dating_app/core/constants/app_constants.dart';
import 'package:dating_app/core/fake/fake_backend.dart';
import 'package:dating_app/core/state/screen_status.dart';
import 'package:dating_app/features/auth/controller/session_controller.dart';
import 'package:dating_app/features/auth/model/private_user_model.dart';
import 'package:dating_app/features/auth/repository/auth_repository.dart';
import 'package:dating_app/features/discover/repository/discover_repository.dart';
import 'package:dating_app/features/matches/controller/matches_controller.dart';
import 'package:dating_app/features/matches/repository/match_repository.dart';
import 'package:dating_app/features/profile/repository/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../helpers/test_harness.dart';

void main() {
  late FakeBackend backend;
  late SessionController session;

  Future<void> registerDeps(String userId) async {
    Get.put<AuthRepository>(FakeAuthRepository(backend));
    Get.put<ProfileRepository>(FakeProfileRepository(backend));
    Get.put<MatchRepository>(FakeMatchRepository(backend));
    Get.put<DiscoverRepository>(FakeDiscoverRepository(backend));
    session = Get.put<SessionController>(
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
  }

  MatchesController build() {
    return Get.put<MatchesController>(
      MatchesController(Get.find<MatchRepository>(), session),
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

  testWidgets('stream emits the seeded matches for the test account', (
    WidgetTester tester,
  ) async {
    await registerDeps('u_arjun');
    final MatchesController controller = build();
    await settleTimers(tester);

    expect(controller.status.value, ScreenStatus.success);
    expect(controller.matches.length, 3);
    expect(controller.matches.first.firstName, 'Nisha');
    expect(controller.matches.first.city, 'Kochi');
    expect(controller.matches.last.firstName, 'Tara');
  });

  testWidgets('a new accept that matches updates the stream', (
    WidgetTester tester,
  ) async {
    await registerDeps('u_arjun');
    final MatchesController controller = build();
    await settleTimers(tester);

    await drive(
      tester,
      () => Get.find<DiscoverRepository>().decide(
        userId: 'u_arjun',
        profileId: 'p_maya',
        decision: Decision.accept,
      ),
    );
    await settleTimers(tester);

    expect(controller.matches.length, 4);
    expect(controller.matches.first.firstName, 'Maya');
    expect(controller.matches.first.matchedLabel(), 'Just now');
  });

  testWidgets('empty status for an account with no matches', (
    WidgetTester tester,
  ) async {
    await registerDeps('u_priya');
    final MatchesController controller = build();
    await settleTimers(tester);

    expect(controller.status.value, ScreenStatus.empty);
    expect(controller.matches, isEmpty);
  });

  testWidgets('forced error shows error state, refresh loads matches', (
    WidgetTester tester,
  ) async {
    AppConfig.forceMatchesError = true;
    await registerDeps('u_arjun');
    final MatchesController controller = build();
    await settleTimers(tester);

    expect(controller.status.value, ScreenStatus.error);
    expect(controller.errorMessage.value, isNotEmpty);

    AppConfig.forceMatchesError = false;
    await drive(tester, controller.reloadMatches);
    await settleTimers(tester);
    expect(controller.status.value, ScreenStatus.success);
    expect(controller.matches.length, 3);
  });

  testWidgets('dispose cancels the stream subscription', (
    WidgetTester tester,
  ) async {
    await registerDeps('u_arjun');
    final MatchesController controller = build();
    await settleTimers(tester);
    expect(controller.matches.length, 3);

    Get.delete<MatchesController>(force: true);
    expect(Get.isRegistered<MatchesController>(), isFalse);

    await drive(
      tester,
      () => Get.find<DiscoverRepository>().decide(
        userId: 'u_arjun',
        profileId: 'p_maya',
        decision: Decision.accept,
      ),
    );
    await settleTimers(tester);
    expect(controller.matches.length, 3);
  });
}
