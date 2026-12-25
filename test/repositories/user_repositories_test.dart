import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/models/app_user.dart';
import 'package:vocabtv_flutter/models/role_perms.dart';
import 'package:vocabtv_flutter/models/user_settings.dart';
import 'package:vocabtv_flutter/repositories/role_repository.dart';
import 'package:vocabtv_flutter/repositories/user_repository.dart';
import 'package:vocabtv_flutter/repositories/user_settings_repository.dart';

import '../helpers/pump_app.dart';
import '../helpers/rules_source.dart';

void main() {
  group('alan listeleri kurallarla ayni (kurallar dogruluk kaynagi)', () {
    test('users: kayit alanlari kuralin onlyKeys listesinde', () {
      final keys = {...testUser(AppRole.student).toCreateMap().keys, AppUser.fCreatedAt, AppUser.fUpdatedAt};
      expect(ruleCreateKeys(Collections.users).toSet(), keys);
    });

    test('users: kendi profili ve admin guncellemesi kuralin changedOnly listelerine uyuyor', () {
      final lists = ruleUpdateKeys(Collections.users).map((l) => l.toSet()).toList();
      final self = {...AppUser.selfUpdateMap(displayName: 'Ad', level: 'B1').keys, AppUser.fUpdatedAt};
      final admin = {...AppUser.adminUpdateMap(role: AppRole.teacher, active: false).keys, AppUser.fUpdatedAt};
      expect(lists, contains(equals(self)));
      expect(lists, contains(equals(admin)));
    });

    test('user_settings: tam dokuman kuralin onlyKeys listesi', () {
      const s = UserSettings(dailyGoal: 30, theme: 'dark', reminderHour: 20);
      expect(s.toMap().keys.toSet(), ruleCreateKeys(Collections.userSettings).toSet());
      expect(UserSettings.defaults.toMap().keys.toSet().difference(ruleCreateKeys(Collections.userSettings).toSet()),
          isEmpty);
    });

    test('roles: yazilan alanlar name ve perms', () {
      final r = RolePerms.fromMap('student', Map<String, dynamic>.from(seedRoles()['student'] as Map));
      expect(r.toMap().keys.toSet(), {RolePerms.fName, RolePerms.fPerms});
    });
  });

  group('UserRepository', () {
    late FakeFirebaseFirestore db;
    late UserRepository repo;
    final user = testUser(AppRole.student);

    setUp(() async {
      db = FakeFirebaseFirestore();
      repo = UserRepository(db);
      await db.collection(Collections.users).doc(user.uid).set(user.toCreateMap());
    });

    test('get profili okur, olmayan uid icin null', () async {
      expect((await repo.get(user.uid))!.displayName, user.displayName);
      expect(await repo.get('yok'), isNull);
    });

    test('updateOwnProfile ad ve seviyeyi yazar, rol/aktiflige dokunmaz', () async {
      await repo.updateOwnProfile(user.uid, displayName: '  Yeni Ad ', level: 'B2');
      final u = (await repo.get(user.uid))!;
      expect(u.displayName, 'Yeni Ad');
      expect(u.level, 'B2');
      expect(u.role, AppRole.student);
      expect(u.active, isTrue);
    });

    test('setRoleAndActive rolu ve aktifligi degistirir', () async {
      await repo.setRoleAndActive(user.uid, role: AppRole.teacher, active: false);
      final u = (await repo.get(user.uid))!;
      expect(u.role, AppRole.teacher);
      expect(u.active, isFalse);
    });

    test('watchAll ada gore sirali, rolu bozuk profili atlar', () async {
      await db.collection(Collections.users).doc('x').set({'displayName': 'Aaa', 'role': 'superuser', 'active': true});
      await db.collection(Collections.users).doc('t1').set(testUser(AppRole.teacher).toCreateMap());
      final list = await repo.watchAll().first;
      expect(list.map((u) => u.uid), [user.uid, 't1']); // ad sirasi: 'Ogrenci' < 'Ogretmen'
    });
  });

  group('UserSettingsRepository', () {
    test('dokuman yoksa varsayilan, kaydedince ayni deger okunur', () async {
      final repo = UserSettingsRepository(FakeFirebaseFirestore());
      expect(await repo.get('u1'), UserSettings.defaults);
      const s = UserSettings(dailyGoal: 50, theme: 'dark', reminderHour: 9);
      await repo.save('u1', s);
      expect(await repo.get('u1'), s);
      expect(await repo.watch('u1').first, s);
    });

    test('kuralin reddedecegi deger yazilmadan reddedilir', () {
      final repo = UserSettingsRepository(FakeFirebaseFirestore());
      expect(() => repo.save('u1', const UserSettings(dailyGoal: 3)), throwsArgumentError);
      expect(() => repo.save('u1', const UserSettings(theme: 'neon')), throwsArgumentError);
    });

    test('bozuk dokuman varsayilana duser', () {
      final s = UserSettings.fromMap({'dailyGoal': 9999, 'theme': 'neon', 'reminderHour': 30});
      expect(s, UserSettings.defaults);
    });
  });

  group('RoleRepository / RolePerms', () {
    test('tohum verisinden okunan matris can() ile sorgulanir', () async {
      final repo = RoleRepository(await seededFirestore());
      final student = (await repo.get('student'))!;
      expect(student.name, 'Öğrenci');
      expect(student.can(Collections.savedWords, Op.update), isTrue);
      expect(student.can(Collections.roles, Op.create), isFalse);
      expect(student.can(Collections.auditLogs, Op.read), isFalse);
      expect(await repo.get('yok'), isNull);
      expect(await repo.watchAll().first, hasLength(4));
    });

    test('tanimsiz islem harfleri atilir', () {
      final r = RolePerms.fromMap('x', {
        'name': 'X',
        'perms': {
          'shows': ['r', 'z', 1],
        },
      });
      expect(r.perms['shows'], {'r'});
    });
  });
}
