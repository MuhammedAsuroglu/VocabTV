import 'class_model_utils.dart';

/// `class_members/{classId}_{studentId}` (docs/04 #5). Bilesik kimlik ayni ogrencinin ayni sinifa iki kez
/// katilmasini engeller. Kural: yalnizca ogrenci kendini, sinifin GECERLI koduyla ekler; guncelleme yok.
class ClassMember {
  const ClassMember({
    required this.classId,
    required this.studentId,
    required this.studentName,
    required this.code,
    this.joinedAt,
  });

  final String classId;
  final String studentId;

  /// Rapor icin ad kopyasi: ogretmen users/{ogrenci} belgesini okuyamaz (kural).
  final String studentName;
  final String code;
  final DateTime? joinedAt;

  static const fClassId = 'classId';
  static const fStudentId = 'studentId';
  static const fStudentName = 'studentName';
  static const fCode = 'code';
  static const fJoinedAt = 'joinedAt';

  static String docId(String classId, String studentId) => '${classId}_$studentId';

  String get id => docId(classId, studentId);

  factory ClassMember.fromMap(Map<String, dynamic> map) => ClassMember(
    classId: (map[fClassId] as String?) ?? '',
    studentId: (map[fStudentId] as String?) ?? '',
    studentName: (map[fStudentName] as String?) ?? '',
    code: (map[fCode] as String?) ?? '',
    joinedAt: dateOf(map[fJoinedAt]),
  );

  /// joinedAt repository'de serverTimestamp ile eklenir.
  static Map<String, dynamic> createMap({
    required String classId,
    required String studentId,
    required String studentName,
    required String code,
  }) => {fClassId: classId, fStudentId: studentId, fStudentName: studentName, fCode: code};
}
