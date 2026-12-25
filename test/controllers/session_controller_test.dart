import 'package:dating_app/core/config/app_config.dart';
import 'package:dating_app/core/fake/fake_backend.dart';
import 'package:dating_app/core/fake/fake_seed_data.dart';
import 'package:dating_app/features/auth/controller/session_controller.dart';
import 'package:dating_app/features/auth/repository/auth_repository.dart';
import 'package:dating_app/features/discover/controller/discover_controller.dart';
import 'package:dating_app/features/discover/repository/discover_repository.dart';
import 'package:dating_app/features/home/controller/home_controller.dart';
import 'package:dating_app/features/matches/controller/matches_controller.dart';
import 'package:dating_app/features/matches/repository/match_repository.dart';
import 'package:dating_app/features/profile/controller/profile_controller.dart';
import 'package:dating_app/features/profile/repository/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../helpers/test_harness.dart';

void main() {
  late FakeBackend backend;
  late SessionController session;

  setUp(() async {
    Get.testMode = true;
    AppConfig.apiDelay = Duration.zero;
    AppConfig.resetDebugFlags();
    backend = await createBackend();
    Get.put<AuthRepository>(FakeAuthRepository(backend));
    Get.put<ProfileRepository>(FakeProfileRepository(backend));
    Get.put<DiscoverRepository>(FakeDiscoverRepository(backend));
    Get.put<MatchRepository>(FakeMatchRepository(backend));
    session = Get.put<SessionController>(
      SessionController(
        Get.find<AuthRepository>(),
        Get.find<ProfileRepository>(),
      ),
    );
  });

  tearDown(() {
    Get.reset();
    AppConfig.resetDebugFlags();
    AppConfig.apiDelay = const Duration(milliseconds: 650);
  });

  testWidgets('no saved session opens Login', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());

    await drive(tester, session.restore);

    expect(session.user.value, isNull);
    expect(find.text('login-page'), findsOneWidget);
  });

  testWidgets('saved session with a full profile opens Home > Discover', (
    WidgetTester tester,
  ) async {
    await backend.setSession('u_arjun');
    await tester.pumpWidget(buildTestApp());

    await drive(tester, session.restore);

    expect(session.user.value?.email, 'arjun@example.com');
    expect(find.text('home-page'), findsOneWidget);
    expect(Get.parameters['tab'], '0');
  });

  testWidgets('session without a profile opens Home on the Profile tab', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime.now();
    await backend.upsertAccount(
      FakeAccount(
        id: 'u_new',
        email: 'new@example.com',
        password: 'password123',
        dateOfBirth: DateTime(now.year - 25, 1, 1),
        createdAt: now,
      ),
    );
    await backend.setSession('u_new');
    await tester.pumpWidget(buildTestApp());

    await drive(tester, session.restore);

    expect(session.user.value?.id, 'u_new');
    expect(find.text('home-page'), findsOneWidget);
    expect(Get.parameters['tab'], '2');
  });

  testWidgets('session without a date of birth opens Complete signup', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime.now();
    await backend.upsertAccount(
      FakeAccount(
        id: 'u_half',
        email: 'half@example.com',
        password: 'password123',
        dateOfBirth: null,
        createdAt: now,
      ),
    );
    await backend.setSession('u_half');
    await tester.pumpWidget(buildTestApp());

    await drive(tester, session.restore);

    expect(session.user.value?.needsDateOfBirth, isTrue);
    expect(find.text('complete-signup-page'), findsOneWidget);
  });

  testWidgets('logout clears the session and deletes user controllers', (
    WidgetTester tester,
  ) async {
    await backend.setSession('u_arjun');
    await tester.pumpWidget(buildTestApp());
    await drive(tester, session.restore);

    Get.put<HomeController>(HomeController());
    Get.put<DiscoverController>(
      DiscoverController(Get.find<DiscoverRepository>(), session),
    );
    Get.put<MatchesController>(
      MatchesController(Get.find<MatchRepository>(), session),
    );
    Get.put<ProfileController>(
      ProfileController(Get.find<ProfileRepository>(), session),
    );
    await settleTimers(tester);

    expect(Get.isRegistered<DiscoverController>(), isTrue);
    expect(Get.isRegistered<MatchesController>(), isTrue);
    expect(Get.isRegistered<ProfileController>(), isTrue);

    await drive(tester, session.signOut);

    expect(session.user.value, isNull);
    expect(backend.sessionUserId, isNull);
    expect(Get.isRegistered<HomeController>(), isFalse);
    expect(Get.isRegistered<DiscoverController>(), isFalse);
    expect(Get.isRegistered<MatchesController>(), isFalse);
    expect(Get.isRegistered<ProfileController>(), isFalse);
    expect(find.text('login-page'), findsOneWidget);
  });
}
