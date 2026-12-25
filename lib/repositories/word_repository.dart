import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../core/srs/scheduler.dart' as srs;
import '../core/srs/word_state.dart';
import '../models/study_stats.dart';
import '../models/word_card.dart';
import 'stream_utils.dart';

/// known_words + saved_words + review_logs + daily_stats. Kelime durumu kurali word_state.dart'tan (VocabTV wordstate.js):
/// bilinen kelimenin karti SILINMEZ, askida kalir (kart dokumani durur, kelime known_words'te oldugu icin Tekrar'a girmez);
/// kaydetmek 'ogrenmek istiyorum' demektir: kelime bilinenlerden cikar, askidaki kart Tekrar'a doner.
class WordRepository {
  WordRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _known => _db.collection(Collections.knownWords);
  CollectionReference<Map<String, dynamic>> get _saved => _db.collection(Collections.savedWords);
  CollectionReference<Map<String, dynamic>> get _logs => _db.collection(Collections.reviewLogs);
  CollectionReference<Map<String, dynamic>> get _stats => _db.collection(Collections.dailyStats);

  DocumentReference<Map<String, dynamic>> _knownDoc(String uid, String lemma) =>
      _known.doc(KnownWord.docId(uid, lemma));
  DocumentReference<Map<String, dynamic>> _savedDoc(String uid, String lemma) =>
      _saved.doc(SavedWord.docId(uid, lemma));

  // ---------- okuma (kural: userId == uid suzgeci sart, yoksa liste reddedilir) ----------

  Stream<List<KnownWord>> watchKnown(String uid) => _known
      .where(KnownWord.fUserId, isEqualTo: uid)
      .snapshots()
      .map((q) => [for (final d in q.docs) KnownWord.fromMap(d.data())]..sort((a, b) => a.lemma.compareTo(b.lemma)));

  Stream<List<SavedWord>> watchSaved(String uid) => _saved
      .where(SavedWord.fUserId, isEqualTo: uid)
      .snapshots()
      .map((q) => [for (final d in q.docs) SavedWord.fromMap(d.data())]..sort((a, b) => a.lemma.compareTo(b.lemma)));

  Future<List<SavedWord>> loadSaved(String uid) async => [
    for (final d in (await _saved.where(SavedWord.fUserId, isEqualTo: uid).get()).docs) SavedWord.fromMap(d.data()),
  ];

  Future<Set<String>> loadKnownLemmas(String uid) async => {
    for (final d in (await _known.where(KnownWord.fUserId, isEqualTo: uid).get()).docs)
      KnownWord.fromMap(d.data()).lemma,
  };

  /// Tek kelimenin durumu (kelime detayi): bilinen mi, karti var mi.
  Stream<(bool, SavedWord?)> watchWord(String uid, String lemma) {
    return combineLatestAll<Object?>([_knownDoc(uid, lemma).snapshots(), _savedDoc(uid, lemma).snapshots()]).map((v) {
      final known = v[0] as DocumentSnapshot<Map<String, dynamic>>;
      final saved = v[1] as DocumentSnapshot<Map<String, dynamic>>;
      return (known.exists, saved.data() == null ? null : SavedWord.fromMap(saved.data()!));
    });
  }

  // ---------- yazma ----------

  /// 'Biliyorum'. Kart varsa askida kalir (silinmez). Zaten biliniyorsa yazilmaz: kural known_words guncellemesini reddeder.
  Future<void> markKnown(String uid, String lemma) async {
    final ref = _knownDoc(uid, lemma);
    if ((await ref.get()).exists) return;
    await ref.set({...KnownWord.createMap(uid, lemma), KnownWord.fCreatedAt: FieldValue.serverTimestamp()});
  }

  /// 'Bilmiyorum' / bilinenlerden cikar.
  Future<void> unmarkKnown(String uid, String lemma) => _knownDoc(uid, lemma).delete();

  /// 'Kaydet' (planSave): kart yoksa yeni kart + gunun yeni kelime sayaci; kelime biliniyorsa bilinenlerden cikar.
  /// Kart zaten varsa degismez (askidaysa bilinenlerden cikinca Tekrar'a doner). Hepsi tek toplu yazmada.
  Future<SavePlan> saveWord(
    String uid,
    String lemma, {
    String translation = '',
    String? episodeId,
    DateTime? now,
  }) async {
    final savedRef = _savedDoc(uid, lemma);
    final knownRef = _knownDoc(uid, lemma);
    final savedSnap = await savedRef.get();
    final knownSnap = await knownRef.get();
    final existing = savedSnap.data() == null ? null : SavedWord.fromMap(savedSnap.data()!).toCard();
    final plan = planSave([?existing], {if (knownSnap.exists) lemma}, lemma);
    final batch = _db.batch();
    if (plan.unknow) batch.delete(knownRef);
    if (plan.existing == null) {
      final card = SavedWord.fresh(userId: uid, lemma: lemma, episodeId: episodeId, translation: translation);
      batch.set(savedRef, {
        ...card.toCreateMap(),
        SavedWord.fCreatedAt: FieldValue.serverTimestamp(),
        SavedWord.fUpdatedAt: FieldValue.serverTimestamp(),
      });
      final date = srs.studyDayIso(now ?? DateTime.now());
      batch.set(
        _stats.doc(DailyStat.docId(uid, date)),
        DailyStat.incrementMap(uid, date, newWords: 1),
        SetOptions(merge: true),
      );
    }
    await batch.commit();
    return plan;
  }

  /// Karti siler (Kelimelerim). Tekrar gecmisi (review_logs) kalir: kural silmeyi kapatiyor.
  Future<void> deleteSaved(String uid, String lemma) => _savedDoc(uid, lemma).delete();

  /// Tekrar cevabi: tek toplu yazmada kart guncellenir + review_logs eklenir + daily_stats artar (docs/modules/tekrar-srs.md).
  /// Yeni zaman scheduler.answer'dan (VocabTV ile ayni). Guncellenmis karti dondurur.
  Future<SavedWord> answer(SavedWord word, int rating, {DateTime? now}) async {
    final at = now ?? DateTime.now();
    final date = srs.studyDayIso(at);
    final next = word.withCard(srs.answer(word.toCard(), rating, at), day: date);
    final log = ReviewLog(userId: word.userId, lemma: word.lemma, rating: rating, intervalDays: next.intervalDays);
    final batch = _db.batch()
      ..update(_savedDoc(word.userId, word.lemma), {
        ...next.scheduleMap(),
        SavedWord.fUpdatedAt: FieldValue.serverTimestamp(),
      })
      ..set(_logs.doc(), {...log.toCreateMap(), ReviewLog.fReviewedAt: FieldValue.serverTimestamp()})
      ..set(
        _stats.doc(DailyStat.docId(word.userId, date)),
        DailyStat.incrementMap(word.userId, date, reviews: 1, correct: rating == srs.again ? 0 : 1),
        SetOptions(merge: true),
      );
    await batch.commit();
    return next;
  }
}
