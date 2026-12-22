// Placeholder. Run `flutterfire configure` to replace this file with the real
// configuration of your Firebase project (see README.md).
// Without it the game works offline and the online leaderboard is disabled.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform =>
      throw UnsupportedError('Firebase non configurato');
}
