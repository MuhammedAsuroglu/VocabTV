import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/models/observer_progress.dart';
import 'package:vocabtv_flutter/router/routes_observer.dart';

import 'helpers/pump_app.dart';
import 'helpers/rules_source.dart';

Future<TestApp> _app(WidgetTester tester, {Size size = kPhoneSize}) =>
    pumpApp(tester, role: AppRole.observer, size: size);

Future<void> _invite(TestApp app, String code, {String type = 'observer'}) => app.db
    .collection(Collections.inviteCodes)
    .doc(code)
    .set({'type': type, 'targetId': 's1', 'ownerId': 's1', 'label': 'Ayşe Kaya'});

Future<void> _link(TestApp app) => app.db.collection(Collections.observerLinks).doc('${app.user!.uid}_s1').set(
    {'observerId': app.user!.uid, 'studentId': 's1', 'studentName': 'Ayşe Kaya', 'code': 'VEL234'});

Future<void> _enterCode(WidgetTester tester, String code) async {
  await tester.enterText(find.byKey(const Key('observer-code')), code);
  await tester.tap(find.text('Bağlan'));
  await tester.pumpAndSettle();
}

void main() {
  for (final size in [kPhoneSize, kTabletSize]) {
    testWidgets('veli ana sayfa bos ve dolu (${size.width})', (tester) async {
      final app = await _app(tester, size: size);
      expect(find.textContaining('Henüz bağlı öğrencin yok'), findsOneWidget);
      await _link(app);
      await tester.pumpAndSettle();
      expect(find.text('Ayşe Kaya'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('kodla baglanma: kurallarin bekledigi belge', (tester) async {
    final app = await _app(tester);
    await _invite(app, 'VEL234');
    await tester.tap(find.text('Öğrenci bağla'));
    await tester.pumpAndSettle();
    await _enterCode(tester, 'vel234');
    await tester.tap(find.byKey(const Key('confirm-dialog-ok')));
    await tester.pumpAndSettle();
    final doc = (await app.db.collection(Collections.observerLinks).doc('${app.user!.uid}_s1').get()).data()!;
    expect(doc.keys.toSet(), ruleCreateKeys(Collections.observerLinks).toSet());
    expect(doc['code'], 'VEL234');
    expect(doc['studentName'], 'Ayşe Kaya');
    expect(find.text('Ayşe Kaya'), findsOneWidget);
  });

  testWidgets('yanlis, sinif turu ya da zaten bagli kod reddedilir', (tester) async {
    final app = await _app(tester);
    await _invite(app, 'ABC234', type: 'class');
    await app.push(ObserverPaths.link);
    await _enterCode(tester, 'ABC234');
    expect(find.textContaining('bulunamadı'), findsOneWidget);
    await _enterCode(tester, 'ZZZ999');
    expect(find.textContaining('bulunamadı'), findsOneWidget);
    expect((await app.db.collection(Collections.observerLinks).get()).docs, isEmpty);

    await _invite(app, 'VEL234');
    await _link(app);
    await _enterCode(tester, 'VEL234');
    expect(find.text('Ayşe Kaya zaten bağlı.'), findsOneWidget);
  });

  testWidgets('ogrenci ilerlemesi: sayilar gorunur, yazma dugmesi yok', (tester) async {
    final app = await _app(tester);
    await _link(app);
    final today = ObserverDay.dateKey(DateTime.now());
    await app.db.collection(Collections.dailyStats).doc('s1_$today').set(
        {'userId': 's1', 'date': today, 'reviews': 12, 'correct': 9, 'newWords': 3});
    for (var i = 0; i < 3; i++) {
      await app.db.collection(Collections.knownWords).doc('s1_w$i').set({'userId': 's1', 'lemma': 'w$i'});
    }
    await app.db.collection(Collections.savedWords).doc('s1_a').set({'userId': 's1', 'lemma': 'a'});
    await app.db.collection(Collections.savedWords).doc('x_a').set({'userId': 'x', 'lemma': 'a'});
    await app.push(ObserverPaths.student('s1'));

    expect(find.text('3'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('12 tekrar · 9 doğru · 3 yeni kelime'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(TextField), findsNothing);
    // Tek dugme AppBar'daki geri tusu.
    expect(find.byType(IconButton), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ogrenci ilerlemesi bos; baglanti yoksa veri gosterilmez', (tester) async {
    final app = await _app(tester, size: kTabletSize);
    await app.push(ObserverPaths.student('s1'));
    expect(find.text('Bu öğrenciye bağlı değilsin.'), findsOneWidget);
    app.router.pop();
    await tester.pumpAndSettle();
    await _link(app);
    await app.push(ObserverPaths.student('s1'));
    expect(find.text('Henüz çalışma kaydı yok.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
