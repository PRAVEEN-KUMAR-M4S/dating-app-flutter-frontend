import 'package:dating_app/core/age/age_calculator.dart';
import 'package:dating_app/core/config/app_config.dart';
import 'package:dating_app/core/errors/error_messages.dart';
import 'package:dating_app/core/fake/fake_backend.dart';
import 'package:dating_app/core/fake/fake_seed_data.dart';
import 'package:dating_app/core/state/screen_status.dart';
import 'package:dating_app/features/auth/controller/session_controller.dart';
import 'package:dating_app/features/auth/model/private_user_model.dart';
import 'package:dating_app/features/auth/repository/auth_repository.dart';
import 'package:dating_app/features/profile/controller/profile_controller.dart';
import 'package:dating_app/features/profile/model/profile_model.dart';
import 'package:dating_app/features/profile/repository/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../helpers/test_harness.dart';

void main() {
  late FakeBackend backend;
  late ProfileController controller;

  Future<ProfileController> buildController({String userId = 'u_arjun'}) async {
    Get.put<AuthRepository>(FakeAuthRepository(backend));
    Get.put<ProfileRepository>(FakeProfileRepository(backend));
    final SessionController session = Get.put<SessionController>(
      SessionController(
        Get.find<AuthRepository>(),
        Get.find<ProfileRepository>(),
      ),
    );
    await session.signIn(
      PrivateUserModel(
        id: userId,
        email: 'arjun@example.com',
        dateOfBirth: DateTime(1997, 4, 12),
        createdAt: DateTime(2026, 12, 1),
      ),
    );
    return Get.put<ProfileController>(
      ProfileController(Get.find<ProfileRepository>(), session),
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

  testWidgets('loads the saved profile', (WidgetTester tester) async {
    controller = await buildController();
    await settleTimers(tester);

    expect(controller.status.value, ScreenStatus.success);
    expect(controller.fullNameController.text, 'Arjun Nair');
    expect(controller.cityController.text, 'Kochi');
    expect(controller.selectedGender.value, 'Man');
    expect(controller.selectedInterests.contains('Coffee'), isTrue);
    expect(
      controller.age.value,
      AgeCalculator.age(DateTime(1997, 4, 12)),
    );
  });

  testWidgets('new account starts with an empty form and read-only age', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime.now();
    await backend.upsertAccount(
      FakeAccount(
        id: 'u_new',
        email: 'new@example.com',
        password: 'password123',
        dateOfBirth: DateTime(1997, 4, 12),
        createdAt: now,
      ),
    );
    controller = await buildController(userId: 'u_new');
    await settleTimers(tester);

    expect(controller.status.value, ScreenStatus.success);
    expect(controller.fullNameController.text, isEmpty);
    expect(controller.age.value, AgeCalculator.age(DateTime(1997, 4, 12)));
  });

  testWidgets('shows error state when loading fails, retry works', (
    WidgetTester tester,
  ) async {
    AppConfig.forceProfileLoadError = true;
    controller = await buildController();
    await settleTimers(tester);

    expect(controller.status.value, ScreenStatus.error);
    expect(controller.errorMessage.value, ErrorMessages.profileLoad);

    AppConfig.forceProfileLoadError = false;
    await drive(tester, controller.loadProfile);
    expect(controller.status.value, ScreenStatus.success);
  });

  testWidgets('blocks invalid saves and shows inline errors', (
    WidgetTester tester,
  ) async {
    controller = await buildController();
    await settleTimers(tester);

    controller.fullNameController.text = '';
    controller.selectGender('');
    controller.cityController.text = '';
    controller.bioController.text = '';
    controller.selectedInterests.clear();

    await drive(tester, controller.saveProfile);

    expect(controller.fieldErrors['fullName'], isNotNull);
    expect(controller.fieldErrors['gender'], isNotNull);
    expect(controller.fieldErrors['city'], isNotNull);
    expect(controller.fieldErrors['bio'], isNotNull);
    expect(controller.fieldErrors['interests'], isNotNull);
    expect(controller.submitting.value, isFalse);
    expect(backend.profileFor('u_arjun')?.fullName, 'Arjun Nair');
  });

  testWidgets('saves a valid profile and shows a notice', (
    WidgetTester tester,
  ) async {
    controller = await buildController();
    await settleTimers(tester);

    controller.fullNameController.text = 'Arjun K. Nair';
    controller.selectGender('Man');
    controller.cityController.text = 'Bengaluru';
    controller.bioController.text = 'Architect, coffee lover, weekend cyclist.';
    controller.toggleInterest('Cycling');

    await drive(tester, controller.saveProfile);

    final ProfileModel? saved = backend.profileFor('u_arjun');
    expect(saved?.fullName, 'Arjun K. Nair');
    expect(saved?.city, 'Bengaluru');
    expect(saved?.interests.contains('Cycling'), isTrue);
    expect(controller.message.value?.text, ErrorMessages.profileSaved);
    expect(controller.submitting.value, isFalse);
  });

  testWidgets('forced save error keeps the form and shows the error', (
    WidgetTester tester,
  ) async {
    controller = await buildController();
    await settleTimers(tester);
    AppConfig.forceProfileSaveError = true;

    await drive(tester, controller.saveProfile);

    expect(controller.message.value?.text, ErrorMessages.profileSave);
    expect(controller.submitting.value, isFalse);
    expect(backend.profileFor('u_arjun')?.fullName, 'Arjun Nair');
  });
}
