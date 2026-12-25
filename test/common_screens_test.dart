import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/models/inbox_item.dart';
import 'package:vocabtv_flutter/repositories/observer_link_repository.dart';

import 'helpers/pump_app.dart';
import 'helpers/rules_source.dart';

Future<void> _notify(TestApp app, String id, {String title = 'Yeni ödev', bool read = false, String? userId}) {
  return app.db.collection(Collections.notifications).doc(id).set(InboxItem.createMap(
        userId: userId ?? app.user!.uid,
        fromId: 'teacher-1',
        type: 'assignment',
        title: title,
        body: 'Ayrıntı',
      )..[InboxItem.fRead] = read);
}

Future<Map<String, dynamic>?> _read(TestApp app, String coll, String id) async =>
    (await app.db.collection(coll).doc(id).get()).data();

void main() {
  for (final size in [kPhoneSize, kTabletSize]) {
    testWidgets('bildirim bos durum (${size.width})', (tester) async {
      await pumpApp(tester, location: '/notifications', size: size);
      expect(find.text('Henüz bildirimin yok.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('profil ve ayarlar tasmadan acilir (${size.width})', (tester) async {
      final app = await pumpApp(tester, location: '/profile', size: size);
      expect(find.text(app.user!.email), findsOneWidget);
      expect(find.text('Henüz kodun yok.'), findsOneWidget);
      await app.go('/settings');
      expect(find.byKey(const Key('settings-goal')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('yalniz kendi bildirimlerim; dokununca okundu, hepsini okundu yap', (tester) async {
    final app = await pumpApp(tester);
    await _notify(app, 'n1', title: 'Birinci');
    await _notify(app, 'n2', title: 'İkinci');
    await _notify(app, 'n3', title: 'Başkasının', userId: 'x');
    await app.go('/notifications');
    expect(find.text('Birinci'), findsOneWidget);
    expect(find.text('Başkasının'), findsNothing);

    await tester.tap(find.text('Birinci'));
    await tester.pumpAndSettle();
    expect((await _read(app, Collections.notifications, 'n1'))!['read'], isTrue);
    expect((await _read(app, Collections.notifications, 'n2'))!['read'], isFalse);

    await tester.tap(find.text('Tümünü okundu yap'));
    await tester.pumpAndSettle();
    expect((await _read(app, Collections.notifications, 'n2'))!['read'], isTrue);
    expect((await _read(app, Collections.notifications, 'n3'))!['read'], isFalse);
  });

  testWidgets('bildirim onayla silinir', (tester) async {
    final app = await pumpApp(tester);
    await _notify(app, 'n1');
    await app.go('/notifications');
    await tester.tap(find.byTooltip('Sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-dialog-ok')));
    await tester.pumpAndSettle();
    expect(await _read(app, Collections.notifications, 'n1'), isNull);
    expect(find.text('Henüz bildirimin yok.'), findsOneWidget);
  });

  testWidgets('profil adi ve seviye kaydedilir; yalniz izinli alanlar degisir', (tester) async {
    final app = await pumpApp(tester, location: '/profile');
    await tester.enterText(find.byKey(const Key('profile-name')), 'Yeni Ad');
    await tester.tap(find.byKey(const Key('profile-level')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('B1').last);
    await tester.pumpAndSettle();
    final before = (await _read(app, Collections.users, app.user!.uid))!;
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    final after = (await _read(app, Collections.users, app.user!.uid))!;
    expect(after['displayName'], 'Yeni Ad');
    expect(after['level'], 'B1');
    final changed = after.keys.where((k) => after[k] != before[k]).toSet();
    expect(ruleUpdateKeys(Collections.users).first.toSet().containsAll(changed), isTrue, reason: '$changed');
  });

  testWidgets('veli kodu: 6 hane, kurallardaki alanlar; baglanti kaldirilabilir', (tester) async {
    final app = await pumpApp(tester);
    await app.db.collection(Collections.observerLinks).doc('o_${app.user!.uid}').set(
        {'observerId': 'o', 'studentId': app.user!.uid, 'studentName': 'A', 'code': 'AAAAAA'});
    await app.go('/profile');
    await tester.ensureVisible(find.text('Veli kodu oluştur'));
    await tester.tap(find.text('Veli kodu oluştur'));
    await tester.pumpAndSettle();
    final code = (await app.db.collection(Collections.inviteCodes).get()).docs.single;
    expect(code.id.length, 6);
    expect(code.id.split('').every(ObserverLinkRepository.alphabet.contains), isTrue);
    expect(code.data()['type'], 'observer');
    expect(code.data()['targetId'], app.user!.uid);
    expect(code.data().keys.toSet(), ruleCreateKeys(Collections.inviteCodes).toSet());
    expect(find.text(code.id), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Bağlantıyı kaldır'));
    await tester.tap(find.byTooltip('Bağlantıyı kaldır'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-dialog-ok')));
    await tester.pumpAndSettle();
    expect((await app.db.collection(Collections.observerLinks).get()).docs, isEmpty);
  });

  testWidgets('veli profilinde veli kodu bolumu yok', (tester) async {
    await pumpApp(tester, role: AppRole.observer, location: '/profile');
    expect(find.text('Veli kodu'), findsNothing);
    expect(find.byKey(const Key('profile-level')), findsNothing);
  });

  testWidgets('ayarlar: sinir disi hedef reddedilir, gecerli deger kaydedilir', (tester) async {
    final app = await pumpApp(tester);
    await app.db.collection(Collections.userSettings).doc(app.user!.uid).set(
        {'dailyGoal': 30, 'theme': 'light', 'reminderHour': 9});
    await app.go('/settings');
    expect(find.text('30'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('settings-goal')), '999');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect((await _read(app, Collections.userSettings, app.user!.uid))!['dailyGoal'], 30);

    await tester.enterText(find.byKey(const Key('settings-goal')), '50');
    await tester.tap(find.text('Koyu'));
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(await _read(app, Collections.userSettings, app.user!.uid),
        {'dailyGoal': 50, 'theme': 'dark', 'reminderHour': 9});
  });
}
