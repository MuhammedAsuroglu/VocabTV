import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../core/roles.dart';
import '../models/app_user.dart';

/// `users` koleksiyonu. DESEN (diger repository'ler de boyle yazilir):
/// - yapicida FirebaseFirestore alir: uygulamada gercegi, testte FakeFirebaseFirestore verilir;
/// - koleksiyon adi Collections'tan, alan adlari modelden gelir (ekran alan adi bilmez);
/// - okuma `Stream`/`Future` ile model doner, yazma kuralin izin verdigi alanlardan baskasina dokunmaz;
/// - hata FirebaseException olarak yukari cikar; ekran AsyncBody / showMessage ile Turkce gosterir.
class UserRepository {
  UserRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(Collections.users);

  Future<AppUser?> get(String uid) async {
    final snap = await _col.doc(uid).get();
    final data = snap.data();
    return data == null ? null : AppUser.fromMap(uid, data);
  }

  Stream<AppUser?> watch(String uid) =>
      _col.doc(uid).snapshots().map((s) => s.data() == null ? null : AppUser.fromMap(uid, s.data()!));

  /// Yalnizca admin listeleyebilir (kural: list isAdmin). Rolu bozuk profiller listeye alinmaz.
  Stream<List<AppUser>> watchAll() => _col
      .orderBy(AppUser.fDisplayName)
      .snapshots()
      .map((q) => [for (final d in q.docs) ?AppUser.fromMap(d.id, d.data())]);

  /// Tek seferlik liste (admin). watchAll().first degil: ilk olay onbellekten eksik gelebilir.
  Future<List<AppUser>> getAll() async {
    final q = await _col.orderBy(AppUser.fDisplayName).get();
    return [for (final d in q.docs) ?AppUser.fromMap(d.id, d.data())];
  }

  /// Kendi profili: ad ve seviye. Rol/aktiflik bu yoldan DEGISMEZ (kural reddeder).
  Future<void> updateOwnProfile(String uid, {required String displayName, String? level}) {
    return _col.doc(uid).update({
      ...AppUser.selfUpdateMap(displayName: displayName.trim(), level: level),
      AppUser.fUpdatedAt: FieldValue.serverTimestamp(),
    });
  }

  /// Admin, baskasinin rolunu/aktifligini degistirir. Kendi profili icin kural reddeder (kilitlenme onlemi);
  /// ekran dugmeyi zaten kapali tutmali. Denetim kaydi (audit_logs) cagiranin isidir.
  Future<void> setRoleAndActive(String uid, {required AppRole role, required bool active}) {
    return _col.doc(uid).update({
      ...AppUser.adminUpdateMap(role: role, active: active),
      AppUser.fUpdatedAt: FieldValue.serverTimestamp(),
    });
  }
}
