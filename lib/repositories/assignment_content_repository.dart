import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/assignment.dart';
import '../models/assignment_content.dart';
import '../models/class_model_utils.dart';
import '../models/episode.dart';
import '../models/word_card.dart';
import 'class_stream_utils.dart';

/// Odevin icerigini okur: bolum, bolumun kelimeleri (episode_words) ve ogrencinin bildikleri (known_words).
/// Yazma yok; bu koleksiyonlarin yazilmasi ogrenci icerik modulunde.
class AssignmentContentRepository {
  AssignmentContentRepository(this._db);

  final FirebaseFirestore _db;

  /// Ogretmenin kendi bolumleri (odev formundaki 'Bölüm' secenegi). Paketten uretilenler haric:
  /// onlar paket olarak secilir.
  Future<List<Episode>> teacherEpisodes(String ownerId) async {
    final q = await _db.collection(Collections.episodes).where(Episode.fOwnerId, isEqualTo: ownerId).get();
    return [
      for (final d in q.docs)
        if (Episode.fromMap(d.id, d.data()) case final e when !e.isPack) e,
    ]..sort((a, b) => compareNames(a.title, b.title));
  }

  Future<Episode?> episode(String id) async {
    if (id.isEmpty) return null;
    final snap = await _db.collection(Collections.episodes).doc(id).get();
    final data = snap.data();
    return data == null ? null : Episode.fromMap(id, data);
  }

  Stream<List<String>> watchEpisodeLemmas(String episodeId) => _db
      .collection(Collections.episodeWords)
      .where(EpisodeWord.fEpisodeId, isEqualTo: episodeId)
      .snapshots()
      .map(
        (q) => [for (final d in q.docs) (d.data()[EpisodeWord.fLemma] as String?) ?? '']
          ..removeWhere((l) => l.isEmpty)
          ..sort(),
      );

  /// Ogrencinin bildigi kelimeler (kural: yalnizca kendisi, bagli veli ve admin okur).
  Stream<Set<String>> watchKnownLemmas(String uid) => _db
      .collection(Collections.knownWords)
      .where(KnownWord.fUserId, isEqualTo: uid)
      .snapshots()
      .map((q) => {for (final d in q.docs) (d.data()[KnownWord.fLemma] as String?) ?? ''});

  /// Odev detayi: kelimeler + hangileri biliniyor. Bilinen listesi canli: ogrenci kelime sayfasinda
  /// 'biliyorum' deyip dondugunde sayi kendiliginden guncellenir.
  Stream<AssignmentWords> watchAssignmentWords(Assignment assignment, String uid) async* {
    final ep = await episode(assignment.episodeId);
    yield* combineLatest2(
      watchEpisodeLemmas(assignment.episodeId),
      watchKnownLemmas(uid),
      (List<String> lemmas, Set<String> known) =>
          AssignmentWords(episodeTitle: ep?.title ?? '', lemmas: lemmas, known: known),
    );
  }
}
