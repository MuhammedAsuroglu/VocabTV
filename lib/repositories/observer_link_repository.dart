import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/observer_link.dart';

/// Veli kodlari (invite_codes, type observer) ve veli-ogrenci baglantilari (observer_links).
class ObserverLinkRepository {
  ObserverLinkRepository(this._db, {Random? random}) : _random = random ?? Random.secure();

  final FirebaseFirestore _db;
  final Random _random;

  /// Karistirilan karakterler (0/O, 1/I) yok: kod elle yaziliyor.
  static const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const codeLength = 6;

  CollectionReference<Map<String, dynamic>> get _codes => _db.collection(Collections.inviteCodes);
  CollectionReference<Map<String, dynamic>> get _links => _db.collection(Collections.observerLinks);

  String _newCode() => List.generate(codeLength, (_) => alphabet[_random.nextInt(alphabet.length)]).join();

  /// Ogrenci kendisi icin kod uretir. Ayni kod varsa yenisi denenir (ustune yazmayi kural reddeder).
  Future<String> createInvite({required String studentId, required String studentName}) async {
    for (var i = 0; i < 5; i++) {
      final code = _newCode();
      if ((await _codes.doc(code).get()).exists) continue;
      await _codes.doc(code).set(ObserverInvite.createMap(studentId: studentId, label: studentName));
      return code;
    }
    throw StateError('Bos kod bulunamadi');
  }

  /// Ogrencinin urettigi veli kodlari. Sorgu ownerId ile: kural listelemeyi yalnizca sahibine acar.
  Stream<List<ObserverInvite>> watchInvites(String studentId) => _codes
      .where(ObserverInvite.fOwnerId, isEqualTo: studentId)
      .snapshots()
      .map((q) => [for (final d in q.docs) ?ObserverInvite.fromMap(d.id, d.data())]);

  Future<void> deleteInvite(String code) => _codes.doc(code).delete();

  /// Kod yoksa ya da veli kodu degilse null.
  Future<ObserverInvite?> findInvite(String code) async {
    final data = (await _codes.doc(code.trim().toUpperCase()).get()).data();
    return data == null ? null : ObserverInvite.fromMap(code.trim().toUpperCase(), data);
  }

  Stream<List<ObserverLink>> watchForObserver(String observerId) => _watch(ObserverLink.fObserverId, observerId);

  Stream<List<ObserverLink>> watchForStudent(String studentId) => _watch(ObserverLink.fStudentId, studentId);

  Stream<List<ObserverLink>> _watch(String field, String uid) => _links
      .where(field, isEqualTo: uid)
      .snapshots()
      .map((q) => [for (final d in q.docs) ObserverLink.fromMap(d.data())]);

  /// Sorgu ile bakilir: olmayan baglantiyi tek tek get() etmek kuralda reddedilir (resource bos).
  Future<ObserverLink?> findLink(String observerId, String studentId) async {
    final q = await _links.where(ObserverLink.fObserverId, isEqualTo: observerId).get();
    for (final d in q.docs) {
      final link = ObserverLink.fromMap(d.data());
      if (link.studentId == studentId) return link;
    }
    return null;
  }

  Future<void> link({required String observerId, required ObserverInvite invite}) => _links
      .doc('${observerId}_${invite.studentId}')
      .set(ObserverLink.createMap(observerId: observerId, invite: invite));

  /// Ogrenci baglantiyi kaldirir. Baglanirken kullanilan kod ONCE silinir: kalsaydi veli ayni kodla hemen yeniden
  /// baglanabilirdi. Kod zaten silinmis olabilir; olmayan belgeye delete kuralda reddedildigi icin sorguyla bakilir.
  Future<void> unlink(ObserverLink link) async {
    final mine = await _codes.where(ObserverInvite.fOwnerId, isEqualTo: link.studentId).get();
    for (final d in mine.docs) {
      if (d.id == link.code) await d.reference.delete();
    }
    await _links.doc(link.id).delete();
  }
}
