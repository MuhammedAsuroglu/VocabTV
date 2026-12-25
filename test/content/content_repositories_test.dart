import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/srs/scheduler.dart' as srs;
import 'package:vocabtv_flutter/models/episode.dart';
import 'package:vocabtv_flutter/models/episode_draft.dart';
import 'package:vocabtv_flutter/models/study_stats.dart';
import 'package:vocabtv_flutter/models/word_card.dart';
import 'package:vocabtv_flutter/providers/review_session.dart';
import 'package:vocabtv_flutter/repositories/library_repository.dart';
import 'package:vocabtv_flutter/repositories/meaning_repository.dart';
import 'package:vocabtv_flutter/repositories/stats_repository.dart';
import 'package:vocabtv_flutter/repositories/word_repository.dart';

import 'content_helpers.dart';

void main() {
  late FakeFirebaseFirestore db;
  final now = DateTime(2026, 12, 25, 10);
  final today = srs.studyDayIso(now);

  setUpAll(useWordData);
  setUp(() => db = FakeFirebaseFirestore());

  Future<Map<String, dynamic>?> doc(String c, String id) async => (await db.collection(c).doc(id).get()).data();

  group('LibraryRepository', () {
    test('saveEpisode: bolum + kelimeler bilesik kimlikle; metin yazilmaz', () async {
      final repo = LibraryRepository(db);
      final showId = await repo.createShow(uid: kUid, title: ' Deniz Feneri ', kind: 'series');
      final draft = EpisodeDraft.analyze(sampleSrt(), testLexicon);
      final id = await repo.saveEpisode(uid: kUid, showId: showId, title: 'Fırtına', season: 1, draft: draft);

      final e = (await doc(Collections.episodes, id))!;
      expect(e[Episode.fOwnerId], kUid);
      expect(e[Episode.fUniqueLemmas], draft.uniqueLemmas);
      expect(e[Episode.fSeason], 1);
      expect(e.containsKey(Episode.fNumber), isFalse);
      expect(e.keys.toSet().intersection({'text', 'sentences', 'example_sentence'}), isEmpty);
      final words = await db.collection(Collections.episodeWords).where(EpisodeWord.fEpisodeId, isEqualTo: id).get();
      expect(words.docs.length, draft.uniqueLemmas);
      for (final d in words.docs) {
        expect(d.id, EpisodeWord.docId(id, d.data()[EpisodeWord.fLemma] as String));
        expect(d.data().keys.toSet(), {'episodeId', 'lemma', 'count', 'level'});
      }
      expect((await doc(Collections.shows, showId))!['title'], 'Deniz Feneri');
    });

    test('500 yazma sinirini asan bolum parcalara bolunur, silme de hepsini siler', () async {
      final repo = LibraryRepository(db);
      final draft = EpisodeDraft(
        sentenceCount: 1,
        tokenCount: 1200,
        words: [for (var i = 0; i < 1200; i++) DraftWord('w$i', 1, 'UNKNOWN')],
      );
      final id = await repo.saveEpisode(uid: kUid, showId: 's', title: 'Uzun', draft: draft);
      final col = db.collection(Collections.episodeWords).where(EpisodeWord.fEpisodeId, isEqualTo: id);
      expect((await col.get()).docs.length, 1200);

      await repo.deleteEpisode(id);
      expect((await col.get()).docs, isEmpty);
      expect(await doc(Collections.episodes, id), isNull);
    });

    test('watchLibrary: dizi ve ilerleme eslesir; baskasinin bolumu gelmez', () async {
      await addShow(db, 'show1');
      await addEpisode(db, 'e1');
      await addEpisode(db, 'e2', owner: 'baska', title: 'Baskasinin');
      await LibraryRepository(
        db,
      ).saveProgress(const EpisodeProgress(userId: kUid, episodeId: 'e1', knownCount: 4, totalCount: 10, done: false));
      final list = await LibraryRepository(db).watchLibrary(kUid).first;
      expect(list.length, 1);
      expect(list.first.show!.title, 'Deniz Feneri');
      expect(list.first.unknownCount, 6);
      final noProgress = await LibraryRepository(db).watchLibrary(kUid, withProgress: false).first;
      expect(noProgress.first.unknownCount, 10);
    });

    test('episodesWithWord yalnizca kullanicinin bolumleri', () async {
      await addEpisode(db, 'e1', words: [('storm', 3, 'B1')]);
      await addEpisode(db, 'e2', owner: 'baska', words: [('storm', 9, 'B1')]);
      final r = await LibraryRepository(db).episodesWithWord(kUid, 'storm');
      expect(r.map((x) => (x.$1.id, x.$2)), [('e1', 3)]);
    });
  });

  group('WordRepository', () {
    test('markKnown iki kez cagrilinca ikinci yazma yapilmaz (kural guncellemeyi reddeder)', () async {
      final repo = WordRepository(db);
      await repo.markKnown(kUid, 'storm');
      await repo.markKnown(kUid, 'storm');
      expect((await doc(Collections.knownWords, '${kUid}_storm'))!.keys.toSet(), {'userId', 'lemma', 'createdAt'});
    });

    test('saveWord: yeni kart + gunun yeni kelime sayaci; bilinen kelime bilinenlerden cikar', () async {
      final repo = WordRepository(db);
      await addKnown(db, 'storm');
      final plan = await repo.saveWord(kUid, 'storm', translation: 'fırtına', episodeId: 'e1', now: now);
      expect(plan.unknow, isTrue);
      expect(await doc(Collections.knownWords, '${kUid}_storm'), isNull);
      final card = (await doc(Collections.savedWords, '${kUid}_storm'))!;
      expect(card['state'], 'new');
      expect(card['translation'], 'fırtına');
      expect(card['episodeId'], 'e1');
      final stat = (await doc(Collections.dailyStats, '${kUid}_$today'))!;
      expect([stat['reviews'], stat['correct'], stat['newWords'], stat['date']], [0, 0, 1, today]);

      // var olan kart yeniden kaydedilince degismez, sayac artmaz
      await repo.saveWord(kUid, 'storm', now: now);
      expect((await doc(Collections.dailyStats, '${kUid}_$today'))!['newWords'], 1);
      expect((await doc(Collections.savedWords, '${kUid}_storm'))!['translation'], 'fırtına');
    });

    test('answer: saved_words + review_logs + daily_stats birlikte', () async {
      await addDueCard(db, 'lighthouse');
      final repo = WordRepository(db);
      final word = (await repo.loadSaved(kUid)).single;

      final next = await repo.answer(word, srs.good, now: now);
      final card = (await doc(Collections.savedWords, '${kUid}_lighthouse'))!;
      expect(card['state'], 'review');
      expect(card['due'], next.due);
      expect(card['reps'], 3);
      expect(card['intervalDays'], next.intervalDays);
      expect(card.containsKey('reviews'), isFalse);
      expect(card.containsKey('last_reviewed'), isFalse);
      expect(card.containsKey('updatedAt'), isTrue);

      final logs = await db.collection(Collections.reviewLogs).get();
      expect(logs.docs.single.data()..remove(ReviewLog.fReviewedAt), {
        'userId': kUid,
        'lemma': 'lighthouse',
        'rating': 3,
        'intervalDays': next.intervalDays,
      });

      await repo.answer(next, srs.again, now: now);
      final stat = DailyStat.fromMap((await doc(Collections.dailyStats, '${kUid}_$today'))!);
      expect([stat.reviews, stat.correct, stat.newWords], [2, 1, 0]);
      expect((await db.collection(Collections.reviewLogs).get()).docs.length, 2);
      expect((await doc(Collections.savedWords, '${kUid}_lighthouse'))!['state'], 'relearning');
    });
  });

  group('StatsRepository', () {
    test('watchRange bos gunleri sifirla doldurur, eskiden yeniye', () async {
      await db.collection(Collections.dailyStats).doc('${kUid}_$today').set({
        'userId': kUid,
        'date': today,
        'reviews': 5,
        'correct': 4,
        'newWords': 1,
      });
      final days = await StatsRepository(db).watchRange(kUid, 7, now: now).first;
      expect(days.length, 7);
      expect(days.last.date, today);
      expect(days.last.reviews, 5);
      expect(days.first.reviews, 0);
      expect(days.first.date, '2026-12-19');
    });
  });

  group('MeaningRepository', () {
    test('once translations tablosu, yoksa paketteki anlam', () async {
      final repo = MeaningRepository(db);
      final packaged = await repo.translationOf('lighthouse');
      expect(packaged, isNotEmpty);
      await db.collection(Collections.translations).doc('lighthouse_tr').set({'text': 'deniz feneri'});
      expect(await repo.translationOf('lighthouse'), 'deniz feneri');
      expect(await repo.levelOf('zzzzqq'), 'UNKNOWN');
    });
  });

  group('ReviewSession', () {
    test('sira: bilinen kelime askida, gelecekteki kart yok; Tekrar denen kart oturum sonuna doner', () async {
      final repo = WordRepository(db);
      await addDueCard(db, 'alpha');
      await addDueCard(db, 'beta');
      await addKnown(db, 'beta');
      await db
          .collection(Collections.savedWords)
          .doc('${kUid}_gamma')
          .set(
            const SavedWord(
              userId: kUid,
              lemma: 'gamma',
              state: 'review',
              due: '2099-01-01',
              intervalDays: 30,
            ).toCreateMap(),
          );
      await repo.saveWord(kUid, 'delta', now: now);

      final s = ReviewSession(repo, clock: () => now);
      s.start(await repo.loadSaved(kUid), await repo.loadKnownLemmas(kUid));
      expect(s.remaining, 2);
      expect(s.current!.lemma, 'alpha'); // tekrar karti yeni karttan once
      expect(s.previews.keys, srs.ratings);

      s.flip();
      await s.answer(srs.again); // alpha: yeniden ogrenme, 10 dk sonra -> oturum sonuna
      expect(s.current!.lemma, 'delta');
      expect(s.remaining, 2);
      await s.answer(srs.good);
      expect(s.current!.lemma, 'alpha');
      await s.answer(srs.good);
      expect(s.done, isTrue);
      expect([s.reviewed, s.correct], [3, 2]);
    });

    test('gunluk yeni kart siniri: bugun baslanan kartlar dusulur, ertesi gun yenilenir', () {
      final started = [
        for (var i = 0; i < 15; i++)
          SavedWord(userId: kUid, lemma: 's$i', state: 'review', due: '2027-03-01', startedOn: srs.studyDayIso(now)),
      ];
      final fresh = [for (var i = 0; i < 30; i++) SavedWord(userId: kUid, lemma: 'n$i')];
      expect(ReviewSession.dueCards([...started, ...fresh], {}, now).length, 5);
      final tomorrow = now.add(const Duration(days: 1));
      expect(ReviewSession.dueCards(fresh, {}, tomorrow).length, 20);
    });

    test('dueCards yeni kart sinirini uygular', () {
      final cards = [for (var i = 0; i < 30; i++) SavedWord.fresh(userId: kUid, lemma: 'w$i')];
      expect(ReviewSession.dueCards(cards, {}, now).length, 20);
      expect(ReviewSession.dueCards(cards, {'w0'}, now, newLimit: 5).map((w) => w.lemma), isNot(contains('w0')));
    });
  });
}
