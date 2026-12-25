import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/models/episode.dart';
import 'package:vocabtv_flutter/models/episode_draft.dart';
import 'package:vocabtv_flutter/repositories/assignment_content_repository.dart';
import 'package:vocabtv_flutter/repositories/assignment_repository.dart';
import 'package:vocabtv_flutter/repositories/class_repository.dart';
import 'package:vocabtv_flutter/repositories/invite_code_repository.dart';
import 'package:vocabtv_flutter/repositories/library_repository.dart';
import 'package:vocabtv_flutter/repositories/stats_repository.dart';
import 'package:vocabtv_flutter/repositories/word_pack_repository.dart';
import 'package:vocabtv_flutter/repositories/word_repository.dart';

import 'helpers.dart';

void classAndStudyTests() {
  test('ogrenci: 700 kelimelik bolum ekler, kelime calisir, bolumu siler', () async {
    final library = LibraryRepository(db);
    final words = WordRepository(db);
    final uid = await signInAs('ogrenci');
    final showId = await library.createShow(uid: uid, title: 'Fener Adası', kind: 'series');
    // 499 + 201: birden cok toplu yazma; kuralin getAfter denetimi ikinci parcada da gecmeli.
    final draft = EpisodeDraft(
        sentenceCount: 10, tokenCount: 900, words: [for (var i = 0; i < 700; i++) DraftWord('word$i', 1, 'B1')]);
    final id = await library.saveEpisode(uid: uid, showId: showId, title: 'Bölüm 1', season: 1, draft: draft);
    expect(await library.watchEpisodeWords(id).first, hasLength(700));

    final day = DateTime.now();
    final before = await StatsRepository(db).watchToday(uid, now: day).first;
    await words.saveWord(uid, 'word1', translation: 'bir', episodeId: id, now: day);
    final card = (await words.loadSaved(uid)).firstWhere((w) => w.lemma == 'word1');
    expect((await words.answer(card, 3, now: day)).reps, greaterThanOrEqualTo(0));
    final after = await StatsRepository(db).watchToday(uid, now: day).first;
    expect((after.reviews - before.reviews, after.newWords - before.newWords), (1, 1));
    expect(await StatsRepository(db).watchRange(uid, 7, now: day).first, hasLength(7));

    await words.markKnown(uid, 'word1');
    await words.markKnown(uid, 'word1'); // ikinci kez: kural guncellemeyi reddeder, istemci yazmamali
    await words.unmarkKnown(uid, 'word1');
    await words.deleteSaved(uid, 'word1');

    await library.saveProgress(
        EpisodeProgress(userId: uid, episodeId: id, knownCount: 1, totalCount: 700, done: false));
    expect((await library.watchLibrary(uid).first).single.progress!.knownCount, 1);

    await signInAs('ogretmen');
    await expectDenied(() => words.loadSaved(uid));
    await expectDenied(() => library.deleteEpisode(id));

    await signInAs('ogrenci');
    await library.deleteEpisode(id, progressOf: uid);
    expect(await library.watchLibrary(uid).first, isEmpty);
    expect((await library.watchProgress(uid).first).where((p) => p.episodeId == id), isEmpty);
    await db.collection(Collections.shows).doc(showId).delete();
  });

  test('sinif: kod, katilma, paket odevi, ilerleme, rapor, silme', () async {
    final classes = ClassRepository(db);
    final assignments = AssignmentRepository(db);
    final packs = WordPackRepository(db);
    final student = await signInAs('ogrenci');
    await expectDenied(() => classes.create(name: 'Sahte', teacherId: student));

    final teacher = await signInAs('ogretmen');
    final made = await classes.create(name: '9-A', teacherId: teacher);
    final classId = made.classId;
    final code = await classes.codes.renewClassCode(classId: classId, ownerId: teacher, label: '9-A');
    expect(code, isNot(made.code));

    await signInAs('ogrenci');
    await expectLater(classes.codes.lookupClassCode(made.code!), throwsA(JoinFailure.notFound));
    await classes.codes.joinClass(code: code, studentId: student, studentName: 'Deneme Öğrenci');
    await expectLater(classes.codes.joinClass(code: code, studentId: student, studentName: 'Deneme Öğrenci'),
        throwsA(JoinFailure.alreadyMember));

    await signInAs('ogretmen');
    final pack = await packs.create(
        title: 'Deniz', level: 'B1', ownerId: teacher, lemmas: ['storm', 'wave', 'boat', 'island', 'harbor']);
    final episodeId = await packs.ensurePackEpisode(pack, teacher);
    expect(await packs.ensurePackEpisode(pack, teacher), episodeId);
    expect(await LibraryRepository(db).watchLibrary(teacher, withProgress: false).first, isEmpty);
    final cls = (await classes.teacherClasses(teacher)).firstWhere((c) => c.id == classId);
    final aid = await assignments.create(
        schoolClass: cls,
        teacherId: teacher,
        episodeId: episodeId,
        title: 'Deniz kelimeleri',
        dueAt: DateTime.now().add(const Duration(days: 3)));

    await signInAs('ogrenci');
    final mine = (await assignments.watchStudentAssignments(student).first).single;
    expect((mine.className, mine.assignment.title), ('9-A', 'Deniz kelimeleri'));
    await WordRepository(db).markKnown(student, 'storm');
    final w = await AssignmentContentRepository(db).watchAssignmentWords(mine.assignment, student).first;
    expect((w.knownCount, w.total), (1, 5));
    await assignments.syncProgress(assignment: mine.assignment, studentId: student, known: 1, total: 5);
    await assignments.syncProgress(assignment: mine.assignment, studentId: student, known: 2, total: 5);
    await expectDenied(() => assignments.watchClassReport(classId: classId, teacherId: student).first);
    await WordRepository(db).unmarkKnown(student, 'storm');

    await signInAs('ogretmen');
    final report = await assignments.watchClassReport(classId: classId, teacherId: teacher).first;
    expect(report.members.single.studentName, 'Deneme Öğrenci');
    expect(report.progress[aid]![student]!.percent, 40);

    await classes.delete(classId: classId, teacherId: teacher);
    expect((await classes.teacherClasses(teacher)).where((c) => c.id == classId), isEmpty);
    await signInAs('ogrenci');
    expect(await assignments.watchMyProgress(student).first, isEmpty);
    expect(await assignments.watchStudentAssignments(student).first, isEmpty);
  });
}
