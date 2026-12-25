import 'assignment.dart';
import 'assignment_progress.dart';
import 'class_member.dart';

/// Sinif raporu (ekran 19): ogrenci x odev yuzdeleri. Yalnizca class_members (ad kopyasi) ve
/// assignment_progress'ten kurulur; ogrencinin kisisel kelime verisi okunmaz.
class ClassReport {
  const ClassReport({required this.members, required this.assignments, required this.progress});

  final List<ClassMember> members;

  /// Son tarihe gore sirali.
  final List<Assignment> assignments;

  /// assignmentId -> studentId -> ilerleme.
  final Map<String, Map<String, AssignmentProgress>> progress;

  int percentFor(String assignmentId, String studentId) => progress[assignmentId]?[studentId]?.percent ?? 0;

  /// Son tarih gecti ve bitirilmedi: raporda vurgulanir.
  bool isLate(Assignment a, String studentId, DateTime now) => a.isOverdue(now) && percentFor(a.id, studentId) < 100;

  /// Ogrencinin butun odevlerdeki ortalamasi (asagi yuvarlanir). Odev yoksa 0.
  int averageFor(String studentId) {
    if (assignments.isEmpty) return 0;
    final sum = assignments.fold<int>(0, (s, a) => s + percentFor(a.id, studentId));
    return sum ~/ assignments.length;
  }

  int lateCount(String studentId, DateTime now) => assignments.where((a) => isLate(a, studentId, now)).length;
}

/// Ogrencinin 'Odevlerim' listesindeki satir.
class StudentAssignment {
  const StudentAssignment({required this.assignment, required this.className, this.progress});

  final Assignment assignment;
  final String className;
  final AssignmentProgress? progress;

  int get percent => progress?.percent ?? 0;
}
