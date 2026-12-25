import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:vocabtv_flutter/core/collections.dart';

// Sinif/odev testlerinin ortak tohum verisi. Alan adlari docs/04 ile ayni; testler kuralsiz sahte Firestore'a
// dogrudan yazar.

Future<void> seedClass(FakeFirebaseFirestore db, {String id = 'c1', String name = '9-A', String teacherId = 't1'}) =>
    db.collection(Collections.classes).doc(id).set({'name': name, 'teacherId': teacherId});

Future<void> seedMember(FakeFirebaseFirestore db, {String classId = 'c1', required String studentId, String? name}) =>
    db.collection(Collections.classMembers).doc('${classId}_$studentId').set({
      'classId': classId,
      'studentId': studentId,
      'studentName': name ?? 'Öğrenci $studentId',
      'code': 'ABC234',
      'joinedAt': Timestamp.fromDate(DateTime(2026, 12, 1)),
    });

Future<void> seedCode(
  FakeFirebaseFirestore db, {
  required String code,
  required String classId,
  String ownerId = 't1',
  String label = '9-A',
}) => db.collection(Collections.inviteCodes).doc(code).set({
  'type': 'class',
  'targetId': classId,
  'ownerId': ownerId,
  'label': label,
});

Future<void> seedAssignment(
  FakeFirebaseFirestore db, {
  required String id,
  String classId = 'c1',
  String teacherId = 't1',
  String episodeId = 'e1',
  String title = 'Ödev',
  DateTime? due,
}) => db.collection(Collections.assignments).doc(id).set({
  'classId': classId,
  'teacherId': teacherId,
  'episodeId': episodeId,
  'title': title,
  'dueAt': Timestamp.fromDate(due ?? DateTime(2099, 1, 1)),
  'createdAt': Timestamp.fromDate(DateTime(2026, 12, 1)),
});

Future<void> seedProgress(
  FakeFirebaseFirestore db, {
  required String assignmentId,
  required String classId,
  required String studentId,
  required int percent,
}) => db.collection(Collections.assignmentProgress).doc('${assignmentId}_$studentId').set({
  'assignmentId': assignmentId,
  'classId': classId,
  'studentId': studentId,
  'percent': percent,
});

Future<void> seedEpisodeWords(
  FakeFirebaseFirestore db,
  String episodeId,
  List<String> lemmas, {
  String title = 'Bölüm 1',
  String ownerId = 't1',
}) async {
  await db.collection(Collections.episodes).doc(episodeId).set({'title': title, 'ownerId': ownerId, 'showId': 'sh1'});
  for (final l in lemmas) {
    await db.collection(Collections.episodeWords).doc('${episodeId}_$l').set({
      'episodeId': episodeId,
      'lemma': l,
      'count': 1,
      'level': 'B1',
    });
  }
}

Future<void> seedKnown(FakeFirebaseFirestore db, String uid, List<String> lemmas) async {
  for (final l in lemmas) {
    await db.collection(Collections.knownWords).doc('${uid}_$l').set({'userId': uid, 'lemma': l});
  }
}
