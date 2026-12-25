import 'package:flutter/foundation.dart';

/// App configuration and debug switches.
class AppConfig {
  AppConfig._();

  /// Use the local Firebase emulators and the local Express API.
  /// Pass --dart-define=USE_EMULATORS=false to use a real Firebase project.
  static const bool useEmulators = bool.fromEnvironment(
    'USE_EMULATORS',
    defaultValue: true,
  );

  /// Project id of the emulator setup (same as the backend .firebaserc).
  static const String emulatorProjectId = 'demo-kindred';

  /// Optional override for the emulator host, e.g. a physical device.
  static const String _emulatorHostOverride = String.fromEnvironment(
    'EMULATOR_HOST',
  );

  /// Optional override for the Express API URL.
  static const String _apiBaseUrlOverride = String.fromEnvironment(
    'API_BASE_URL',
  );

  /// Host that reaches this computer from the emulator or browser.
  static String get emulatorHost {
    if (_emulatorHostOverride.isNotEmpty) return _emulatorHostOverride;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return '10.0.2.2';
    }
    return '127.0.0.1';
  }

  /// Base URL of the Express backend.
  static String get apiBaseUrl {
    if (_apiBaseUrlOverride.isNotEmpty) return _apiBaseUrlOverride;
    return 'http://$emulatorHost:3000';
  }

  /// Simulated network delay for the fake repositories.
  static Duration apiDelay = const Duration(milliseconds: 650);

  // Debug switches to force errors.
  static bool forceAuthError = false;
  static bool forceProfileLoadError = false;
  static bool forceProfileSaveError = false;
  static bool forceDiscoverError = false;
  static bool forceDecideError = false;
  static bool forceMatchesError = false;

  /// When true, register creates the account but does not save the date of birth.
  static bool simulateHalfSignup = false;

  static void resetDebugFlags() {
    forceAuthError = false;
    forceProfileLoadError = false;
    forceProfileSaveError = false;
    forceDiscoverError = false;
    forceDecideError = false;
    forceMatchesError = false;
    simulateHalfSignup = false;
  }
}
