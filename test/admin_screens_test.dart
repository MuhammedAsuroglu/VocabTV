import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/models/audit_entry.dart';
import 'package:vocabtv_flutter/repositories/admin_repository.dart';
import 'package:vocabtv_flutter/router/routes_admin.dart';

import 'helpers/pump_app.dart';
import 'helpers/rules_source.dart';

Future<TestApp> _app(WidgetTester tester, {String? location, Size size = kTabletSize}) =>
    pumpApp(tester, role: AppRole.admin, location: location, size: size);

Future<void> _user(TestApp app, String uid, String name, {String role = 'student', bool active = true}) => app.db
    .collection(Collections.users)
    .doc(uid)
    .set({'email': '$uid@ornek.com', 'displayName': name, 'role': role, 'active': active});

Future<List<Map<String, dynamic>>> _all(TestApp app, String coll) async =>
    [for (final d in (await app.db.collection(coll).get()).docs) d.data()];

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  for (final size in [kPhoneSize, kTabletSize]) {
    testWidgets('admin ekranlari tasmadan acilir, bos durumlar (${size.width})', (tester) async {
      final app = await _app(tester, size: size);
      expect(find.byKey(const Key('count-all')), findsOneWidget);
      await app.go(AdminPaths.users);
      expect(find.byKey(const Key('user-search')), findsOneWidget);
      await app.go(AdminPaths.roles);
      expect(find.text('audit_logs'), findsOneWidget);
      await app.go(AdminPaths.lexicon);
      expect(find.text('Henüz eklenmiş kelime yok.'), findsOneWidget);
      await tester.tap(find.text('Çeviriler'));
      await tester.pumpAndSettle();
      expect(find.text('Henüz çeviri yok.'), findsOneWidget);
      await app.go(AdminPaths.audit);
      expect(find.text('Henüz denetim kaydı yok.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('ana sayfa rol bazinda sayar', (tester) async {
    final app = await _app(tester);
    await _user(app, 's1', 'Ali');
    await _user(app, 's2', 'Can', active: false);
    await tester.pumpAndSettle();
    Finder inTile(String key, String text) => find.descendant(of: find.byKey(Key(key)), matching: find.text(text));
    expect(inTile('count-all', '3'), findsOneWidget);
    expect(inTile('count-student', '2'), findsOneWidget);
    expect(inTile('count-student', '1 pasif'), findsOneWidget);
    expect(inTile('count-teacher', '0'), findsOneWidget);
  });

  testWidgets('rol degisince users + audit_logs + bildirim birlikte yazilir', (tester) async {
    final app = await _app(tester, location: AdminPaths.users);
    await _user(app, 's1', 'Ali Veli');
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const Key('edit-user-s1')));
    await _tap(tester, find.byKey(const Key('user-role')));
    await _tap(tester, find.text('Öğretmen').last);
    await _tap(tester, find.byKey(const Key('user-active')));
    await _tap(tester, find.text('Kaydet'));

    final user = (await app.db.collection(Collections.users).doc('s1').get()).data()!;
    expect(user['role'], 'teacher');
    expect(user['active'], isFalse);
    final logs = await _all(app, Collections.auditLogs);
    expect(logs.map((l) => l['action']).toSet(), {AuditEntry.roleChange, AuditEntry.deactivate});
    for (final l in logs) {
      expect(l.keys.toSet(), ruleCreateKeys(Collections.auditLogs).toSet());
      expect(l['actorId'], app.user!.uid);
      expect(l['targetPath'], 'users/s1');
    }
    final note = (await _all(app, Collections.notifications)).single;
    expect(note.keys.toSet(), ruleCreateKeys(Collections.notifications).toSet());
    expect(note['userId'], 's1');
    expect(note['type'], 'role');

    await app.go(AdminPaths.audit);
    expect(find.text('Rol değişikliği'), findsOneWidget);
    expect(find.textContaining('student -> teacher'), findsOneWidget);
  });

  testWidgets('admin kendi rolunu degistiremez', (tester) async {
    final app = await _app(tester, location: AdminPaths.users);
    final button = tester.widget<IconButton>(find.byKey(Key('edit-user-${app.user!.uid}')));
    expect(button.onPressed, isNull);
    expect(
      () => AdminRepository(app.db)
          .changeUser(actorId: app.user!.uid, target: app.user!, role: AppRole.student, active: true),
      throwsArgumentError,
    );
  });

  testWidgets('kullanici arama ve rol suzgeci', (tester) async {
    final app = await _app(tester, location: AdminPaths.users);
    await _user(app, 's1', 'İlker');
    await _user(app, 't1', 'Zeynep', role: 'teacher');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('user-search')), 'ilk');
    await tester.pumpAndSettle();
    expect(find.text('İlker'), findsOneWidget);
    expect(find.text('Zeynep'), findsNothing);
    await tester.enterText(find.byKey(const Key('user-search')), '');
    await _tap(tester, find.byKey(const Key('role-filter-teacher')));
    expect(find.text('Zeynep'), findsOneWidget);
    expect(find.text('İlker'), findsNothing);
  });

  testWidgets('matris: admin kilitli kutular, degisiklik kaydedilir ve denetlenir', (tester) async {
    final app = await _app(tester, location: AdminPaths.roles);
    // 1000 px: dort rol yan yana tablo (rol secme cipi yok).
    expect(find.byKey(const Key('role-tab-student')), findsNothing);
    Checkbox box(String key) => tester.widget<Checkbox>(find.byKey(Key(key)));
    for (final k in ['perm-admin-users-r', 'perm-admin-users-u', 'perm-admin-users-d', 'perm-admin-roles-u']) {
      expect(box(k).onChanged, isNull, reason: k);
    }
    expect(box('perm-teacher-lexicon-u').value, isFalse);
    await _tap(tester, find.byKey(const Key('perm-teacher-lexicon-u')));
    await _tap(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    await _tap(tester, find.byKey(const Key('confirm-dialog-ok')));

    final teacher = (await app.db.collection(Collections.roles).doc('teacher').get()).data()!;
    expect((teacher['perms'] as Map)['lexicon'], ['r', 'u']);
    expect(teacher.keys.toSet(), {'name', 'perms'});
    final log = (await _all(app, Collections.auditLogs)).single;
    expect(log['action'], AuditEntry.permsChange);
    expect(log['details'], 'lexicon +u');
  });

  testWidgets('dar ekranda matris kart gorunumu', (tester) async {
    await _app(tester, location: AdminPaths.roles, size: kPhoneSize);
    expect(find.byKey(const Key('role-tab-student')), findsOneWidget);
    expect(find.byKey(const Key('perm-teacher-users-r')), findsOneWidget);
    expect(find.byKey(const Key('perm-student-users-r')), findsNothing);
    await _tap(tester, find.byKey(const Key('role-tab-student')));
    expect(find.byKey(const Key('perm-student-users-r')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sozluk: ekle, duzenle, sil; her biri denetim kaydi', (tester) async {
    final app = await _app(tester, location: AdminPaths.lexicon, size: kPhoneSize);
    await _tap(tester, find.text('Kelime ekle'));
    await tester.enterText(find.byKey(const Key('word-lemma')), ' Harbor ');
    await tester.enterText(find.byKey(const Key('word-pos')), 'isim');
    await _tap(tester, find.text('Kaydet'));
    final word = (await app.db.collection(Collections.lexicon).doc('harbor').get()).data()!;
    expect(word.keys.toSet(), ruleCreateKeys(Collections.lexicon).toSet());
    expect(word['level'], 'A1');

    await _tap(tester, find.byTooltip('Düzenle'));
    await _tap(tester, find.byKey(const Key('word-level')));
    await _tap(tester, find.text('B2').last);
    await _tap(tester, find.text('Kaydet'));
    expect((await app.db.collection(Collections.lexicon).doc('harbor').get()).data()!['level'], 'B2');

    await _tap(tester, find.byTooltip('Sil'));
    await _tap(tester, find.byKey(const Key('confirm-dialog-ok')));
    expect(await _all(app, Collections.lexicon), isEmpty);
    expect((await _all(app, Collections.auditLogs)).map((l) => l['action']).toList()..sort(),
        [AuditEntry.lexiconDelete, AuditEntry.lexiconEdit, AuditEntry.lexiconEdit]);
  });

  testWidgets('ceviri: ekle ve arama; var olanin ustune yazilmaz', (tester) async {
    final app = await _app(tester, location: AdminPaths.lexicon);
    await _tap(tester, find.text('Çeviriler'));
    Future<void> add(String lemma, String text) async {
      await _tap(tester, find.text('Çeviri ekle'));
      await tester.enterText(find.byKey(const Key('translation-lemma')), lemma);
      await tester.enterText(find.byKey(const Key('translation-text')), text);
      await _tap(tester, find.text('Kaydet'));
    }

    await add('harbor', 'liman');
    await add('harbor', 'başka');
    final t = (await app.db.collection(Collections.translations).doc('harbor_tr').get()).data()!;
    expect(t.keys.toSet(), ruleCreateKeys(Collections.translations).toSet());
    expect(t['text'], 'liman');
    expect(t['source'], 'manual');
    expect(t['updatedBy'], app.user!.uid);

    await tester.enterText(find.byKey(const Key('lexicon-search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Aramana uyan kayıt yok.'), findsOneWidget);
  });
}
