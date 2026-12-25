import '../core/roles.dart';

/// `users/{uid}` dokumani (docs/04 #1). Firestore alan adlari yalnizca burada yazilir.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    required this.active,
    this.level,
  });

  final String uid;
  final String email;
  final String displayName;
  final AppRole role;
  final bool active;
  final String? level;

  static const fEmail = 'email';
  static const fDisplayName = 'displayName';
  static const fRole = 'role';
  static const fActive = 'active';
  static const fLevel = 'level';
  static const fCreatedAt = 'createdAt';
  static const fUpdatedAt = 'updatedAt';

  /// Rol tanimsizsa null: profil bozuk sayilir, oturum kapatilir (yetkisiz varsayilan rol vermemek icin).
  static AppUser? fromMap(String uid, Map<String, dynamic> map) {
    final role = AppRole.fromId(map[fRole] as String?);
    if (role == null) return null;
    return AppUser(
      uid: uid,
      email: (map[fEmail] as String?) ?? '',
      displayName: (map[fDisplayName] as String?) ?? '',
      role: role,
      active: map[fActive] == true,
      level: map[fLevel] as String?,
    );
  }

  /// Kayit aninda yazilan alanlar; zaman alanlarini repository ekler (serverTimestamp).
  Map<String, dynamic> toCreateMap() => {
        fEmail: email,
        fDisplayName: displayName,
        fRole: role.id,
        fActive: active,
      };

  /// Kullanicinin KENDI profilinde degistirebildigi alanlar (kural: changedOnly displayName, level, updatedAt).
  /// role/active buraya girerse kural tum guncellemeyi reddeder; bu yuzden ayri yontem.
  static Map<String, dynamic> selfUpdateMap({required String displayName, String? level}) => {
        fDisplayName: displayName,
        fLevel: ?level,
      };

  /// Yalnizca admin, baskasinin profilinde (kural: changedOnly role, active, updatedAt).
  static Map<String, dynamic> adminUpdateMap({required AppRole role, required bool active}) => {
        fRole: role.id,
        fActive: active,
      };

  AppUser copyWith({String? displayName, AppRole? role, bool? active, String? level}) => AppUser(
        uid: uid,
        email: email,
        displayName: displayName ?? this.displayName,
        role: role ?? this.role,
        active: active ?? this.active,
        level: level ?? this.level,
      );
}
