/// Example Firebase options for local development only.
/// Copy to `firebase_options.dart` (gitignored) or run the owner setup in
/// docs/OWNER_INPUTS_REQUIRED.md before enabling push in a real build.
library;

import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return android;
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'DEV_PLACEHOLDER_API_KEY',
    appId: '1:000000000000:android:dev0000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'crypto-signals-dev-placeholder',
  );
}
