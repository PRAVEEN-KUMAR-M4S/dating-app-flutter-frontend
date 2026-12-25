import 'package:dating_app/core/fake/fake_backend.dart';
import 'package:dating_app/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fresh seeded fake backend on empty shared_preferences.
Future<FakeBackend> createBackend() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  return FakeBackend(prefs)..seedIfNeeded();
}

/// Minimal app with placeholder pages, used to test controller navigation.
Widget buildTestApp() {
  return GetMaterialApp(
    initialRoute: Routes.splash,
    getPages: <GetPage<dynamic>>[
      GetPage<void>(
        name: Routes.splash,
        page: () => const Text('splash-page'),
      ),
      GetPage<void>(
        name: Routes.login,
        page: () => const Text('login-page'),
      ),
      GetPage<void>(
        name: Routes.register,
        page: () => const Text('register-page'),
      ),
      GetPage<void>(
        name: Routes.completeSignup,
        page: () => const Text('complete-signup-page'),
      ),
      GetPage<void>(
        name: Routes.home,
        page: () => const Text('home-page'),
      ),
    ],
  );
}

/// Runs a controller action while advancing fake time (for delays and routes).
Future<void> drive(WidgetTester tester, Future<void> Function() action) async {
  bool done = false;
  Object? error;
  final Future<void> pending = action().catchError((Object e) {
    error = e;
  }).whenComplete(() {
    done = true;
  });
  for (int i = 0; i < 80 && !done; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
  await pending;
  if (error != null) throw error!;
  await tester.pumpAndSettle();
  expect(done, isTrue, reason: 'Controller action did not finish');
}

/// Lets timers and streams fire.
Future<void> settleTimers(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}
