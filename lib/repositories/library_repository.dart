import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/episode.dart';
import '../models/episode_draft.dart';
import '../models/show.dart';
import 'stream_utils.dart';

/// shows + episodes + episode_words + episode_progress. Desen: UserRepository.
/// Sorgular yalnizca esitlik suzgeci kullanir, siralama istemcide: kutuphane kucuk, bilesik indeks gerekmesin.
class LibraryRepository {
  LibraryRepository(this._db);

  final FirebaseFirestore _db;

  /// Firestore toplu yazma siniri 500; ilk parcada bolum dokumani da oldugu icin kelime parcasi bir eksik.
  static const batchLimit = 500;

  CollectionReference<Map<String, dynamic>> get _shows => _db.collection(Collections.shows);
  CollectionReference<Map<String, dynamic>> get _episodes => _db.collection(Collections.episodes);
  CollectionReference<Map<String, dynamic>> get _words => _db.collection(Collections.episodeWords);
  CollectionReference<Map<String, dynamic>> get _progress => _db.collection(Collections.episodeProgress);

  // ---------- okuma ----------

  Stream<List<Show>> watchShows(String ownerId) => _shows
      .where(Show.fOwnerId, isEqualTo: ownerId)
      .snapshots()
      .map((q) => [for (final d in q.docs) Show.fromMap(d.id, d.data())]..sort((a, b) => a.title.compareTo(b.title)));

  /// En yeni bolum ustte. createdAt henuz yoksa (sunucu zamani bekleniyor) en yeni sayilir.
  Stream<List<Episode>> watchEpisodes(String ownerId) => _episodes
      .where(Episode.fOwnerId, isEqualTo: ownerId)
      .snapshots()
      .map((q) => sortNewest([for (final d in q.docs) Episode.fromMap(d.id, d.data())]));

  static List<Episode> sortNewest(List<Episode> list) {
    final far = DateTime(9999);
    return list..sort((a, b) => (b.createdAt ?? far).compareTo(a.createdAt ?? far));
  }

  Stream<List<EpisodeProgress>> watchProgress(String uid) => _progress
      .where(EpisodeProgress.fUserId, isEqualTo: uid)
      .snapshots()
      .map((q) => [for (final d in q.docs) EpisodeProgress.fromMap(d.data())]);

  /// Kutuphane satirlari. withProgress: false -> episode_progress okunmaz (ogretmenin bu koleksiyonda izni yok;
  /// okusaydi kural butun sorguyu reddeder, liste hic acilmazdi).
  Stream<List<LibraryEntry>> watchLibrary(String uid, {bool withProgress = true}) =>
      combineLatestAll<Object?>([watchEpisodes(uid), watchShows(uid), if (withProgress) watchProgress(uid)]).map((v) {
        final episodes = v[0] as List<Episode>;
        final shows = {for (final s in v[1] as List<Show>) s.id: s};
        final progress = withProgress
            ? {for (final p in v[2] as List<EpisodeProgress>) p.episodeId: p}
            : const <String, EpisodeProgress>{};
        return [
          for (final e in episodes)
            if (!e.isPack) LibraryEntry(episode: e, show: shows[e.showId], progress: progress[e.id]),
        ];
      });

  Stream<Episode?> watchEpisode(String id) =>
      _episodes.doc(id).snapshots().map((s) => s.data() == null ? null : Episode.fromMap(s.id, s.data()!));

  Future<Show?> getShow(String id) async {
    final s = await _shows.doc(id).get();
    return s.data() == null ? null : Show.fromMap(s.id, s.data()!);
  }

  /// Bolumun kelimeleri: cok gecen once, esitse alfabetik.
  Stream<List<EpisodeWord>> watchEpisodeWords(String episodeId) => _words
      .where(EpisodeWord.fEpisodeId, isEqualTo: episodeId)
      .snapshots()
      .map(
        (q) =>
            [for (final d in q.docs) EpisodeWord.fromMap(d.data())]
              ..sort((a, b) => b.count != a.count ? b.count.compareTo(a.count) : a.lemma.compareTo(b.lemma)),
      );

  /// Kelimenin gectigi, KULLANICININ bolumleri (episode_words herkese okunur ama baskasinin bolum basligi gosterilmez).
  Future<List<(Episode, int)>> episodesWithWord(String uid, String lemma) async {
    final words = await _words.where(EpisodeWord.fLemma, isEqualTo: lemma).get();
    final counts = {
      for (final d in words.docs) EpisodeWord.fromMap(d.data()).episodeId: EpisodeWord.fromMap(d.data()).count,
    };
    if (counts.isEmpty) return const [];
    final mine = await _episodes.where(Episode.fOwnerId, isEqualTo: uid).get();
    final out = [
      for (final d in mine.docs)
        if (counts.containsKey(d.id)) (Episode.fromMap(d.id, d.data()), counts[d.id]!),
    ];
    return out..sort((a, b) => b.$2.compareTo(a.$2));
  }

  // ---------- yazma ----------

  Future<String> createShow({required String uid, required String title, required String kind}) async {
    final ref = await _shows.add({
      ...Show.createMap(title: title.trim(), kind: kind, ownerId: uid),
      Show.fCreatedAt: FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Bolum + kelimeleri. Ilk toplu yazmada bolum ve ilk 499 kelime (kural episode_words icin getAfter ile bolumun sahibine
  /// bakar), kalanlar 500'luk parcalar halinde. Dizi (show) ONCEDEN var olmali: episodes kurali exists() kullaniyor.
  /// TELIF: yalnizca sayilar ve kelime listesi yazilir, cumle / metin yok.
  Future<String> saveEpisode({
    required String uid,
    required String showId,
    required String title,
    int? season,
    int? number,
    required EpisodeDraft draft,
  }) async {
    final ref = _episodes.doc();
    final episode = Episode(
      id: ref.id,
      showId: showId,
      ownerId: uid,
      title: title.trim(),
      season: season,
      number: number,
      sentenceCount: draft.sentenceCount,
      tokenCount: draft.tokenCount,
      uniqueLemmas: draft.uniqueLemmas,
      levelCounts: draft.levelCounts,
    );
    var batch = _db.batch()..set(ref, {...episode.toCreateMap(), Episode.fCreatedAt: FieldValue.serverTimestamp()});
    var inBatch = 1;
    for (final w in draft.words) {
      if (inBatch == batchLimit) {
        await batch.commit();
        batch = _db.batch();
        inBatch = 0;
      }
      final word = EpisodeWord(episodeId: ref.id, lemma: w.lemma, count: w.count, level: w.level);
      batch.set(_words.doc(EpisodeWord.docId(ref.id, w.lemma)), word.toMap());
      inBatch++;
    }
    await batch.commit();
    return ref.id;
  }

  /// Bolum ve kelimeleri silinir. Kelimeler ONCE: episode_words silme kurali bolumun sahibine get() ile bakar, bolum
  /// once silinirse kalan parcalar reddedilirdi. [progressOf]: ogrencinin uid'i; ilerleme kaydi da silinir (ogretmenin
  /// bu koleksiyonda izni yok, o null verir). Olmayan belgeye delete kuralda reddedildigi icin once sorguyla bakilir.
  Future<void> deleteEpisode(String episodeId, {String? progressOf}) async {
    final words = await _words.where(EpisodeWord.fEpisodeId, isEqualTo: episodeId).get();
    var batch = _db.batch();
    var inBatch = 0;
    for (final d in words.docs) {
      if (inBatch == batchLimit) {
        await batch.commit();
        batch = _db.batch();
        inBatch = 0;
      }
      batch.delete(d.reference);
      inBatch++;
    }
    if (inBatch == batchLimit) {
      await batch.commit();
      batch = _db.batch();
    }
    batch.delete(_episodes.doc(episodeId));
    await batch.commit();
    if (progressOf == null) return;
    final progress = await _progress
        .where(EpisodeProgress.fUserId, isEqualTo: progressOf)
        .where(EpisodeProgress.fEpisodeId, isEqualTo: episodeId)
        .get();
    for (final d in progress.docs) {
      await d.reference.delete();
    }
  }

  /// Ogrencinin bolum ilerlemesi (tam dokuman; kural create ve update'te ayni alanlari ister).
  Future<void> saveProgress(EpisodeProgress p) => _progress.doc(EpisodeProgress.docId(p.userId, p.episodeId)).set({
    ...p.toMap(),
    EpisodeProgress.fLastOpenedAt: FieldValue.serverTimestamp(),
  });
}
