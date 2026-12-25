import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/models/assignment.dart';
import 'package:vocabtv_flutter/models/assignment_content.dart';
import 'package:vocabtv_flutter/models/invite_code.dart';
import 'package:vocabtv_flutter/models/school_class.dart';
import 'package:vocabtv_flutter/repositories/assignment_content_repository.dart';
import 'package:vocabtv_flutter/repositories/assignment_repository.dart';
import 'package:vocabtv_flutter/repositories/class_repository.dart';
import 'package:vocabtv_flutter/repositories/invite_code_repository.dart';
import 'package:vocabtv_flutter/repositories/word_pack_repository.dart';

import 'class_test_data.dart';

/// Sirayla verilen kodlari donen uretec: cakisma senaryosu icin.
String Function() _codes(List<String> list) {
  var i = 0;
  return () => list[i++ % list.length];
}

void main() {
  late FakeFirebaseFirestore db;

  setUp(() {
    db = FakeFirebaseFirestore();
  });

  group('sinif CRUD', () {
    test('olusturma sinifi ve sinifin katilma kodunu yazar', () async {
      final r = await ClassRepository(db).create(name: ' 9-A ', teacherId: 't1');
      final cls = (await db.collection(Collections.classes).doc(r.classId).get()).data()!;
      expect(cls[SchoolClass.fName], '9-A');
      expect(cls[SchoolClass.fTeacherId], 't1');
      final code = (await db.collection(Collections.inviteCodes).doc(r.code).get()).data()!;
      expect(code[InviteCode.fType], 'class');
      expect(code[InviteCode.fTargetId], r.classId);
      expect(code[InviteCode.fOwnerId], 't1');
      expect(code[InviteCode.fLabel], '9-A');
    });

    test('ogretmenin siniflari ada gore, baskasinin sinifi yok', () async {
      await seedClass(db, id: 'c2', name: 'b sınıfı');
      await seedClass(db, id: 'c1', name: 'A sınıfı');
      await seedClass(db, id: 'c3', name: 'Başkası', teacherId: 't2');
      final list = await ClassRepository(db).watchTeacherClasses('t1').first;
      expect(list.map((c) => c.id), ['c1', 'c2']);
    });

    test('ad degistirme yalnizca adi degistirir', () async {
      await seedClass(db);
      await ClassRepository(db).rename('c1', ' 9-B ');
      final c = (await db.collection(Collections.classes).doc('c1').get()).data()!;
      expect(c, {SchoolClass.fName: '9-B', SchoolClass.fTeacherId: 't1'});
    });

    test('silme uyelikleri, odevleri ve kodlari da siler; baska sinifa dokunmaz', () async {
      await seedClass(db);
      await seedClass(db, id: 'c2', name: 'Diğer');
      await seedMember(db, classId: 'c1', studentId: 's1');
      await seedMember(db, classId: 'c2', studentId: 's1');
      await seedAssignment(db, id: 'a1', classId: 'c1');
      await seedAssignment(db, id: 'a2', classId: 'c2');
      await seedCode(db, code: 'ABC234', classId: 'c1');
      await seedCode(db, code: 'XYZ789', classId: 'c2');
      await seedProgress(db, assignmentId: 'a1', classId: 'c1', studentId: 's1', percent: 40);

      await ClassRepository(db).delete(classId: 'c1', teacherId: 't1');

      Future<bool> has(String c, String id) async => (await db.collection(c).doc(id).get()).exists;
      expect(await has(Collections.classes, 'c1'), isFalse);
      expect(await has(Collections.classMembers, 'c1_s1'), isFalse);
      expect(await has(Collections.assignments, 'a1'), isFalse);
      expect(await has(Collections.inviteCodes, 'ABC234'), isFalse);
      expect(await has(Collections.classes, 'c2'), isTrue);
      expect(await has(Collections.classMembers, 'c2_s1'), isTrue);
      expect(await has(Collections.assignments, 'a2'), isTrue);
      expect(await has(Collections.inviteCodes, 'XYZ789'), isTrue);
      // Kural: ilerlemeyi yalnizca admin siler; kayit kalir.
      expect(await has(Collections.assignmentProgress, 'a1_s1'), isTrue);
    });

    test('ogrenciyi siniftan cikarma uyeligi siler', () async {
      await seedMember(db, classId: 'c1', studentId: 's1');
      await ClassRepository(db).removeMember(classId: 'c1', studentId: 's1');
      expect((await db.collection(Collections.classMembers).doc('c1_s1').get()).exists, isFalse);
    });

    test('ozet: ogrenci sayilari', () async {
      await seedClass(db);
      await seedMember(db, classId: 'c1', studentId: 's1');
      await seedMember(db, classId: 'c1', studentId: 's2');
      final s = await ClassRepository(db).watchTeacherSummaries('t1').first;
      expect(s.single.studentCount, 2);
    });
  });

  group('kod uretme', () {
    test('var olan kod cakisirsa yeni kodla dener, eskisinin ustune yazmaz', () async {
      await seedCode(db, code: 'ABC234', classId: 'baska', ownerId: 't2', label: 'Başka');
      final repo = InviteCodeRepository(db, generator: _codes(['ABC234', 'XYZ789']));
      final code = await repo.createClassCode(classId: 'c1', ownerId: 't1', label: '9-A');
      expect(code, 'XYZ789');
      final old = (await db.collection(Collections.inviteCodes).doc('ABC234').get()).data()!;
      expect(old[InviteCode.fOwnerId], 't2');
    });

    test('hep cakisirsa CodeGenerationFailure', () async {
      await seedCode(db, code: 'ABC234', classId: 'baska');
      final repo = InviteCodeRepository(db, generator: _codes(['ABC234']), maxTries: 3);
      expect(
        () => repo.createClassCode(classId: 'c1', ownerId: 't1', label: '9-A'),
        throwsA(isA<CodeGenerationFailure>()),
      );
    });

    test('yenile: yeni kod olusur, eski silinir; kapat: kod kalmaz', () async {
      await seedCode(db, code: 'ABC234', classId: 'c1');
      final repo = InviteCodeRepository(db, generator: _codes(['XYZ789']));
      final code = await repo.renewClassCode(classId: 'c1', ownerId: 't1', label: '9-A');
      expect(code, 'XYZ789');
      expect((await db.collection(Collections.inviteCodes).doc('ABC234').get()).exists, isFalse);
      await repo.closeClassCodes(classId: 'c1', ownerId: 't1');
      expect(await repo.watchClassCodes(ownerId: 't1', classId: 'c1').first, isEmpty);
    });
  });

  group('kodla katilma', () {
    late InviteCodeRepository repo;

    setUp(() async {
      repo = InviteCodeRepository(db);
      await seedClass(db);
      await seedCode(db, code: 'ABC234', classId: 'c1');
      await db.collection(Collections.inviteCodes).doc('VEL234').set({
        'type': 'observer',
        'targetId': 's9',
        'ownerId': 's9',
        'label': 'Öğrenci',
      });
    });

    test('gecerli kod: onizleme sinif adini verir, katilma {classId}_{uid} belgesini yazar', () async {
      final preview = await repo.lookupClassCode('abc 234');
      expect(preview.label, '9-A');
      await repo.joinClass(code: 'ABC234', studentId: 's1', studentName: 'Ayşe');
      final m = (await db.collection(Collections.classMembers).doc('c1_s1').get()).data()!;
      expect(m['classId'], 'c1');
      expect(m['studentId'], 's1');
      expect(m['studentName'], 'Ayşe');
      expect(m['code'], 'ABC234');
    });

    test('hatali, bicimsiz, veli kodu ve kapali kod anlasilir mesajla reddedilir', () async {
      await expectLater(repo.lookupClassCode('ZZZ999'), throwsA(JoinFailure.notFound));
      await expectLater(repo.lookupClassCode('AB'), throwsA(JoinFailure.malformed));
      await expectLater(repo.lookupClassCode('VEL234'), throwsA(JoinFailure.notClassCode));
      await repo.closeClassCodes(classId: 'c1', ownerId: 't1');
      await expectLater(
        repo.joinClass(code: 'ABC234', studentId: 's1', studentName: 'Ayşe'),
        throwsA(JoinFailure.notFound),
      );
      expect((await db.collection(Collections.classMembers).get()).docs, isEmpty);
    });

    test('ayni sinifa ikinci kez katilinamaz', () async {
      await repo.joinClass(code: 'ABC234', studentId: 's1', studentName: 'Ayşe');
      await expectLater(
        repo.joinClass(code: 'ABC234', studentId: 's1', studentName: 'Ayşe'),
        throwsA(JoinFailure.alreadyMember),
      );
    });
  });

  group('odev ve bildirim', () {
    test('odev olusturunca yalnizca o sinifin ogrencilerine bildirim gider', () async {
      await seedMember(db, classId: 'c1', studentId: 's1');
      await seedMember(db, classId: 'c1', studentId: 's2');
      await seedMember(db, classId: 'c2', studentId: 's3');
      final id = await AssignmentRepository(db).create(
        schoolClass: const SchoolClass(id: 'c1', name: '9-A', teacherId: 't1'),
        teacherId: 't1',
        episodeId: 'e1',
        title: 'Deniz kelimeleri',
        dueAt: DateTime(2027, 1, 10),
      );
      final a = (await db.collection(Collections.assignments).doc(id).get()).data()!;
      expect(a[Assignment.fClassId], 'c1');
      expect((a[Assignment.fDueAt] as Timestamp).toDate(), DateTime(2027, 1, 10, 23, 59));
      final notes = (await db.collection(Collections.notifications).get()).docs.map((d) => d.data()).toList();
      expect(notes.map((n) => n['userId']).toSet(), {'s1', 's2'});
      for (final n in notes) {
        expect(n['fromId'], 't1');
        expect(n['type'], 'assignment');
        expect(n['read'], false);
        expect(n['title'], 'Yeni ödev: Deniz kelimeleri');
        expect(n['body'], '9-A · Son tarih: 10.01.2027');
      }
    });

    test('guncelleme ve silme', () async {
      await seedAssignment(db, id: 'a1');
      final repo = AssignmentRepository(db);
      await repo.update('a1', title: 'Yeni', dueAt: DateTime(2027, 2, 1), episodeId: 'e2');
      final a = (await repo.get('a1'))!;
      expect(a.title, 'Yeni');
      expect(a.episodeId, 'e2');
      await repo.delete('a1');
      expect(await repo.get('a1'), isNull);
    });
  });

  group('ilerleme', () {
    const a = Assignment(id: 'a1', classId: 'c1', teacherId: 't1', episodeId: 'e1', title: 'x', dueAt: null);

    test('syncProgress yuzdeyi asagi yuvarlar, %100de completedAt yazar', () async {
      final repo = AssignmentRepository(db);
      expect(await repo.syncProgress(assignment: a, studentId: 's1', known: 2, total: 3), 66);
      var doc = (await db.collection(Collections.assignmentProgress).doc('a1_s1').get()).data()!;
      expect(doc['percent'], 66);
      expect(doc['classId'], 'c1');
      expect(doc.containsKey('completedAt'), isFalse);
      await repo.syncProgress(assignment: a, studentId: 's1', known: 3, total: 3);
      doc = (await db.collection(Collections.assignmentProgress).doc('a1_s1').get()).data()!;
      expect(doc['percent'], 100);
      expect(doc['completedAt'], isNotNull);
    });

    test('yuzde degismediyse yazmaz', () async {
      final repo = AssignmentRepository(db);
      await repo.syncProgress(assignment: a, studentId: 's1', known: 1, total: 2);
      // Isaret alani: belge yeniden yazilsaydi (set) silinirdi.
      await db.collection(Collections.assignmentProgress).doc('a1_s1').update({'isaret': true});
      await repo.syncProgress(assignment: a, studentId: 's1', known: 2, total: 4);
      final doc = (await db.collection(Collections.assignmentProgress).doc('a1_s1').get()).data()!;
      expect(doc['isaret'], true);
    });

    test('ogrencinin odevleri: butun siniflar, son tarihe gore, sinif adi ve yuzdeyle', () async {
      await seedClass(db, id: 'c1', name: '9-A');
      await seedClass(db, id: 'c2', name: '10-B', teacherId: 't2');
      await seedMember(db, classId: 'c1', studentId: 's1');
      await seedMember(db, classId: 'c2', studentId: 's1');
      await seedAssignment(db, id: 'a1', classId: 'c1', title: 'Geç', due: DateTime(2027, 3, 1));
      await seedAssignment(db, id: 'a2', classId: 'c2', teacherId: 't2', title: 'Erken', due: DateTime(2027, 1, 1));
      await seedAssignment(db, id: 'a3', classId: 'c9', title: 'Üye değil', due: DateTime(2027, 1, 2));
      await seedProgress(db, assignmentId: 'a1', classId: 'c1', studentId: 's1', percent: 30);
      final list = await AssignmentRepository(db).watchStudentAssignments('s1').first;
      expect(list.map((s) => s.assignment.title), ['Erken', 'Geç']);
      expect(list.map((s) => s.className), ['10-B', '9-A']);
      expect(list.map((s) => s.percent), [0, 30]);
    });

    test('uyeligi olmayan ogrencinin listesi bos', () async {
      expect(await AssignmentRepository(db).watchStudentAssignments('s1').first, isEmpty);
    });

    test('sinif raporu: ogrenci x odev, gecikme ve ortalama', () async {
      await seedMember(db, classId: 'c1', studentId: 's1', name: 'Ayşe');
      await seedMember(db, classId: 'c1', studentId: 's2', name: 'Can');
      await seedAssignment(db, id: 'a1', due: DateTime(2020, 1, 1)); // gecmis
      await seedAssignment(db, id: 'a2', due: DateTime(2099, 1, 1));
      await seedProgress(db, assignmentId: 'a1', classId: 'c1', studentId: 's1', percent: 100);
      await seedProgress(db, assignmentId: 'a2', classId: 'c1', studentId: 's1', percent: 50);
      await seedProgress(db, assignmentId: 'a1', classId: 'c1', studentId: 's2', percent: 20);
      final r = await AssignmentRepository(db).watchClassReport(classId: 'c1', teacherId: 't1').first;
      final now = DateTime(2026, 12, 25);
      expect(r.members.map((m) => m.studentName), ['Ayşe', 'Can']);
      expect(r.assignments.map((a) => a.id), ['a1', 'a2']);
      expect(r.percentFor('a2', 's1'), 50);
      expect(r.averageFor('s1'), 75);
      expect(r.isLate(r.assignments.first, 's1', now), isFalse);
      expect(r.isLate(r.assignments.first, 's2', now), isTrue);
      expect(r.lateCount('s2', now), 1);
    });
  });

  group('kelime paketi -> bolum', () {
    test('paket bolume donusur, ikinci kez yeniden yazilmaz', () async {
      final repo = WordPackRepository(db);
      final pack = await repo.create(title: 'Deniz', level: 'B1', ownerId: 't1', lemmas: ['storm', 'wave', 'tide']);
      final id = await repo.ensurePackEpisode(pack, 't1');
      expect(id, ContentEpisode.packEpisodeId(pack.id, 't1'));
      final ep = (await db.collection(Collections.episodes).doc(id).get()).data()!;
      expect(ep['ownerId'], 't1');
      expect(ep['showId'], 'packs_t1');
      expect(ep['uniqueLemmas'], 3);
      expect((await db.collection(Collections.shows).doc('packs_t1').get()).exists, isTrue);
      final words = await AssignmentContentRepository(db).watchEpisodeLemmas(id).first;
      expect(words, ['storm', 'tide', 'wave']);
      expect(await repo.ensurePackEpisode(pack, 't1'), id);
      expect((await db.collection(Collections.episodes).get()).docs.length, 1);
    });

    test('odev kelimeleri ve bilinenler', () async {
      await seedEpisodeWords(db, 'e1', ['storm', 'wave']);
      await seedKnown(db, 's1', ['storm', 'apple']);
      await seedKnown(db, 's2', ['wave']);
      const a = Assignment(id: 'a1', classId: 'c1', teacherId: 't1', episodeId: 'e1', title: 'x', dueAt: null);
      final w = await AssignmentContentRepository(db).watchAssignmentWords(a, 's1').first;
      expect(w.episodeTitle, 'Bölüm 1');
      expect(w.lemmas, ['storm', 'wave']);
      expect(w.knownCount, 1);
      expect(w.total, 2);
    });
  });
}
