import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../core/firebase_config.dart';

/// Firebase'i baslatir ve emulatore baglar. Uygulamada Firebase SDK'ya dogrudan dokunan tek yer burasi
/// ve repositories/firebase_*.dart dosyalaridir (docs/03 katman kurali).
class FirebaseService {
  FirebaseService._(this.auth, this.firestore);

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;

  static Future<FirebaseService> init() async {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: demoOptions['apiKey']!,
        appId: demoOptions['appId']!,
        messagingSenderId: demoOptions['messagingSenderId']!,
        projectId: demoOptions['projectId']!,
      ),
    );
    final auth = FirebaseAuth.instance;
    final firestore = FirebaseFirestore.instance;
    if (kUseEmulator) {
      final host = emulatorHost();
      await auth.useAuthEmulator(host, kAuthEmulatorPort);
      firestore.useFirestoreEmulator(host, kFirestoreEmulatorPort);
    }
    return FirebaseService._(auth, firestore);
  }
}
