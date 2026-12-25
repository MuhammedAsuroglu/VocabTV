import 'package:cloud_firestore/cloud_firestore.dart';

import 'class_model_utils.dart';

/// `assignments/{otomatik}` (docs/04 #16). Kural alanlari: classId, teacherId, episodeId, title, dueAt, createdAt;
/// guncellemede yalnizca title, dueAt, episodeId. Odevin icerigi bir BOLUM (episodeId, kural exists ile denetler);
/// kelime paketinden verilen odevde paket once ogretmenin bir bolumune donusturulur (WordPackRepository).
class Assignment {
  const Assignment({
    required this.id,
    required this.classId,
    required this.teacherId,
    required this.episodeId,
    required this.title,
    required this.dueAt,
    this.createdAt,
  });

  final String id;
  final String classId;
  final String teacherId;
  final String episodeId;
  final String title;
  final DateTime? dueAt;
  final DateTime? createdAt;

  static const fClassId = 'classId';
  static const fTeacherId = 'teacherId';
  static const fEpisodeId = 'episodeId';
  static const fTitle = 'title';
  static const fDueAt = 'dueAt';
  static const fCreatedAt = 'createdAt';

  static const maxTitleLength = 100;

  static String? validateTitle(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Ödev başlığını yaz.';
    if (v.length > maxTitleLength) return 'Başlık en fazla $maxTitleLength karakter olabilir.';
    return null;
  }

  /// Son tarih gecti mi (gun sonu sayilir: dueAt zaten 23:59'a ayarlanir).
  bool isOverdue(DateTime now) => dueAt != null && now.isAfter(dueAt!);

  factory Assignment.fromMap(String id, Map<String, dynamic> map) => Assignment(
    id: id,
    classId: (map[fClassId] as String?) ?? '',
    teacherId: (map[fTeacherId] as String?) ?? '',
    episodeId: (map[fEpisodeId] as String?) ?? '',
    title: (map[fTitle] as String?) ?? '',
    dueAt: dateOf(map[fDueAt]),
    createdAt: dateOf(map[fCreatedAt]),
  );

  /// Secilen gunun sonu: ogrenci son gun aksamina kadar yapabilsin.
  static DateTime endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59);

  /// createdAt repository'de eklenir.
  static Map<String, dynamic> createMap({
    required String classId,
    required String teacherId,
    required String episodeId,
    required String title,
    required DateTime dueAt,
  }) => {
    fClassId: classId,
    fTeacherId: teacherId,
    fEpisodeId: episodeId,
    fTitle: title.trim(),
    fDueAt: Timestamp.fromDate(endOfDay(dueAt)),
  };

  static Map<String, dynamic> updateMap({required String title, required DateTime dueAt, required String episodeId}) =>
      {fTitle: title.trim(), fDueAt: Timestamp.fromDate(endOfDay(dueAt)), fEpisodeId: episodeId};
}
