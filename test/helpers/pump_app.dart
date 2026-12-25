import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vocabtv_flutter/app.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/models/app_user.dart';
import 'package:vocabtv_flutter/services/app_services.dart';

import 'fake_auth_repository.dart';
import 'rules_source.dart';

/// Telefon ve tablet olculeri: dar ekranda NavigationBar, genis ekranda NavigationRail (RoleShell).
const kPhoneSize = Size(360, 740);
const kTabletSize = Size(1000, 800);

/// Kurulmus uygulama: testler sahte veritabanina veri koyar, adres degistirir.
class TestApp {
  TestApp(this.tester, this.db, this.auth, this.user);

  final WidgetTester tester;
  final FakeFirebaseFirestore db;
  final FakeAuthRepository auth;

  /// Girisli kullanici; role: null ile kurulduysa null.
  final AppUser? user;

  GoRouter get router => GoRouter.of(tester.element(find.byType(Navigator).first));

  /// Adrese git (sekme gecisi gibi; geri tusu gecmisi olusmaz) ve animasyonlarin bitmesini bekle.
  Future<void> go(String location) async {
    router.go(location);
    await tester.pumpAndSettle();
  }

  /// Ustune ac (alt sayfa gibi; geri tusu onceki sayfaya doner).
  Future<void> push(String location) async {
    router.push(location);
    await tester.pumpAndSettle();
  }
}

/// Ornek kullanicilar: rol basina bir tane, uid'ler sabit (testler belge kimligi kurarken kullanir).
AppUser testUser(AppRole role) => AppUser(
      uid: '${role.id}-1',
      email: '${role.id}@ornek.com',
      displayName: 'Deneme ${role.label}',
      role: role,
      active: true,
    );

const kTestPassword = 'sifre1234';

/// roles koleksiyonuna firebase/seed/roles.json'u yazar (gercek tohum betigiyle ayni veri).
Future<void> seedRolesInto(FakeFirebaseFirestore db) async {
  for (final e in seedRoles().entries) {
    await db.collection(Collections.roles).doc(e.key).set(Map<String, dynamic>.from(e.value as Map));
  }
}

/// Roller yuklu sahte Firestore. Testler buna kendi verisini ekler.
Future<FakeFirebaseFirestore> seededFirestore() async {
  final db = FakeFirebaseFirestore();
  await seedRolesInto(db);
  return db;
}

/// Uygulamayi verilen rolde GIRIS YAPMIS olarak kurar:
/// - FakeFirebaseFirestore: roles tohum verisi + users/{uid} profili (+ [db] verilirse onun icerigi),
/// - FakeAuthRepository: kullanici hesabi, girisi yapilmis,
/// - ekran boyutu [size] (varsayilan telefon), istenirse [location] adresine gidilir.
/// role: null -> oturum kapali, giris ekraninda acilir.
///
/// Ornek:
///   final app = await pumpApp(tester, role: AppRole.student, location: '/student/library');
///   await app.db.collection('episodes').add({...});
Future<TestApp> pumpApp(
  WidgetTester tester, {
  AppRole? role = AppRole.student,
  Size size = kPhoneSize,
  String? location,
  FakeFirebaseFirestore? db,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final firestore = db ?? FakeFirebaseFirestore();
  await seedRolesInto(firestore);
  final auth = FakeAuthRepository();
  final user = role == null ? null : testUser(role);
  if (user != null) {
    auth.addAccount(user, kTestPassword);
    await firestore.collection(Collections.users).doc(user.uid).set(user.toCreateMap());
  }

  await tester.pumpWidget(VocabTvApp(services: AppServices(db: firestore, auth: auth)));
  if (user == null) {
    auth.emitSignedOut();
  } else {
    await auth.signIn(email: user.email, password: kTestPassword);
  }
  await tester.pumpAndSettle();

  final app = TestApp(tester, firestore, auth, user);
  if (location != null) await app.go(location);
  return app;
}
