import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/providers/auth_provider.dart';
import 'package:vocabtv_flutter/providers/permission_provider.dart';
import 'package:vocabtv_flutter/repositories/role_repository.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/pump_app.dart';

void main() {
  late FakeAuthRepository authRepo;
  late AuthProvider auth;
  late PermissionProvider perms;

  Future<void> setUpWith(FakeFirebaseFirestore db) async {
    authRepo = FakeAuthRepository();
    for (final r in AppRole.values) {
      authRepo.addAccount(testUser(r), kTestPassword);
    }
    auth = AuthProvider(authRepo);
    perms = PermissionProvider(RoleRepository(db), auth);
  }

  Future<void> signInAs(AppRole role) async {
    await authRepo.signIn(email: testUser(role).email, password: kTestPassword);
    await pumpEventQueue();
  }

  tearDown(() {
    perms.dispose();
    auth.dispose();
  });

  test('giris yokken her sey kapali (varsayilan ret)', () async {
    await setUpWith(await seededFirestore());
    expect(perms.loaded, isFalse);
    expect(perms.can(Collections.shows, Op.read), isFalse);
  });

  test('ogrenci matristeki izinleri alir, olmayanlari almaz', () async {
    await setUpWith(await seededFirestore());
    await signInAs(AppRole.student);
    expect(perms.loaded, isTrue);
    expect(perms.can(Collections.savedWords, Op.update), isTrue);
    expect(perms.can(Collections.episodes, Op.create), isTrue);
    expect(perms.can(Collections.roles, Op.create), isFalse);
    expect(perms.can(Collections.users, Op.delete), isFalse);
  });

  test('veli yalnizca okur: kelime/kart yazma izni yok', () async {
    await setUpWith(await seededFirestore());
    await signInAs(AppRole.observer);
    expect(perms.can(Collections.savedWords, Op.read), isTrue);
    expect(perms.can(Collections.savedWords, Op.create), isFalse);
    expect(perms.can(Collections.observerLinks, Op.create), isTrue);
  });

  test('admin roller matrisini degistirebilir; cikista izinler temizlenir', () async {
    await setUpWith(await seededFirestore());
    await signInAs(AppRole.admin);
    expect(perms.can(Collections.roles, Op.update), isTrue);
    await authRepo.signOut();
    await pumpEventQueue();
    expect(perms.loaded, isFalse);
    expect(perms.can(Collections.roles, Op.update), isFalse);
  });

  test('rol dokumani yoksa hic izin verilmez', () async {
    await setUpWith(FakeFirebaseFirestore());
    await signInAs(AppRole.teacher);
    expect(perms.loading, isFalse);
    expect(perms.loaded, isFalse);
    expect(perms.can(Collections.classes, Op.create), isFalse);
  });

  test('reload matristeki degisikligi okur', () async {
    final db = await seededFirestore();
    await setUpWith(db);
    await signInAs(AppRole.teacher);
    expect(perms.can(Collections.lexicon, Op.update), isFalse);
    await db.collection(Collections.roles).doc('teacher').update({
      'perms.lexicon': ['r', 'u'],
    });
    await perms.reload();
    expect(perms.can(Collections.lexicon, Op.update), isTrue);
  });
}
