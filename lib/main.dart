import 'package:flutter/material.dart';

import 'app.dart';
import 'repositories/firebase_auth_repository.dart';
import 'services/firebase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebase = await FirebaseService.init();
  runApp(VocabTvApp(authRepository: FirebaseAuthRepository(firebase.auth, firebase.firestore)));
}
