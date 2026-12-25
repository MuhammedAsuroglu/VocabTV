// Firestore koleksiyon adlari (docs/04, 22 koleksiyon). Adlar firestore.rules ve firebase/seed/roles.json ile
// AYNI olmali: PermissionProvider.can() ve kurallardaki can() ayni anahtari arar. Elle metin yazmak yerine
// bu sabitler kullanilir; yazim hatasi sessizce 'yetki yok' gibi gorunuyordu.
// test/collections_test.dart listeyi kurallar ve tohum veriyle karsilastirir.

class Collections {
  Collections._();

  static const users = 'users';
  static const roles = 'roles';
  static const inviteCodes = 'invite_codes';
  static const classes = 'classes';
  static const classMembers = 'class_members';
  static const observerLinks = 'observer_links';
  static const shows = 'shows';
  static const episodes = 'episodes';
  static const episodeWords = 'episode_words';
  static const lexicon = 'lexicon';
  static const translations = 'translations';
  static const knownWords = 'known_words';
  static const savedWords = 'saved_words';
  static const reviewLogs = 'review_logs';
  static const episodeProgress = 'episode_progress';
  static const assignments = 'assignments';
  static const assignmentProgress = 'assignment_progress';
  static const notifications = 'notifications';
  static const userSettings = 'user_settings';
  static const dailyStats = 'daily_stats';
  static const wordPacks = 'word_packs';
  static const auditLogs = 'audit_logs';

  /// docs/04 tablosundaki sirayla.
  static const all = [
    users,
    roles,
    inviteCodes,
    classes,
    classMembers,
    observerLinks,
    shows,
    episodes,
    episodeWords,
    lexicon,
    translations,
    knownWords,
    savedWords,
    reviewLogs,
    episodeProgress,
    assignments,
    assignmentProgress,
    notifications,
    userSettings,
    dailyStats,
    wordPacks,
    auditLogs,
  ];
}

/// Yonetici ekranlarinda gorunen adlar (teknik ad yaninda kucuk yazilir: kurallar ve belgeler onu kullaniyor).
const Map<String, String> collectionLabels = {
  Collections.users: 'Kullanıcılar',
  Collections.roles: 'Roller',
  Collections.inviteCodes: 'Katılma kodları',
  Collections.classes: 'Sınıflar',
  Collections.classMembers: 'Sınıf üyelikleri',
  Collections.observerLinks: 'Veli bağlantıları',
  Collections.shows: 'Diziler ve filmler',
  Collections.episodes: 'Bölümler',
  Collections.episodeWords: 'Bölüm kelimeleri',
  Collections.lexicon: 'Sözlük',
  Collections.translations: 'Çeviriler',
  Collections.knownWords: 'Bilinen kelimeler',
  Collections.savedWords: 'Kelime kartları',
  Collections.reviewLogs: 'Tekrar geçmişi',
  Collections.episodeProgress: 'Bölüm ilerlemesi',
  Collections.assignments: 'Ödevler',
  Collections.assignmentProgress: 'Ödev ilerlemesi',
  Collections.notifications: 'Bildirimler',
  Collections.userSettings: 'Kullanıcı ayarları',
  Collections.dailyStats: 'Günlük özet',
  Collections.wordPacks: 'Kelime paketleri',
  Collections.auditLogs: 'Denetim kaydı',
};

/// Yetki islemleri: roles/{rol}.perms[koleksiyon] listesindeki harfler (docs/06).
class Op {
  Op._();
  static const create = 'c';
  static const read = 'r';
  static const update = 'u';
  static const delete = 'd';
  static const all = {create, read, update, delete};
}
