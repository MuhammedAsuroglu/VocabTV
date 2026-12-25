/// Odev olusturulunca sinif ogrencilerine yazilan `notifications` belgesi (docs/04 #18). Bildirim ekranini ve
/// okuma/silmeyi ortak modul yazar; bu modul yalnizca OLUSTURUR. Kural: fromId == uid, read == false,
/// type listede, title 1-100 karakter. (Cloud Functions olmadigi icin istemciden yazilir, docs/06 risk notu.)
class AssignmentNotification {
  AssignmentNotification._();

  static const fUserId = 'userId';
  static const fFromId = 'fromId';
  static const fType = 'type';
  static const fTitle = 'title';
  static const fBody = 'body';
  static const fRead = 'read';
  static const fCreatedAt = 'createdAt';

  static const typeAssignment = 'assignment';

  /// createdAt repository'de eklenir.
  static Map<String, dynamic> createMap({
    required String userId,
    required String fromId,
    required String title,
    required String body,
  }) {
    final t = title.trim();
    return {
      fUserId: userId,
      fFromId: fromId,
      fType: typeAssignment,
      fTitle: t.length > 100 ? t.substring(0, 100) : t,
      fBody: body,
      fRead: false,
    };
  }
}
