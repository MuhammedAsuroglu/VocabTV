import '../core/collections.dart';

/// `roles/{roleId}` dokumani (docs/04 #2): ekranda gorunen ad + koleksiyon -> izinli islemler.
/// Kuraldaki alan listesi: name, perms.
class RolePerms {
  const RolePerms({required this.id, required this.name, required this.perms});

  final String id;
  final String name;
  final Map<String, Set<String>> perms;

  static const fName = 'name';
  static const fPerms = 'perms';

  /// Tanimadigimiz harfler (c/r/u/d disi) atilir: matris elle bozulsa da uygulama cokmesin.
  factory RolePerms.fromMap(String id, Map<String, dynamic> map) {
    final raw = map[fPerms];
    final perms = <String, Set<String>>{};
    if (raw is Map) {
      raw.forEach((coll, ops) {
        if (coll is String && ops is List) {
          perms[coll] = ops.whereType<String>().where(Op.all.contains).toSet();
        }
      });
    }
    return RolePerms(id: id, name: (map[fName] as String?) ?? id, perms: perms);
  }

  bool can(String collection, String op) => perms[collection]?.contains(op) ?? false;

  /// Yazarken sabit sira (c, r, u, d): ekranda ve farklarda tutarli gorunsun.
  Map<String, dynamic> toMap() => {
        fName: name,
        fPerms: {
          for (final e in perms.entries) e.key: [for (final o in const ['c', 'r', 'u', 'd']) if (e.value.contains(o)) o],
        },
      };
}
