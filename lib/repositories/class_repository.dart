import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/assignment.dart';
import '../models/class_member.dart';
import '../models/class_model_utils.dart';
import '../models/invite_code.dart';
import '../models/school_class.dart';
import 'assignment_repository.dart';
import 'class_stream_utils.dart';
import 'invite_code_repository.dart';

/// `classes` ve `class_members`. Desen UserRepository ile ayni (docs/03 'Modul sozlesmesi').
/// Sorgu notlari: kurallar sorguyu 'her sonuc icin izin kanitlanabilir mi' diye denetler. Bu yuzden
/// ogretmen sorgulari teacherId/ownerId == uid ya da classId == (kendi sinifi) icerir.
class ClassRepository {
  ClassRepository(this._db, {InviteCodeRepository? codes}) : codes = codes ?? InviteCodeRepository(_db);

  final FirebaseFirestore _db;
  final InviteCodeRepository codes;

  /// Firestore toplu yazma siniri 500; pay birakildi.
  static const _batchLimit = 450;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(Collections.classes);
  CollectionReference<Map<String, dynamic>> get _members => _db.collection(Collections.classMembers);

  Stream<List<SchoolClass>> watchTeacherClasses(String teacherId) => _col
      .where(SchoolClass.fTeacherId, isEqualTo: teacherId)
      .snapshots()
      .map(
        (q) =>
            [for (final d in q.docs) SchoolClass.fromMap(d.id, d.data())]..sort((a, b) => compareNames(a.name, b.name)),
      );

  /// Tek seferlik okuma. watch...first KULLANILMAZ: ilk olay telefondaki onbellekten gelebilir ve eksiktir
  /// (yalniz detayina girilmis sinif listelenirdi). get() once sunucuya sorar, cevrimdisiysa onbellege duser.
  Future<List<SchoolClass>> teacherClasses(String teacherId) async {
    final q = await _col.where(SchoolClass.fTeacherId, isEqualTo: teacherId).get();
    return [for (final d in q.docs) SchoolClass.fromMap(d.id, d.data())]..sort((a, b) => compareNames(a.name, b.name));
  }

  /// Ogretmen ana sayfasi: siniflar + ogrenci sayilari.
  Stream<List<ClassSummary>> watchTeacherSummaries(String teacherId) =>
      switchMapStream(watchTeacherClasses(teacherId), (List<SchoolClass> classes) {
        return combineLatestAll([for (final c in classes) watchMembers(c.id).map((m) => ClassSummary(c, m.length))]);
      });

  Future<SchoolClass?> get(String id) async {
    final snap = await _col.doc(id).get();
    final data = snap.data();
    return data == null ? null : SchoolClass.fromMap(id, data);
  }

  Stream<SchoolClass?> watch(String id) =>
      _col.doc(id).snapshots().map((s) => s.data() == null ? null : SchoolClass.fromMap(id, s.data()!));

  /// Sinifi olusturur, sonra katilma kodunu uretir. Sira onemli: kod kurali teachesClass(targetId) ile sinifin
  /// VAR oldugunu get ile denetler (ayni toplu yazmada olsaydi sinif henuz yok sayilirdi).
  /// Doner: (classId, kod). Kod uretilemezse sinif yine kalir; kod detay ekranindan yeniden olusturulur.
  Future<({String classId, String? code})> create({required String name, required String teacherId}) async {
    final ref = await _col.add({
      ...SchoolClass.createMap(name: name, teacherId: teacherId),
      SchoolClass.fCreatedAt: FieldValue.serverTimestamp(),
    });
    String? code;
    try {
      code = await codes.createClassCode(classId: ref.id, ownerId: teacherId, label: name);
    } on CodeGenerationFailure {
      code = null;
    }
    return (classId: ref.id, code: code);
  }

  Future<void> rename(String id, String name) => _col.doc(id).update(SchoolClass.renameMap(name));

  /// Sinifi ve bagli kayitlarini siler (Cloud Functions yok: istemcide WriteBatch, docs/04 'Veri butunlugu').
  /// Silinenler: odevler ve ilerlemeleri, uyelikler, katilma kodlari, sinif.
  /// Sinif en son silinir: uyelik/odev kurallari sinifin sahibini get(classes/..) ile denetler.
  Future<void> delete({required String classId, required String teacherId}) async {
    final refs = <DocumentReference<Map<String, dynamic>>>[];
    final members = await _members.where(ClassMember.fClassId, isEqualTo: classId).get();
    refs.addAll(members.docs.map((d) => d.reference));
    final assignments = await _db
        .collection(Collections.assignments)
        .where(Assignment.fTeacherId, isEqualTo: teacherId)
        .where(Assignment.fClassId, isEqualTo: classId)
        .get();
    final assignmentRepo = AssignmentRepository(_db);
    for (final d in assignments.docs) {
      await assignmentRepo.delete(d.id);
    }
    final codeDocs = await _db
        .collection(Collections.inviteCodes)
        .where(InviteCode.fOwnerId, isEqualTo: teacherId)
        .where(InviteCode.fTargetId, isEqualTo: classId)
        .get();
    refs.addAll(codeDocs.docs.map((d) => d.reference));

    // Sinif son toplu yazmanin icinde: once baglilar, en son sinif.
    for (var i = 0; i < refs.length; i += _batchLimit) {
      final chunk = refs.skip(i).take(_batchLimit).toList();
      final isLast = i + _batchLimit >= refs.length;
      final batch = _db.batch();
      for (final r in chunk) {
        batch.delete(r);
      }
      if (isLast) batch.delete(_col.doc(classId));
      await batch.commit();
    }
    if (refs.isEmpty) await _col.doc(classId).delete();
  }

  /// Sinifin ogrencileri, ada gore sirali. Ogretmen icin kural teachesClass(classId) ile izin verir.
  Stream<List<ClassMember>> watchMembers(String classId) => _members
      .where(ClassMember.fClassId, isEqualTo: classId)
      .snapshots()
      .map(
        (q) =>
            [for (final d in q.docs) ClassMember.fromMap(d.data())]
              ..sort((a, b) => compareNames(a.studentName, b.studentName)),
      );

  /// Ogrenciyi siniftan cikarir. Ilerleme kayitlari kalir (kural: yalnizca admin siler).
  Future<void> removeMember({required String classId, required String studentId}) =>
      _members.doc(ClassMember.docId(classId, studentId)).delete();

  /// Ogrencinin uyelikleri (kural: studentId == uid).
  Stream<List<ClassMember>> watchMyMemberships(String studentId) => _members
      .where(ClassMember.fStudentId, isEqualTo: studentId)
      .snapshots()
      .map((q) => [for (final d in q.docs) ClassMember.fromMap(d.data())]);
}
