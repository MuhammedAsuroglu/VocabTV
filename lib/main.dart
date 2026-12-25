import 'package:flutter/material.dart';

import 'app.dart';
import 'repositories/firebase_auth_repository.dart';
import 'services/app_services.dart';
import 'services/firebase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebase = await FirebaseService.init();
  runApp(VocabTvApp(
    services: AppServices(
      db: firebase.firestore,
      auth: FirebaseAuthRepository(firebase.auth, firebase.firestore),
    ),
  ));
}
