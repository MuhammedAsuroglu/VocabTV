import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/class_model_utils.dart';
import '../models/episode.dart';
import '../models/show.dart';
import '../models/word_pack.dart';

/// `word_packs` ve paketin odeve baglanmasi.
///
/// NEDEN BOLUME DONUSTURULUYOR: assignments kuralinda paket alani yok; odev icerigi episodeId ile verilir ve
/// kural ogretmenin KENDI bolumunu ister. Bu yuzden paket, ogretmenin
/// 'Kelime paketleri' kaydi altinda bir bolume (episodes + episode_words, METIN YOK) donusturulur; odev bu
/// bolumu gosterir. Bolum kimligi pakete ve ogretmene bagli: ayni paket ikinci kez verilince yeniden yazilmaz.
class WordPackRepository {
  WordPackRepository(this._db);

  final FirebaseFirestore _db;

  static const _batchLimit = 450;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(Collections.wordPacks);

  /// Butun paketler (ogretmen ve ogrenci okuyabilir), basliga gore.
  Future<List<WordPack>> list() async {
    final q = await _col.get();
    return [for (final d in q.docs) WordPack.fromMap(d.id, d.data())]..sort((a, b) => compareNames(a.title, b.title));
  }

  Future<WordPack?> get(String id) async {
    final snap = await _col.doc(id).get();
    final data = snap.data();
    return data == null ? null : WordPack.fromMap(id, data);
  }

  Future<WordPack> create({
    required String title,
    required String level,
    required String ownerId,
    required List<String> lemmas,
  }) async {
    if (lemmas.isEmpty) throw ArgumentError('Pakette en az bir kelime olmali');
    final data = WordPack.createMap(title: title, level: level, ownerId: ownerId, lemmas: lemmas);
    final ref = await _col.add({...data, WordPack.fCreatedAt: FieldValue.serverTimestamp()});
    return WordPack.fromMap(ref.id, data);
  }

  /// Paketin ogretmene ait bolumunu bulur ya da olusturur. Doner: episodeId.
  /// Sira: (1) 'Kelime paketleri' kaydi (shows) yoksa olustur - bolum kurali show'un sahibini get ile denetler;
  /// (2) bolum + ilk kelimeler ayni toplu yazmada (episode_words kurali existsAfter ile bolume bakar);
  /// (3) kalan kelimeler sonraki toplu yazmalarda (500 islem siniri).
  Future<String> ensurePackEpisode(WordPack pack, String teacherId) async {
    final episodeId = Episode.packId(pack.id, teacherId);
    final epRef = _db.collection(Collections.episodes).doc(episodeId);
    if ((await epRef.get()).exists) return episodeId;

    final showId = 'packs_$teacherId';
    final showRef = _db.collection(Collections.shows).doc(showId);
    if (!(await showRef.get()).exists) {
      await showRef.set({
        ...Show.createMap(title: 'Kelime paketleri', kind: 'text', ownerId: teacherId),
        Show.fCreatedAt: FieldValue.serverTimestamp(),
      });
    }

    final level = WordPack.levels.contains(pack.level) ? pack.level : 'UNKNOWN';
    final lemmas = pack.lemmas;
    final words = _db.collection(Collections.episodeWords);
    var batch = _db.batch();
    batch.set(epRef, {
      ...Episode(
        id: episodeId,
        showId: showId,
        ownerId: teacherId,
        title: pack.title,
        sentenceCount: 0,
        tokenCount: lemmas.length,
        uniqueLemmas: lemmas.length,
        levelCounts: {level: lemmas.length},
      ).toCreateMap(),
      Episode.fCreatedAt: FieldValue.serverTimestamp(),
    });
    var ops = 1;
    for (final lemma in lemmas) {
      if (ops >= _batchLimit) {
        await batch.commit();
        batch = _db.batch();
        ops = 0;
      }
      batch.set(
        words.doc(EpisodeWord.docId(episodeId, lemma)),
        EpisodeWord(episodeId: episodeId, lemma: lemma, count: 1, level: level).toMap(),
      );
      ops++;
    }
    await batch.commit();
    return episodeId;
  }
}
