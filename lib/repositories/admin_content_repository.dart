import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/admin_word.dart';
import '../models/audit_entry.dart';

/// Ortak sozluk ve ceviriler (yonetici). Her yazma denetim kaydiyla ayni toplu yazmada.
class AdminContentRepository {
  AdminContentRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _lexicon => _db.collection(Collections.lexicon);
  CollectionReference<Map<String, dynamic>> get _translations => _db.collection(Collections.translations);

  Stream<List<AdminWord>> watchWords() => _lexicon
      .orderBy(AdminWord.fLemma)
      .snapshots()
      .map((q) => [for (final d in q.docs) AdminWord.fromMap(d.data())]);

  Stream<List<AdminTranslation>> watchTranslations() => _translations
      .orderBy(AdminTranslation.fLemma)
      .snapshots()
      .map((q) => [for (final d in q.docs) AdminTranslation.fromMap(d.data())]);

  Future<bool> wordExists(String lemma) async => (await _lexicon.doc(lemma).get()).exists;

  Future<bool> translationExists(String id) async => (await _translations.doc(id).get()).exists;

  Future<void> saveWord(String actorId, AdminWord word) => _commit(
        actorId,
        AuditEntry.lexiconEdit,
        _lexicon.doc(word.lemma),
        '${word.level} ${word.pos}'.trim(),
        data: word.toMap(),
      );

  Future<void> deleteWord(String actorId, AdminWord word) =>
      _commit(actorId, AuditEntry.lexiconDelete, _lexicon.doc(word.lemma), word.level);

  Future<void> saveTranslation(String actorId, AdminTranslation t) =>
      _commit(actorId, AuditEntry.translationEdit, _translations.doc(t.id), t.text, data: t.toMap(actorId));

  Future<void> deleteTranslation(String actorId, AdminTranslation t) =>
      _commit(actorId, AuditEntry.translationDelete, _translations.doc(t.id), t.text);

  /// data == null: silme.
  Future<void> _commit(
    String actorId,
    String action,
    DocumentReference<Map<String, dynamic>> ref,
    String details, {
    Map<String, dynamic>? data,
  }) {
    final batch = _db.batch();
    data == null ? batch.delete(ref) : batch.set(ref, data);
    batch.set(
      _db.collection(Collections.auditLogs).doc(),
      AuditEntry.createMap(actorId: actorId, action: action, targetPath: ref.path, details: details),
    );
    return batch.commit();
  }
}
