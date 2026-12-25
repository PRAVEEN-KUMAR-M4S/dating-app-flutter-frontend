import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';
import 'app_config.dart';

/// Connects the app to Firebase Auth and Cloud Firestore.
/// Uses the local emulators by default, matching the Express backend.
Future<void> initFirebase() async {
  if (AppConfig.useEmulators) {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: _emulatorOptions);
    }
    final String host = AppConfig.emulatorHost;
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    return;
  }
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}

const FirebaseOptions _emulatorOptions = FirebaseOptions(
  apiKey: 'emulator-api-key',
  appId: '1:1234567890:android:kindred',
  messagingSenderId: '1234567890',
  projectId: AppConfig.emulatorProjectId,
);
