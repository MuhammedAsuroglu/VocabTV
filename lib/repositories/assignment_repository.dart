import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/assignment.dart';
import '../models/assignment_notification.dart';
import '../models/assignment_progress.dart';
import '../models/class_member.dart';
import '../models/class_model_utils.dart';
import '../models/class_report.dart';
import '../models/school_class.dart';
import 'stream_utils.dart';

/// `assignments`, `assignment_progress` ve odev bildirimleri (`notifications`, yalnizca olusturma).
/// Sorgu notlari (kurallar sorguyu sonuclarin hepsi icin kanitlayabilmeli):
/// - ogretmen odevleri teacherId == uid ile sorgular (classId tek basina yetmez: kural teacherId'ye bakar);
/// - ogrenci odevleri sinif basina classId == X ile (kural memberOf(X)); 'in' ile tek sorgu kuralda kanitlanamaz;
/// - ilerleme: ogretmen assignmentId == A ile (kural get(assignments/A)), ogrenci studentId == uid ile.
class AssignmentRepository {
  AssignmentRepository(this._db);

  final FirebaseFirestore _db;

  static const _batchLimit = 450;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(Collections.assignments);
  CollectionReference<Map<String, dynamic>> get _progress => _db.collection(Collections.assignmentProgress);
  CollectionReference<Map<String, dynamic>> get _members => _db.collection(Collections.classMembers);

  static int _byDue(Assignment a, Assignment b) {
    final x = a.dueAt, y = b.dueAt;
    if (x == null || y == null) return x == null ? (y == null ? 0 : 1) : -1;
    return x.compareTo(y);
  }

  List<Assignment> _list(QuerySnapshot<Map<String, dynamic>> q) => [
    for (final d in q.docs) Assignment.fromMap(d.id, d.data()),
  ];

  /// Ogretmenin bir sinifa verdigi odevler, son tarihe gore. Iki esitlik filtresi: bilesik indeks gerekmez,
  /// siralama istemcide.
  Stream<List<Assignment>> watchClassAssignments({required String classId, required String teacherId}) => _col
      .where(Assignment.fTeacherId, isEqualTo: teacherId)
      .where(Assignment.fClassId, isEqualTo: classId)
      .snapshots()
      .map((q) => _list(q)..sort(_byDue));

  /// Ogretmenin butun odevleri, en yeni once (ana sayfadaki 'son odevler').
  Stream<List<Assignment>> watchTeacherAssignments(String teacherId) => _col
      .where(Assignment.fTeacherId, isEqualTo: teacherId)
      .snapshots()
      .map((q) => _list(q)..sort((a, b) => (b.createdAt ?? DateTime(9999)).compareTo(a.createdAt ?? DateTime(9999))));

  Future<Assignment?> get(String id) async {
    final snap = await _col.doc(id).get();
    final data = snap.data();
    return data == null ? null : Assignment.fromMap(id, data);
  }

  Stream<Assignment?> watch(String id) =>
      _col.doc(id).snapshots().map((s) => s.data() == null ? null : Assignment.fromMap(id, s.data()!));

  /// Odevi olusturur ve sinifin her ogrencisine bildirim yazar (ayni toplu yazmada: odev yazilamazsa bildirim
  /// de gitmez). Doner: odev kimligi.
  Future<String> create({
    required SchoolClass schoolClass,
    required String teacherId,
    required String episodeId,
    required String title,
    required DateTime dueAt,
  }) async {
    final ref = _col.doc();
    final members = await _members.where(ClassMember.fClassId, isEqualTo: schoolClass.id).get();
    final notes = [
      for (final m in members.docs)
        {
          ...AssignmentNotification.createMap(
            userId: (m.data()[ClassMember.fStudentId] as String?) ?? '',
            fromId: teacherId,
            title: 'Yeni ödev: ${title.trim()}',
            body: '${schoolClass.name} · Son tarih: ${formatDay(dueAt)}',
          ),
          AssignmentNotification.fCreatedAt: FieldValue.serverTimestamp(),
        },
    ];
    var batch = _db.batch();
    batch.set(ref, {
      ...Assignment.createMap(
        classId: schoolClass.id,
        teacherId: teacherId,
        episodeId: episodeId,
        title: title,
        dueAt: dueAt,
      ),
      Assignment.fCreatedAt: FieldValue.serverTimestamp(),
    });
    var ops = 1;
    final notifications = _db.collection(Collections.notifications);
    for (final n in notes) {
      if (ops >= _batchLimit) {
        await batch.commit();
        batch = _db.batch();
        ops = 0;
      }
      batch.set(notifications.doc(), n);
      ops++;
    }
    await batch.commit();
    return ref.id;
  }

  Future<void> update(String id, {required String title, required DateTime dueAt, required String episodeId}) =>
      _col.doc(id).update(Assignment.updateMap(title: title, dueAt: dueAt, episodeId: episodeId));

  /// Ogretmenin bu bolumu kullanan odev sayisi (bolum silinmeden once bakilir).
  Future<int> countUsingEpisode({required String teacherId, required String episodeId}) async {
    final q = await _col
        .where(Assignment.fTeacherId, isEqualTo: teacherId)
        .where(Assignment.fEpisodeId, isEqualTo: episodeId)
        .get();
    return q.docs.length;
  }

  /// Odevi ve ogrenci ilerlemelerini siler. Odev EN SON: ilerlemeyi silme kurali sahipligi odev belgesinden okur.
  Future<void> delete(String id) async {
    final progress = await _progress.where(AssignmentProgress.fAssignmentId, isEqualTo: id).get();
    for (var i = 0; i < progress.docs.length; i += _batchLimit) {
      final batch = _db.batch();
      for (final d in progress.docs.skip(i).take(_batchLimit)) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
    await _col.doc(id).delete();
  }

  /// Bir odevin ogrenci ilerlemeleri: studentId -> ilerleme.
  Stream<Map<String, AssignmentProgress>> watchProgressFor(String assignmentId) => _progress
      .where(AssignmentProgress.fAssignmentId, isEqualTo: assignmentId)
      .snapshots()
      .map(
        (q) => {
          for (final d in q.docs)
            (d.data()[AssignmentProgress.fStudentId] as String? ?? ''): AssignmentProgress.fromMap(d.data()),
        },
      );

  /// Ogrencinin butun ilerlemeleri: assignmentId -> ilerleme.
  Stream<Map<String, AssignmentProgress>> watchMyProgress(String studentId) => _progress
      .where(AssignmentProgress.fStudentId, isEqualTo: studentId)
      .snapshots()
      .map(
        (q) => {
          for (final d in q.docs)
            (d.data()[AssignmentProgress.fAssignmentId] as String? ?? ''): AssignmentProgress.fromMap(d.data()),
        },
      );

  /// Sinif raporu: uyeler + odevler + her odevin ilerlemeleri (odev basina bir sorgu, kural geregi).
  Stream<ClassReport> watchClassReport({required String classId, required String teacherId}) {
    final members = _members
        .where(ClassMember.fClassId, isEqualTo: classId)
        .snapshots()
        .map(
          (q) =>
              [for (final d in q.docs) ClassMember.fromMap(d.data())]
                ..sort((a, b) => compareNames(a.studentName, b.studentName)),
        );
    final withProgress = switchMapStream(
      watchClassAssignments(classId: classId, teacherId: teacherId),
      (List<Assignment> list) =>
          combineLatestAll([for (final a in list) watchProgressFor(a.id)])
              .map((maps) => (list, {for (var i = 0; i < list.length; i++) list[i].id: maps[i]})),
    );
    return combineLatest2(members, withProgress, (m, p) => ClassReport(members: m, assignments: p.$1, progress: p.$2));
  }

  /// Ogrencinin uyesi oldugu butun siniflardaki odevler, son tarihe gore; ilerlemesiyle birlikte.
  Stream<List<StudentAssignment>> watchStudentAssignments(String studentId) {
    final memberships = _members
        .where(ClassMember.fStudentId, isEqualTo: studentId)
        .snapshots()
        .map((q) => [for (final d in q.docs) ClassMember.fromMap(d.data())]);
    final perClass = switchMapStream(
      memberships,
      (List<ClassMember> ms) => combineLatestAll([for (final m in ms) _watchForMember(m.classId)]),
    );
    return combineLatest2(perClass, watchMyProgress(studentId), (lists, progress) {
      final all = [
        for (final l in lists)
          for (final r in l.$2) StudentAssignment(assignment: r, className: l.$1, progress: progress[r.id]),
      ]..sort((a, b) => _byDue(a.assignment, b.assignment));
      return all;
    });
  }

  /// Bir sinifin odevleri + sinif adi (ogrenci icin: kural memberOf). Sinif adi bir kez okunur.
  Stream<(String, List<Assignment>)> _watchForMember(String classId) async* {
    var name = '';
    try {
      final snap = await _db.collection(Collections.classes).doc(classId).get();
      name = (snap.data()?[SchoolClass.fName] as String?) ?? '';
    } on FirebaseException {
      name = ''; // sinif adi okunamasa da odevler gorunsun
    }
    yield* _col
        .where(Assignment.fClassId, isEqualTo: classId)
        .orderBy(Assignment.fDueAt)
        .snapshots()
        .map((q) => (name, _list(q)));
  }

  /// Ogrencinin ilerlemesini yazar; kayitli yuzde ayniysa yazmaz (her acilista gereksiz yazma olmasin).
  /// Var olan belge sorguyla bulunur: olmayan belgeye get kuralda (resource.data) reddedilir.
  /// Doner: guncel yuzde.
  Future<int> syncProgress({
    required Assignment assignment,
    required String studentId,
    required int known,
    required int total,
  }) async {
    final percent = AssignmentProgress.percentOf(known, total);
    final existing = await _progress
        .where(AssignmentProgress.fStudentId, isEqualTo: studentId)
        .where(AssignmentProgress.fAssignmentId, isEqualTo: assignment.id)
        .get();
    if (existing.docs.isNotEmpty) {
      final old = AssignmentProgress.fromMap(existing.docs.first.data());
      if (old.percent == percent) return percent;
    }
    await _progress.doc(AssignmentProgress.docId(assignment.id, studentId)).set({
      ...AssignmentProgress.baseMap(
        assignmentId: assignment.id,
        classId: assignment.classId,
        studentId: studentId,
        percent: percent,
      ),
      if (percent >= 100) AssignmentProgress.fCompletedAt: FieldValue.serverTimestamp(),
      AssignmentProgress.fUpdatedAt: FieldValue.serverTimestamp(),
    });
    return percent;
  }
}
