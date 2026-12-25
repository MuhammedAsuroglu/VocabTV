import 'class_model_utils.dart';

/// `assignment_progress/{assignmentId}_{studentId}` (docs/04 #17). Ogrenci kendisi yazar (kural: studentId == uid,
/// uyesi oldugu sinifin odevi). Ogretmen raporu yalnizca bunu ve class_members'i okur: ogrencinin kisisel
/// kelimelerine (known_words) erismez.
class AssignmentProgress {
  const AssignmentProgress({
    required this.assignmentId,
    required this.classId,
    required this.studentId,
    required this.percent,
    this.completedAt,
    this.updatedAt,
  });

  final String assignmentId;
  final String classId;
  final String studentId;
  final int percent;
  final DateTime? completedAt;
  final DateTime? updatedAt;

  static const fAssignmentId = 'assignmentId';
  static const fClassId = 'classId';
  static const fStudentId = 'studentId';
  static const fPercent = 'percent';
  static const fCompletedAt = 'completedAt';
  static const fUpdatedAt = 'updatedAt';

  static String docId(String assignmentId, String studentId) => '${assignmentId}_$studentId';

  bool get completed => percent >= 100;

  /// Bilinen / toplam kelime yuzdesi, ASAGI yuvarlanir (VocabTV kurali: %99.6 '100' gorunup bitmis sanilmasin).
  /// Bos pakette 0: yapilacak bir sey yok ama 'bitti' de denmez.
  static int percentOf(int known, int total) {
    if (total <= 0) return 0;
    final k = known.clamp(0, total);
    return (k * 100) ~/ total;
  }

  factory AssignmentProgress.fromMap(Map<String, dynamic> map) => AssignmentProgress(
    assignmentId: (map[fAssignmentId] as String?) ?? '',
    classId: (map[fClassId] as String?) ?? '',
    studentId: (map[fStudentId] as String?) ?? '',
    percent: (map[fPercent] as num?)?.toInt() ?? 0,
    completedAt: dateOf(map[fCompletedAt]),
    updatedAt: dateOf(map[fUpdatedAt]),
  );

  /// Zaman alanlari (completedAt yalnizca %100'de, updatedAt her zaman) repository'de eklenir.
  static Map<String, dynamic> baseMap({
    required String assignmentId,
    required String classId,
    required String studentId,
    required int percent,
  }) => {fAssignmentId: assignmentId, fClassId: classId, fStudentId: studentId, fPercent: percent.clamp(0, 100)};
}
