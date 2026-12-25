import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/core/srs/scheduler.dart' as srs;
import 'package:vocabtv_flutter/router/paths.dart';
import 'package:vocabtv_flutter/router/routes_student.dart';
import 'package:vocabtv_flutter/screens/content/episode_new_screen.dart';

import '../helpers/pump_app.dart';
import 'content_helpers.dart';

// Ekran 5-12 widget testleri: her ekranda bos ve dolu durum, dar (360) ve genis (1000) ekranda tasma yok.

void main() {
  setUpAll(useWordData);

  String today() => srs.studyDayIso(DateTime.now());

  Future<FakeFirebaseFirestore> filledDb() async {
    final db = FakeFirebaseFirestore();
    await addShow(db, 'show1');
    await addEpisode(db, 'e1', words: [('lighthouse', 4, 'B1'), ('storm', 2, 'B1'), ('island', 3, 'A2')]);
    await addDueCard(db, 'lighthouse', translation: 'deniz feneri');
    await addKnown(db, 'island');
    return db;
  }

  group('Ekran 5 - ana sayfa', () {
    testWidgets('bos: tekrar yok, bolum yok', (tester) async {
      await pumpApp(tester);
      expect(find.text('Bugün tekrar edecek kart yok.'), findsOneWidget);
      expect(find.text('Henüz bölüm eklemedin.'), findsOneWidget);
      expect(find.text('0 / 20 tekrar'), findsOneWidget);
    });

    testWidgets('dolu: tekrar sayisi, gunluk hedef, son bolum (genis ekran)', (tester) async {
      final db = await filledDb();
      await db.collection(Collections.dailyStats).doc('${kUid}_${today()}').set({
        'userId': kUid,
        'date': today(),
        'reviews': 3,
        'correct': 2,
        'newWords': 1,
      });
      await pumpApp(tester, db: db, size: kTabletSize);
      expect(find.text('1 kart seni bekliyor.'), findsOneWidget);
      expect(find.text('3 / 20 tekrar'), findsOneWidget);
      expect(find.text('Fırtına gecesi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Ekran 6 - kutuphane', () {
    testWidgets('bos: ilk bolumunu ekle', (tester) async {
      await pumpApp(tester, location: StudentPaths.library);
      expect(find.textContaining('Kütüphanen boş'), findsOneWidget);
      expect(find.text('İlk bölümünü ekle'), findsOneWidget);
    });

    testWidgets('dolu: satirda dizi, bilinmeyen kelime, zorluk; arama suzer', (tester) async {
      final db = await filledDb();
      await addEpisode(db, 'e2', title: 'Sis', levels: {'C1': 5});
      await pumpApp(tester, db: db, location: StudentPaths.library);
      expect(find.text('Fırtına gecesi'), findsOneWidget);
      expect(find.text('Sis'), findsOneWidget);
      expect(find.textContaining('Deniz Feneri · S1 B2'), findsNWidgets(2));
      expect(find.textContaining('Bilinmeyen 3 kelime'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('library-search')), 'fırt');
      await tester.pumpAndSettle();
      expect(find.text('Fırtına gecesi'), findsOneWidget);
      expect(find.text('Sis'), findsNothing);

      await tester.enterText(find.byKey(const Key('library-search')), 'yokboyle');
      await tester.pumpAndSettle();
      expect(find.text('Aramana uyan kayıt yok.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Ekran 7 - bolum ekle', () {
    tearDown(() => EpisodeNewScreen.debugPicker = null);

    testWidgets('dizi yoksa yeni dizi alanlari; dosya secilmeden Hazirla kapali', (tester) async {
      final app = await pumpApp(tester);
      await app.push(Routes.episodeNew);
      expect(find.byKey(const Key('episode-show-title')), findsOneWidget);
      final prepare = tester.widget<FilledButton>(find.byKey(const Key('episode-prepare')));
      expect(prepare.onPressed, isNull);
    });

    testWidgets('dosya sec -> hazirla -> ozet -> kaydet: bolum ve kelimeler yazilir, detaya gecilir', (tester) async {
      EpisodeNewScreen.debugPicker = () async => (name: 'deniz_feneri.srt', text: sampleSrt());
      final app = await pumpApp(tester);
      await app.push(Routes.episodeNew);
      await tester.enterText(find.byKey(const Key('episode-show-title')), 'Deniz Feneri');
      await tester.enterText(find.byKey(const Key('episode-title')), 'Fırtına gecesi');
      await tester.enterText(find.byKey(const Key('episode-season')), '1');
      await tester.tap(find.byKey(const Key('episode-pick')));
      await tester.pumpAndSettle();
      expect(find.text('deniz_feneri.srt'), findsOneWidget);
      await tester.tap(find.byKey(const Key('episode-prepare')));
      await tester.pumpAndSettle();
      expect(find.text('farklı kelime'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('episode-save')));
      await tester.tap(find.byKey(const Key('episode-save')));
      await tester.pumpAndSettle();

      final episodes = await app.db.collection(Collections.episodes).get();
      expect(episodes.docs.length, 1);
      final e = episodes.docs.single;
      expect(e.data()['title'], 'Fırtına gecesi');
      expect(e.data().containsKey('text'), isFalse);
      final words = await app.db.collection(Collections.episodeWords).get();
      expect(words.docs.length, e.data()['uniqueLemmas']);
      expect((await app.db.collection(Collections.shows).get()).docs.single.data()['title'], 'Deniz Feneri');
      expect(app.router.state.uri.path, Routes.episode(e.id));
      expect(tester.takeException(), isNull);
    });
  });

  group('Ekran 8 - bolum detayi', () {
    testWidgets('olmayan bolum: bulunamadi', (tester) async {
      final app = await pumpApp(tester);
      await app.push(Routes.episode('yok'));
      expect(find.text('Bölüm bulunamadı. Silinmiş olabilir.'), findsOneWidget);
    });

    testWidgets('seviye secimi, biliyorum ve kaydet; ilerleme yazilir', (tester) async {
      final db = await filledDb();
      final app = await pumpApp(tester, db: db);
      await app.push(Routes.episode('e1'));
      expect(find.text('3 kelime'), findsOneWidget);
      expect(find.text('Bilinen 1 kelime'), findsOneWidget);
      expect(find.text('island'), findsOneWidget); // ilk dolu seviye A2 secili
      expect(find.text('storm'), findsNothing);
      await tester.tap(find.byKey(const Key('level-B1')));
      await tester.pumpAndSettle();
      expect(find.text('storm'), findsOneWidget);
      expect(find.text('lighthouse'), findsOneWidget);

      await tester.tap(find.byKey(const Key('save-storm')));
      await tester.pumpAndSettle();
      final card = (await db.collection(Collections.savedWords).doc('${kUid}_storm').get()).data()!;
      expect(card['episodeId'], 'e1');
      expect(card['translation'], isNotEmpty);
      expect(find.byKey(const Key('save-storm')), findsNothing);

      await tester.tap(find.byKey(const Key('know-lighthouse')));
      await tester.pumpAndSettle();
      expect((await db.collection(Collections.knownWords).doc('${kUid}_lighthouse').get()).exists, isTrue);
      final progress = (await db.collection(Collections.episodeProgress).doc('${kUid}_e1').get()).data()!;
      expect([progress['knownCount'], progress['totalCount']], [2, 3]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sahibi bolumu silebilir (onayli)', (tester) async {
      final db = await filledDb();
      final app = await pumpApp(tester, db: db, size: kTabletSize);
      await app.go(StudentPaths.library);
      await app.push(Routes.episode('e1'));
      await tester.tap(find.byTooltip('Bölümü sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-dialog-ok')));
      await tester.pumpAndSettle();
      expect((await db.collection(Collections.episodes).doc('e1').get()).exists, isFalse);
      expect((await db.collection(Collections.episodeWords).get()).docs, isEmpty);
      expect(app.router.state.uri.path, StudentPaths.library);
    });
  });

  group('Ekran 9 - kelime detayi', () {
    testWidgets('yeni kelime: hic bolumde gecmiyor, kaydet', (tester) async {
      final app = await pumpApp(tester);
      await app.push(Routes.word('storm'));
      expect(find.text('Bu kelime bölümlerinde geçmiyor.'), findsOneWidget);
      expect(find.textContaining('Yeni kelime'), findsOneWidget);
      await tester.tap(find.byKey(const Key('word-save')));
      await tester.pumpAndSettle();
      expect((await app.db.collection(Collections.savedWords).doc('${kUid}_storm').get()).exists, isTrue);
      expect(find.textContaining('Kartlarında'), findsOneWidget);
    });

    testWidgets('ortak ceviri tablosu once; kayitli kart ve gectigi bolum', (tester) async {
      final db = await filledDb();
      await db.collection(Collections.translations).doc('lighthouse_tr').set({'text': 'fener kulesi'});
      final app = await pumpApp(tester, db: db, size: kTabletSize);
      await app.push(Routes.word('lighthouse'));
      expect(find.text('fener kulesi'), findsOneWidget);
      expect(find.textContaining('Tekrarda'), findsOneWidget);
      expect(find.text('Fırtına gecesi'), findsOneWidget);
      await tester.tap(find.byKey(const Key('word-know')));
      await tester.pumpAndSettle();
      expect(find.textContaining('askıda'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Ekran 10 - tekrar', () {
    testWidgets('bos: bugun tekrar yok', (tester) async {
      await pumpApp(tester, location: StudentPaths.review);
      expect(find.textContaining('Bugün tekrar yok'), findsOneWidget);
    });

    testWidgets('kart cevir, Iyi: uc koleksiyon guncellenir, ozet', (tester) async {
      final db = await filledDb();
      await pumpApp(tester, db: db, location: StudentPaths.review);
      expect(find.text('Kalan 1 kart'), findsOneWidget);
      expect(find.text('lighthouse'), findsOneWidget);
      await tester.tap(find.byKey(const Key('review-flip')));
      await tester.pumpAndSettle();
      expect(find.text('deniz feneri'), findsOneWidget);
      expect(find.text('İyi'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rate-${srs.good}')));
      await tester.pumpAndSettle();

      expect(find.text('Bugünlük bitti'), findsOneWidget);
      expect(find.text('%100'), findsOneWidget);
      final card = (await db.collection(Collections.savedWords).doc('${kUid}_lighthouse').get()).data()!;
      expect(card['reps'], 3);
      expect(card['state'], 'review');
      expect((await db.collection(Collections.reviewLogs).get()).docs.single.data()['rating'], srs.good);
      final stat = (await db.collection(Collections.dailyStats).doc('${kUid}_${today()}').get()).data()!;
      expect([stat['reviews'], stat['correct']], [1, 1]);
      expect(tester.takeException(), isNull);
    });
  });

  group('Ekran 11 - kelimelerim', () {
    testWidgets('bos', (tester) async {
      await pumpApp(tester, location: StudentPaths.words);
      expect(find.textContaining('Henüz kelimen yok'), findsOneWidget);
    });

    testWidgets('kayitli + bilinen, durum suzgeci, onayli silme', (tester) async {
      final db = await filledDb();
      await pumpApp(tester, db: db, location: StudentPaths.words, size: kTabletSize);
      expect(find.text('lighthouse'), findsOneWidget);
      expect(find.text('island'), findsOneWidget);

      await tester.tap(find.byKey(const Key('status-known')));
      await tester.pumpAndSettle();
      expect(find.text('lighthouse'), findsNothing);
      expect(find.text('island'), findsOneWidget);

      await tester.tap(find.byKey(const Key('delete-island')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-dialog-ok')));
      await tester.pumpAndSettle();
      expect((await db.collection(Collections.knownWords).doc('${kUid}_island').get()).exists, isFalse);
      expect(find.text('island'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Ekran 12 - istatistiklerim', () {
    testWidgets('bos donem', (tester) async {
      final app = await pumpApp(tester);
      await app.push(StudentPaths.stats);
      expect(find.textContaining('Bu dönemde çalışma yok'), findsOneWidget);
    });

    testWidgets('dolu: toplamlar ve 30 gune gecis', (tester) async {
      final db = await filledDb();
      await db.collection(Collections.dailyStats).doc('${kUid}_${today()}').set({
        'userId': kUid,
        'date': today(),
        'reviews': 4,
        'correct': 3,
        'newWords': 2,
      });
      final app = await pumpApp(tester, db: db);
      await app.push(StudentPaths.stats);
      expect(find.text('%75'), findsOneWidget);
      expect(find.text('Bu dönemde 2 yeni kelime kaydettin.'), findsOneWidget);
      await tester.tap(find.text('Son 30 gün'));
      await tester.pumpAndSettle();
      expect(find.text('%75'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  for (final size in [kPhoneSize, kTabletSize]) {
    testWidgets('dolu veriyle butun ekranlar ${size.width.toInt()} px genislikte tasmasiz', (tester) async {
      final db = await filledDb();
      final app = await pumpApp(tester, db: db, size: size);
      for (final path in [StudentPaths.home, StudentPaths.library, StudentPaths.words, StudentPaths.review]) {
        await app.go(path);
        expect(tester.takeException(), isNull, reason: path);
      }
      await tester.tap(find.byKey(const Key('review-flip')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'tekrar butonlari');
      for (final path in [Routes.episodeNew, Routes.episode('e1'), Routes.word('lighthouse'), StudentPaths.stats]) {
        await app.push(path);
        expect(tester.takeException(), isNull, reason: path);
        app.router.pop();
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('ogretmen kutuphaneyi ilerlemesiz acabilir (rolden bagimsiz ekran)', (tester) async {
    final db = FakeFirebaseFirestore();
    await addShow(db, 'show1', owner: 'teacher-1');
    await addEpisode(db, 'e1', owner: 'teacher-1', words: [('storm', 2, 'B1')]);
    final app = await pumpApp(tester, role: AppRole.teacher, db: db);
    await app.push(Routes.episode('e1'));
    expect(find.text('storm'), findsOneWidget);
    expect(find.byTooltip('Biliyorum'), findsNothing);
    expect(find.byTooltip('Bölümü sil'), findsOneWidget);
  });
}
