import 'package:flutter/foundation.dart';

import '../core/collections.dart';
import '../models/role_perms.dart';
import '../repositories/role_repository.dart';
import 'auth_provider.dart';

/// Rol-yetki matrisi istemci tarafi (docs/06). Giriste roles/{rol}.perms bir kez okunur; arayuz dugmeleri
/// can() ile gizlenir/acilir. ASIL KORUMA firestore.rules'tadir: burasi yalnizca kullaniciya yapamayacagi
/// dugmeyi gostermemek icin. Okuma kurali roles'u aktif her kullaniciya acar (rules: roles allow read: active()).
///
/// Varsayilan RET: matris yuklenmeden, yuklenemezse ya da rol dokumani yoksa can() false doner.
/// (roles.dart'a yedek kopya koymak admin'in matriste yaptigi degisikligi istemcide gizlerdi.)
class PermissionProvider extends ChangeNotifier {
  PermissionProvider(this._repo, this._auth) {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final RoleRepository _repo;
  final AuthProvider _auth;

  RolePerms? _role;
  String? _loadedFor; // hangi uid+rol icin yuklendi; ayni kullanicida tekrar okumamak icin
  bool _loading = false;
  bool _failed = false;
  bool _disposed = false;

  bool get loading => _loading;
  bool get loaded => _role != null;

  /// Okuma hatasi (ag, kural). Ekran isterse 'yetkiler yuklenemedi' gosterip reload() cagirabilir.
  bool get failed => _failed;
  RolePerms? get role => _role;

  bool can(String collection, String op) {
    assert(Op.all.contains(op), "op 'c', 'r', 'u' ya da 'd' olmali: $op");
    return _role?.can(collection, op) ?? false;
  }

  Future<void> reload() async {
    _loadedFor = null;
    await _onAuthChanged();
  }

  Future<void> _onAuthChanged() async {
    final user = _auth.status == AuthStatus.signedIn ? _auth.user : null;
    final key = user == null ? null : '${user.uid}:${user.role.id}';
    if (key == _loadedFor) return;
    _loadedFor = key;
    if (user == null) {
      _role = null;
      _failed = false;
      _loading = false;
      _notify();
      return;
    }
    _role = null;
    _failed = false;
    _loading = true;
    _notify();
    RolePerms? loadedRole;
    var failed = false;
    try {
      loadedRole = await _repo.get(user.role.id);
    } catch (_) {
      failed = true;
    }
    if (_disposed || key != _loadedFor) return; // bu sirada cikis yapildi ya da hesap degisti
    _role = loadedRole;
    _failed = failed;
    _loading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
