import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/text/lexicon.dart';
import 'package:vocabtv_flutter/core/text/meanings.dart';
import 'package:vocabtv_flutter/models/episode.dart';
import 'package:vocabtv_flutter/models/show.dart';
import 'package:vocabtv_flutter/models/word_card.dart';
import 'package:vocabtv_flutter/repositories/meaning_repository.dart';

// Icerik / tekrar testlerinin ortak verisi. Telifli metin YOK: ornek/deniz_feneri.srt projenin kendi yazdigi kisa sahne.

Lexicon? _lex;
Meanings? _meanings;

/// Paketteki sozluk ve anlamlari dosyadan bir kez okuyup uygulamaya verir (rootBundle beklenmez).
void useWordData() {
  _lex ??= Lexicon.fromJsonString(File('assets/data/lexicon.json').readAsStringSync());
  _meanings ??= Meanings.fromJsonString(File('assets/data/meanings_tr.json').readAsStringSync());
  WordData.debugSet(lexicon: _lex, meanings: _meanings);
}

Lexicon get testLexicon => _lex ??= Lexicon.fromJsonString(File('assets/data/lexicon.json').readAsStringSync());

String sampleSrt() => File('ornek/deniz_feneri.srt').readAsStringSync();

const kUid = 'student-1'; // pump_app testUser(AppRole.student).uid

Future<void> addShow(FakeFirebaseFirestore db, String id, {String title = 'Deniz Feneri', String owner = kUid}) =>
    db.collection(Collections.shows).doc(id).set({...Show.createMap(title: title, kind: 'series', ownerId: owner)});

Future<void> addEpisode(
  FakeFirebaseFirestore db,
  String id, {
  String showId = 'show1',
  String title = 'Fırtına gecesi',
  String owner = kUid,
  Map<String, int> levels = const {'A1': 8, 'A2': 1, 'B1': 1},
  List<(String, int, String)> words = const [],
}) async {
  final e = Episode(
    id: id,
    showId: showId,
    ownerId: owner,
    title: title,
    season: 1,
    number: 2,
    sentenceCount: 12,
    tokenCount: 80,
    uniqueLemmas: words.isEmpty ? levels.values.fold(0, (a, b) => a + b) : words.length,
    levelCounts: levels,
  );
  await db.collection(Collections.episodes).doc(id).set(e.toCreateMap());
  for (final (lemma, count, level) in words) {
    await db
        .collection(Collections.episodeWords)
        .doc(EpisodeWord.docId(id, lemma))
        .set(EpisodeWord(episodeId: id, lemma: lemma, count: count, level: level).toMap());
  }
}

/// Vakti gelmis tekrar karti (due gecmiste).
Future<void> addDueCard(FakeFirebaseFirestore db, String lemma, {String translation = 'fener', String uid = kUid}) =>
    db.collection(Collections.savedWords).doc(SavedWord.docId(uid, lemma)).set({
      ...SavedWord(
        userId: uid,
        lemma: lemma,
        translation: translation,
        state: 'review',
        due: '2020-01-01',
        intervalDays: 3,
        reps: 2,
      ).toCreateMap(),
    });

Future<void> addKnown(FakeFirebaseFirestore db, String lemma, {String uid = kUid}) =>
    db.collection(Collections.knownWords).doc(KnownWord.docId(uid, lemma)).set(KnownWord.createMap(uid, lemma));
