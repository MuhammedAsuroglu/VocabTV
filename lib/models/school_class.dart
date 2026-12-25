import 'class_model_utils.dart';

/// `classes/{otomatik}` (docs/04 #4). Kural: olusturmada name, teacherId, createdAt; guncellemede yalnizca name.
/// (Dart'ta 'Class' ayrilmis kelimeye cok yakin, bu yuzden SchoolClass.)
class SchoolClass {
  const SchoolClass({required this.id, required this.name, required this.teacherId, this.createdAt});

  final String id;
  final String name;
  final String teacherId;
  final DateTime? createdAt;

  static const fName = 'name';
  static const fTeacherId = 'teacherId';
  static const fCreatedAt = 'createdAt';

  /// Kuraldaki validTitle: 1-100 karakter.
  static const maxNameLength = 100;

  static String? validateName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Sınıf adını yaz.';
    if (v.length > maxNameLength) return 'Sınıf adı en fazla $maxNameLength karakter olabilir.';
    return null;
  }

  factory SchoolClass.fromMap(String id, Map<String, dynamic> map) => SchoolClass(
    id: id,
    name: (map[fName] as String?) ?? '',
    teacherId: (map[fTeacherId] as String?) ?? '',
    createdAt: dateOf(map[fCreatedAt]),
  );

  /// Zaman alani (createdAt) repository'de serverTimestamp ile eklenir.
  static Map<String, dynamic> createMap({required String name, required String teacherId}) => {
    fName: name.trim(),
    fTeacherId: teacherId,
  };

  static Map<String, dynamic> renameMap(String name) => {fName: name.trim()};
}

/// Ogretmen ana sayfasindaki sinif karti: sinif + ogrenci sayisi.
class ClassSummary {
  const ClassSummary(this.schoolClass, this.studentCount);
  final SchoolClass schoolClass;
  final int studentCount;
}
