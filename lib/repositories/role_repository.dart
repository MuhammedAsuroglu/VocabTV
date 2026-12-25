import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/role_perms.dart';

/// `roles` koleksiyonu. Kural: aktif her kullanici okur (menuler icin), yalnizca admin yazar.
/// PermissionProvider giriste get() ile okur; admin rol ekrani watchAll/save kullanir.
class RoleRepository {
  RoleRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(Collections.roles);

  Future<RolePerms?> get(String roleId) async {
    final data = (await _col.doc(roleId).get()).data();
    return data == null ? null : RolePerms.fromMap(roleId, data);
  }

  Stream<List<RolePerms>> watchAll() =>
      _col.snapshots().map((q) => [for (final d in q.docs) RolePerms.fromMap(d.id, d.data())]);

  Future<void> save(RolePerms role) => _col.doc(role.id).set(role.toMap());
}
