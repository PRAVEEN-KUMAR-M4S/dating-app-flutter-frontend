import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';

/// Connects the app to the real Firebase project (Auth and Firestore).
Future<void> initFirebase() async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}
