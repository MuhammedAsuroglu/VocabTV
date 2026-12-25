import 'package:cloud_firestore/cloud_firestore.dart';

import '../repositories/auth_repository.dart';

/// Uygulamanin disaridan aldigi baglantilar. app.dart bunu Provider ile koke koyar.
/// Moduller kendi repository'lerini burada KAYDETMEZ (ortak kayit dosyasi paralel calisan ajanlarda
/// cakisma yaratirdi); ihtiyac aninda kendileri olusturur:
///   `final repo = UserRepository(context.read<AppServices>().db);`
/// main.dart gercek Firebase'i, testler (test/helpers/pump_app.dart) FakeFirebaseFirestore'u verir.
class AppServices {
  const AppServices({required this.db, required this.auth});

  final FirebaseFirestore db;
  final AuthRepository auth;
}
