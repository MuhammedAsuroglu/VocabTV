import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/inbox_item.dart';

/// Kullanicinin KENDI bildirimleri. Kural: yalnizca alici okur/siler, guncellemede sadece `read`.
class InboxRepository {
  InboxRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(Collections.notifications);

  /// En yeniden eskiye (bilesik indeks: userId + createdAt desc).
  Stream<List<InboxItem>> watch(String uid) => _col
      .where(InboxItem.fUserId, isEqualTo: uid)
      .orderBy(InboxItem.fCreatedAt, descending: true)
      .snapshots()
      .map((q) => [for (final d in q.docs) InboxItem.fromMap(d.id, d.data())]);

  Future<void> markRead(String id) => _col.doc(id).update({InboxItem.fRead: true});

  Future<void> delete(String id) => _col.doc(id).delete();

  /// Okunmamislarin hepsini okundu yapar; kac tane oldugunu doner.
  Future<int> markAllRead(String uid) async {
    final q = await _col.where(InboxItem.fUserId, isEqualTo: uid).get();
    final unread = q.docs.where((d) => d.data()[InboxItem.fRead] != true).toList();
    // Toplu yazma en fazla 500 islem alir.
    for (var i = 0; i < unread.length; i += 400) {
      final batch = _db.batch();
      for (final d in unread.skip(i).take(400)) {
        batch.update(d.reference, {InboxItem.fRead: true});
      }
      await batch.commit();
    }
    return unread.length;
  }
}
