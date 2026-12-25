import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/srs/scheduler.dart' as srs;
import 'package:vocabtv_flutter/models/episode.dart';
import 'package:vocabtv_flutter/models/episode_draft.dart';
import 'package:vocabtv_flutter/models/show.dart';
import 'package:vocabtv_flutter/models/study_stats.dart';
import 'package:vocabtv_flutter/models/word_card.dart';

import '../helpers/rules_source.dart';
import 'content_helpers.dart';

Set<String> _rule(String c) => ruleCreateKeys(c).toSet();

void main() {
  group('alanlar kurallarla BIREBIR (firestore.rules dogruluk kaynagi)', () {
    test('shows', () {
      expect({
        ...Show.createMap(title: 'a', kind: 'series', ownerId: 'u').keys,
        Show.fCreatedAt,
      }, _rule(Collections.shows));
    });

    test('episodes: metin alani yok, sezon/bolum dahil butun alanlar listede', () {
      const e = Episode(
        id: 'e',
        showId: 's',
        ownerId: 'u',
        title: 't',
        season: 1,
        number: 2,
        sentenceCount: 1,
        tokenCount: 1,
        uniqueLemmas: 1,
        levelCounts: {'A1': 1},
      );
      final keys = {...e.toCreateMap().keys, Episode.fCreatedAt};
      expect(keys, _rule(Collections.episodes));
      expect(keys.intersection({'text', 'sentences'}), isEmpty);
      expect(ruleUpdateKeys(Collections.episodes).first.toSet(), {Episode.fTitle, Episode.fSeason, Episode.fNumber});
    });

    test('episode_words, known_words, episode_progress', () {
      expect(
        const EpisodeWord(episodeId: 'e', lemma: 'l', count: 1, level: 'A1').toMap().keys.toSet(),
        _rule(Collections.episodeWords),
      );
      expect({...KnownWord.createMap('u', 'l').keys, KnownWord.fCreatedAt}, _rule(Collections.knownWords));
      const p = EpisodeProgress(userId: 'u', episodeId: 'e', knownCount: 0, totalCount: 1, done: false);
      expect({...p.toMap().keys, EpisodeProgress.fLastOpenedAt}, _rule(Collections.episodeProgress));
    });

    test('saved_words: tam kart listede; scheduler alanlari (reviews, last_reviewed) yazilmaz', () {
      final card = SavedWord.fresh(userId: 'u', lemma: 'l', episodeId: 'e');
      expect({...card.toCreateMap().keys, SavedWord.fStartedOn, SavedWord.fCreatedAt, SavedWord.fUpdatedAt},
          _rule(Collections.savedWords));
      final answered = card.withCard(srs.answer(card.toCard(), srs.good, DateTime(2026, 12, 25, 10)), day: '2026-12-25');
      expect(answered.startedOn, '2026-12-25');
      expect(_rule(Collections.savedWords).containsAll(answered.scheduleMap().keys), isTrue);
      expect(answered.state, 'review');
      expect(answered.due, '2026-12-26');
    });

    test('review_logs ve daily_stats', () {
      const log = ReviewLog(userId: 'u', lemma: 'l', rating: 3, intervalDays: 1);
      expect({...log.toCreateMap().keys, ReviewLog.fReviewedAt}, _rule(Collections.reviewLogs));
      expect(DailyStat.incrementMap('u', '2026-12-25').keys.toSet(), _rule(Collections.dailyStats));
      expect(DailyStat.docId('u', '2026-12-25'), 'u_2026-12-25');
    });
  });

  group('EpisodeDraft (ornek/deniz_feneri.srt)', () {
    final draft = EpisodeDraft.analyze(sampleSrt(), testLexicon);

    test('sayilar ve seviye dagilimi; A0 ve isimler yazilmaz', () {
      expect(draft.sentenceCount, greaterThan(5));
      expect(draft.tokenCount, greaterThan(draft.uniqueLemmas));
      expect(draft.words.map((w) => w.lemma), isNot(contains('mara')));
      expect(draft.words.map((w) => w.lemma), isNot(contains('the')));
      expect(draft.words.every((w) => storedLevels.contains(w.level)), isTrue);
      expect(draft.levelCounts.values.fold<int>(0, (a, b) => a + b), draft.uniqueLemmas);
      expect(draft.levelCounts.keys.toSet(), storedLevels.toSet());
      expect(draft.words.map((w) => w.lemma), contains('lighthouse'));
    });

    test('bos metin bos ozet', () {
      expect(EpisodeDraft.analyze('', testLexicon).isEmpty, isTrue);
    });
  });

  test('Episode.difficulty: seviyeli kelimelerin %90ini kapsayan seviye', () {
    Episode ep(Map<String, int> c) => Episode(
      id: 'e',
      showId: 's',
      ownerId: 'u',
      title: 't',
      sentenceCount: 0,
      tokenCount: 0,
      uniqueLemmas: 0,
      levelCounts: c,
    );
    expect(ep({'A1': 9, 'B2': 1, 'UNKNOWN': 50}).difficulty, 'A1');
    expect(ep({'A1': 8, 'A2': 1, 'B1': 1}).difficulty, 'A2');
    expect(ep({'A1': 7, 'A2': 1, 'B1': 2}).difficulty, 'B1');
    expect(ep({'UNKNOWN': 3}).difficulty, isNull);
  });

  test('SavedWord.status ve DailyStat.accuracy (asagi yuvarlama)', () {
    expect(SavedWord.fresh(userId: 'u', lemma: 'l').status, CardStatus.fresh);
    expect(const SavedWord(userId: 'u', lemma: 'l', state: 'review', intervalDays: 30).status, CardStatus.mature);
    expect(const SavedWord(userId: 'u', lemma: 'l', state: 'relearning').status, CardStatus.learning);
    expect(const DailyStat(userId: 'u', date: 'd', reviews: 3, correct: 2).accuracy, 66);
    expect(const DailyStat(userId: 'u', date: 'd').accuracy, isNull);
  });
}
