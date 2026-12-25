import 'package:dating_app/core/config/app_config.dart';
import 'package:dating_app/core/errors/error_messages.dart';
import 'package:dating_app/core/fake/fake_backend.dart';
import 'package:dating_app/features/auth/controller/auth_controller.dart';
import 'package:dating_app/features/auth/controller/session_controller.dart';
import 'package:dating_app/features/auth/repository/auth_repository.dart';
import 'package:dating_app/features/profile/repository/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../helpers/test_harness.dart';

void main() {
  late FakeBackend backend;
  late AuthController auth;
  late SessionController session;

  setUp(() async {
    Get.testMode = true;
    AppConfig.apiDelay = Duration.zero;
    AppConfig.resetDebugFlags();
    backend = await createBackend();
    Get.put<AuthRepository>(FakeAuthRepository(backend));
    Get.put<ProfileRepository>(FakeProfileRepository(backend));
    session = Get.put<SessionController>(
      SessionController(
        Get.find<AuthRepository>(),
        Get.find<ProfileRepository>(),
      ),
    );
    auth = Get.put<AuthController>(
      AuthController(Get.find<AuthRepository>(), session),
      permanent: true,
    );
  });

  tearDown(() {
    Get.reset();
    AppConfig.resetDebugFlags();
    AppConfig.apiDelay = const Duration(milliseconds: 650);
  });

  testWidgets('login shows inline errors and does not navigate', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    auth.startLogin();
    auth.emailController.text = 'not-an-email';
    auth.passwordController.text = '123';

    await drive(tester, auth.submitLogin);

    expect(auth.fieldErrors['email'], isNotNull);
    expect(auth.fieldErrors['password'], isNotNull);
    expect(auth.submitting.value, isFalse);
    expect(session.user.value, isNull);
    expect(find.text('splash-page'), findsOneWidget);
  });

  testWidgets('login with wrong password shows form error', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    auth.startLogin();
    auth.emailController.text = 'arjun@example.com';
    auth.passwordController.text = 'wrongpass';

    await drive(tester, auth.submitLogin);

    expect(auth.formError.value, ErrorMessages.invalidCredentials);
    expect(session.user.value, isNull);
  });

  testWidgets('login with the test account opens Home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    auth.startLogin();
    auth.emailController.text = 'arjun@example.com';
    auth.passwordController.text = 'password123';

    await drive(tester, auth.submitLogin);

    expect(auth.formError.value, isEmpty);
    expect(session.user.value?.email, 'arjun@example.com');
    expect(find.text('home-page'), findsOneWidget);
  });

  testWidgets('forced auth error shows the network message', (
    WidgetTester tester,
  ) async {
    AppConfig.forceAuthError = true;
    await tester.pumpWidget(buildTestApp());
    auth.startLogin();
    auth.emailController.text = 'arjun@example.com';
    auth.passwordController.text = 'password123';

    await drive(tester, auth.submitLogin);

    expect(auth.formError.value, ErrorMessages.network);
    expect(session.user.value, isNull);
  });

  testWidgets('register rejects an underage date of birth', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    auth.startRegister();
    auth.emailController.text = 'new@example.com';
    auth.passwordController.text = 'password123';
    final DateTime now = DateTime.now();
    auth.setDateOfBirth(DateTime(now.year - 16, 1, 1));

    await drive(tester, auth.submitRegister);

    expect(
      auth.fieldErrors['dateOfBirth'],
      'Kindred is strictly 18+ only. Please enter a valid adult date.',
    );
    expect(session.user.value, isNull);
    expect(find.text('splash-page'), findsOneWidget);
  });

  testWidgets('register success opens Home on the Profile tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    auth.startRegister();
    auth.emailController.text = 'new@example.com';
    auth.passwordController.text = 'password123';
    final DateTime now = DateTime.now();
    auth.setDateOfBirth(DateTime(now.year - 25, 1, 1));

    await drive(tester, auth.submitRegister);

    expect(session.user.value?.email, 'new@example.com');
    expect(session.user.value?.dateOfBirth, isNotNull);
    expect(find.text('home-page'), findsOneWidget);
    expect(Get.parameters['tab'], '2');
  });

  testWidgets('register rejects an email that already exists', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    auth.startRegister();
    auth.emailController.text = 'arjun@example.com';
    auth.passwordController.text = 'password123';
    final DateTime now = DateTime.now();
    auth.setDateOfBirth(DateTime(now.year - 25, 1, 1));

    await drive(tester, auth.submitRegister);

    expect(auth.formError.value, ErrorMessages.emailInUse);
  });

  testWidgets('half signup goes to Complete signup, then Home', (
    WidgetTester tester,
  ) async {
    AppConfig.simulateHalfSignup = true;
    await tester.pumpWidget(buildTestApp());
    auth.startRegister();
    auth.emailController.text = 'half@example.com';
    auth.passwordController.text = 'password123';
    final DateTime now = DateTime.now();
    auth.setDateOfBirth(DateTime(now.year - 25, 1, 1));

    await drive(tester, auth.submitRegister);

    expect(session.user.value?.needsDateOfBirth, isTrue);
    expect(find.text('complete-signup-page'), findsOneWidget);

    auth.startCompleteSignup();
    await drive(tester, auth.submitCompleteSignup);
    expect(auth.fieldErrors['dateOfBirth'], isNotNull);
    expect(session.user.value?.needsDateOfBirth, isTrue);

    auth.setDateOfBirth(DateTime(now.year - 24, 6, 1));
    await drive(tester, auth.submitCompleteSignup);

    expect(session.user.value?.needsDateOfBirth, isFalse);
    expect(find.text('home-page'), findsOneWidget);
    expect(Get.parameters['tab'], '2');
  });
}
