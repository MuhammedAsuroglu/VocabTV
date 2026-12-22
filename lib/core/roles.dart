// Rol tanimlari (docs/06). Asil yetki kontrolu firebase/firestore.rules'ta; buradaki bilgi yalnizca
// istemcide yonlendirme ve menu icin. Matris firebase/seed/roles.json ile ayni tutulur.

enum AppRole {
  admin('admin', 'Yönetici', '/admin', false),
  teacher('teacher', 'Öğretmen', '/teacher', false),
  student('student', 'Öğrenci', '/student', true),
  observer('observer', 'Veli / Gözlemci', '/observer', true);

  const AppRole(this.id, this.label, this.homePath, this.selfRegisterable);

  /// Firestore'daki `users.role` degeri.
  final String id;
  final String label;
  final String homePath;

  /// Kayit ekraninda secilebilir mi? teacher/admin rolunu yalnizca admin verir (kural da ayni).
  final bool selfRegisterable;

  /// Bilinmeyen metin null doner: sessizce 'student' saymak yetki hatasini gizlerdi.
  static AppRole? fromId(String? id) {
    for (final r in values) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Adres bu rolun alanina mi ait? Ornek: '/admin/users' -> admin.
  static AppRole? ownerOfPath(String path) {
    for (final r in values) {
      if (path == r.homePath || path.startsWith('${r.homePath}/')) return r;
    }
    return null;
  }
}

/// Rol ana sayfasinda "yakinda" listesi: docs/05 ekran listesindeki planli ekranlar.
const Map<AppRole, List<String>> plannedModules = {
  AppRole.student: ['Kütüphane ve bölüm ekleme', 'Tekrar (kartlar)', 'Kelimelerim', 'Ödevlerim', 'İstatistiklerim'],
  AppRole.teacher: ['Sınıflarım', 'Ödev oluşturma', 'Sınıf raporu', 'Bölümler'],
  AppRole.observer: ['Öğrenci bağla (kod ile)', 'Öğrenci ilerlemesi'],
  AppRole.admin: ['Kullanıcı yönetimi', 'Rol ve yetki matrisi', 'Sözlük ve çeviriler', 'Denetim kaydı'],
};
