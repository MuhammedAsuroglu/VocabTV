import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/models/app_user.dart';
import 'package:vocabtv_flutter/models/observer_link.dart';
import 'package:vocabtv_flutter/repositories/meaning_repository.dart';
import 'package:vocabtv_flutter/repositories/observer_link_repository.dart';
import 'package:vocabtv_flutter/router/paths.dart';
import 'package:vocabtv_flutter/router/routes_student.dart';

import 'content/content_helpers.dart';
import 'helpers/pump_app.dart';

// Bagimsiz incelemede (2026-12-25) bulunan hatalarin geri gelmemesi icin testler.
AppUser _with(AppUser u, {AppRole? role, bool active = true}) =>
    AppUser(uid: u.uid, email: u.email, displayName: u.displayName, role: role ?? u.role, active: active);

void main() {
  setUpAll(useWordData);

  testWidgets('Tekrar sekmesi: baska sekmede kaydedilen kelime donunce gorunur', (tester) async {
    final app = await pumpApp(tester, location: StudentPaths.review);
    expect(find.textContaining('Bugün tekrar yok'), findsOneWidget);
    await app.go(StudentPaths.words);
    await addDueCard(app.db, 'lighthouse');
    await app.go(StudentPaths.review);
    expect(find.text('Kalan 1 kart'), findsOneWidget);
  });

  testWidgets('oturum acikken pasif yapilan kullanici giris ekranina doner ve nedenini gorur', (tester) async {
    final app = await pumpApp(tester);
    app.auth.changeProfile(_with(app.user!, active: false));
    await tester.pumpAndSettle();
    expect(find.textContaining('pasif durumda'), findsOneWidget);
    expect(find.text('Kütüphane'), findsNothing);
  });

  testWidgets('oturum acikken rolu degisen kullanici yeni rolunun sayfasina gecer', (tester) async {
    final app = await pumpApp(tester);
    app.auth.changeProfile(_with(app.user!, role: AppRole.teacher));
    await tester.pumpAndSettle();
    expect(find.text('VocabTV · ${AppRole.teacher.label}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ogretmen: kelime sayfasi acilir, kisisel dugme yok; odevde kullanilan bolum silinmez', (tester) async {
    final db = FakeFirebaseFirestore();
    await addShow(db, 'show1', owner: 'teacher-1');
    await addEpisode(db, 'e1', owner: 'teacher-1', words: [('storm', 2, 'B1')]);
    await db.collection(Collections.translations).doc('storm_tr').set({'lemma': 'storm', 'lang': 'tr', 'text': 'bora'});
    await db.collection(Collections.assignments).doc('a1').set({'teacherId': 'teacher-1', 'episodeId': 'e1'});
    final app = await pumpApp(tester, role: AppRole.teacher, db: db);
    await app.push(Routes.episode('e1'));
    expect(find.textContaining('bora'), findsOneWidget, reason: 'ceviri duzeltmesi listede de gorunmeli');
    await tester.tap(find.byTooltip('Bölümü sil'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 ödevde kullanılıyor'), findsOneWidget);
    expect((await db.collection(Collections.episodes).doc('e1').get()).exists, isTrue);
    await tester.tap(find.text('storm'));
    await tester.pumpAndSettle();
    expect(find.text('Türkçe'), findsOneWidget);
    expect(find.text('Biliyorum'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test("admin'in ekledigi seviye bolum analizinde ve kelime detayinda gecerli", () async {
    final db = FakeFirebaseFirestore();
    final repo = MeaningRepository(db);
    expect(await repo.levelOf('zorbulator'), 'UNKNOWN');
    await db.collection(Collections.lexicon).doc('zorbulator').set({'lemma': 'zorbulator', 'level': 'C1'});
    expect(await repo.levelOf('zorbulator'), 'C1');
    expect((await repo.lexicon()).levelOf('zorbulator'), 'C1');
    expect((await repo.lexicon()).levelOf('storm'), testLexicon.levelOf('storm'));
  });

  test('veli baglantisi kaldirilinca kullanilan kod da silinir, digeri kalir', () async {
    final db = FakeFirebaseFirestore();
    final repo = ObserverLinkRepository(db);
    final used = await repo.createInvite(studentId: 's1', studentName: 'Ali');
    final other = await repo.createInvite(studentId: 's1', studentName: 'Ali');
    await repo.link(observerId: 'o1', invite: (await repo.findInvite(used))!);
    await repo.unlink((await repo.watchForStudent('s1').first).single);
    expect(await repo.findInvite(used), isNull);
    expect(await repo.findInvite(other), isA<ObserverInvite>());
    expect(await repo.watchForObserver('o1').first, isEmpty);
  });

  testWidgets('Ayarlar -> Hakkinda: kaynak atiflari (lisans sarti) gorunur', (tester) async {
    final app = await pumpApp(tester);
    await app.push(Routes.settings);
    await tester.ensureVisible(find.text('Hakkında ve kaynaklar'));
    await tester.tap(find.text('Hakkında ve kaynaklar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('CEFR-J Wordlist'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
