import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase project `hesperis-b0660`. Public client config (not secrets),
/// written by hand so no GoogleService-Info.plist / google-services.json
/// wiring is needed at build time. The original files are kept next to the
/// native projects for reference.
class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  /// `null` on platforms without a Firebase app (web, desktop).
  static FirebaseOptions? get currentPlatform {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => ios,
      TargetPlatform.android => android,
      _ => null,
    };
  }

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyA9uIZGSg5x7EFaVd8-fPGwvtY9rsjxW4M',
    appId: '1:563428711499:ios:d6d5ac410f5db17df081ce',
    messagingSenderId: '563428711499',
    projectId: 'hesperis-b0660',
    storageBucket: 'hesperis-b0660.firebasestorage.app',
    iosBundleId: 'com.app.hesperis',
  );

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyCUKiGY0eRC4XAoSJCyzhm2oMtB1GdHX2I',
    appId: '1:563428711499:android:17c4a75287e6c92ef081ce',
    messagingSenderId: '563428711499',
    projectId: 'hesperis-b0660',
    storageBucket: 'hesperis-b0660.firebasestorage.app',
  );
}
