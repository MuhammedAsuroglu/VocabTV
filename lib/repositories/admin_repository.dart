import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../core/roles.dart';
import '../models/app_user.dart';
import '../models/audit_entry.dart';
import '../models/inbox_item.dart';
import '../models/role_perms.dart';

/// Yonetim yazmalari. Her degisiklik denetim kaydiyla AYNI toplu yazmada: biri reddedilirse ikisi de yazilmaz.
class AdminRepository {
  AdminRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _audit => _db.collection(Collections.auditLogs);

  /// Rol ve/veya aktiflik. [actorId] kendisiyse reddedilir (kural da reddeder). Degisiklik yoksa yazmaz.
  /// [notify]: rol degisince kullaniciya bildirim.
  Future<void> changeUser({
    required String actorId,
    required AppUser target,
    required AppRole role,
    required bool active,
    bool notify = true,
  }) async {
    if (actorId == target.uid) throw ArgumentError('Kendi rolunu/aktifligini degistiremezsin');
    final roleChanged = role != target.role;
    final activeChanged = active != target.active;
    if (!roleChanged && !activeChanged) return;
    final path = '${Collections.users}/${target.uid}';
    final batch = _db.batch();
    batch.update(_db.collection(Collections.users).doc(target.uid), {
      ...AppUser.adminUpdateMap(role: role, active: active),
      AppUser.fUpdatedAt: FieldValue.serverTimestamp(),
    });
    void log(String action, String details) => batch.set(
      _audit.doc(),
      AuditEntry.createMap(actorId: actorId, action: action, targetPath: path, details: details),
    );
    if (roleChanged) {
      log(AuditEntry.roleChange, '${target.email}: ${target.role.id} -> ${role.id}');
      if (notify) {
        batch.set(
          _db.collection(Collections.notifications).doc(),
          InboxItem.createMap(
            userId: target.uid,
            fromId: actorId,
            type: 'role',
            title: 'Rolün değiştirildi',
            body: 'Yeni rolün: ${role.label}',
          ),
        );
      }
    }
    if (activeChanged) log(active ? AuditEntry.activate : AuditEntry.deactivate, target.email);
    await batch.commit();
  }

  /// Degisen rol belgeleri + her biri icin denetim kaydi.
  Future<void> saveRoles({
    required String actorId,
    required List<({RolePerms before, RolePerms after})> changes,
  }) async {
    if (changes.isEmpty) return;
    final batch = _db.batch();
    for (final c in changes) {
      batch.set(_db.collection(Collections.roles).doc(c.after.id), c.after.toMap());
      batch.set(
        _audit.doc(),
        AuditEntry.createMap(
          actorId: actorId,
          action: AuditEntry.permsChange,
          targetPath: '${Collections.roles}/${c.after.id}',
          details: _diff(c.before, c.after),
        ),
      );
    }
    await batch.commit();
  }

  /// "lexicon +u -d" bicimi: kayitta neyin degistigi okunabilsin.
  String _diff(RolePerms before, RolePerms after) {
    final parts = <String>[];
    for (final coll in {...before.perms.keys, ...after.perms.keys}) {
      final a = before.perms[coll] ?? const <String>{};
      final b = after.perms[coll] ?? const <String>{};
      final ops = [for (final o in b.difference(a)) '+$o', for (final o in a.difference(b)) '-$o'];
      if (ops.isNotEmpty) parts.add('$coll ${ops.join(' ')}');
    }
    return parts.join(', ');
  }

  /// En yeni kayitlar (salt okunur).
  Stream<List<AuditEntry>> watchAudit({int limit = 200}) => _audit
      .orderBy(AuditEntry.fAt, descending: true)
      .limit(limit)
      .snapshots()
      .map((q) => [for (final d in q.docs) AuditEntry.fromMap(d.id, d.data())]);
}
