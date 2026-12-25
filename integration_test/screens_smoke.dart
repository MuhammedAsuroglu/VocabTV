import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vocabtv_flutter/app.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/models/episode_draft.dart';
import 'package:vocabtv_flutter/repositories/assignment_repository.dart';
import 'package:vocabtv_flutter/repositories/class_repository.dart';
import 'package:vocabtv_flutter/repositories/firebase_auth_repository.dart';
import 'package:vocabtv_flutter/repositories/library_repository.dart';
import 'package:vocabtv_flutter/repositories/observer_link_repository.dart';
import 'package:vocabtv_flutter/router/paths.dart';
import 'package:vocabtv_flutter/router/routes_admin.dart';
import 'package:vocabtv_flutter/router/routes_observer.dart';
import 'package:vocabtv_flutter/router/routes_student.dart';
import 'package:vocabtv_flutter/router/routes_teacher.dart';
import 'package:vocabtv_flutter/services/app_services.dart';
import 'package:vocabtv_flutter/widgets/state_views.dart';

import 'helpers.dart';

/// Butun ekranlar gercek uygulamayla, gercek kurallarla acilir: hata gorunumu cikmamali. Birim testlerinin gormedigi
/// 'kural bu ekranin sorgusunu reddediyor' hatalarini yakalar. Once BOS (yeni kullanici), sonra dolu veriyle.
void screenSmokeTests() {
  Future<void> openAll(WidgetTester tester, String role, List<String> paths) async {
    await signInAs(role);
    await tester.pumpWidget(VocabTvApp(
        key: UniqueKey(), services: AppServices(db: db, auth: FirebaseAuthRepository(FirebaseAuth.instance, db))));

    Future<void> settle(String where) async {
      // Sabit bekleme yerine kosul: veri gelince devam, en cok ~10 sn. Son iki kare ust uste sakin olmali.
      var calm = 0;
      for (var i = 0; i < 100 && calm < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final busy = find.byType(LoadingView).evaluate().isNotEmpty || find.byType(Navigator).evaluate().isEmpty;
        calm = busy ? 0 : calm + 1;
      }
      expect(calm, 5, reason: '$role $where: yuklenmesi bitmedi');
      expect(find.byType(ErrorView), findsNothing, reason: '$role $where: hata gorunumu');
      expect(tester.takeException(), isNull, reason: '$role $where');
    }

    await settle('acilis');
    for (final path in paths) {
      final router = GoRouter.of(tester.element(find.byType(Navigator).first));
      router.go(path);
      await settle(path);
      expect(router.routerDelegate.currentConfiguration.uri.path, Uri.parse(path).path, reason: '$role $path: yonlendirildi');
    }
    await tester.pumpWidget(const SizedBox());
  }

  const common = [Routes.notifications, Routes.profile, Routes.settings, Routes.about];
  const studentPaths = [
    StudentPaths.home, StudentPaths.library, StudentPaths.review, StudentPaths.words, StudentPaths.assignments, //
    StudentPaths.stats, StudentPaths.join, Routes.episodeNew, '/words/storm',
  ];
  const teacherPaths = [
    TeacherPaths.home, TeacherPaths.classes, TeacherPaths.episodes, TeacherPaths.classEdit, //
    TeacherPaths.assignmentEdit, Routes.episodeNew,
  ];

  testWidgets('bos hesap: ogrenci', (t) => openAll(t, 'ogrenci', [...studentPaths, ...common]));
  testWidgets('bos hesap: ogretmen', (t) => openAll(t, 'ogretmen', [...teacherPaths, ...common]));
  testWidgets('bos hesap: veli', (t) => openAll(t, 'veli', [ObserverPaths.home, ObserverPaths.link, ...common]));
  testWidgets(
      'admin',
      (t) => openAll(t, 'admin',
          [AdminPaths.home, AdminPaths.users, AdminPaths.roles, AdminPaths.lexicon, AdminPaths.audit, ...common]));

  testWidgets('dolu veri: bolum, sinif, odev, rapor, veli ilerleme ekranlari', (t) async {
    final library = LibraryRepository(db);
    final classes = ClassRepository(db);
    final links = ObserverLinkRepository(db);
    const draft = EpisodeDraft(
        sentenceCount: 3, tokenCount: 12, words: [DraftWord('storm', 2, 'B1'), DraftWord('lighthouse', 1, 'B2')]);

    final observer = await signInAs('veli');
    final teacher = await signInAs('ogretmen');
    final show = await library.createShow(uid: teacher, title: 'Fener Adası', kind: 'series');
    final episode = await library.saveEpisode(uid: teacher, showId: show, title: 'Bölüm 1', draft: draft);
    final made = await classes.create(name: '10-B', teacherId: teacher);
    final uid = await signInAs('ogrenci');
    await classes.codes.joinClass(code: made.code!, studentId: uid, studentName: 'Deneme Öğrenci');
    final invite = await links.createInvite(studentId: uid, studentName: 'Deneme Öğrenci');
    await signInAs('ogretmen');
    final cls = (await classes.teacherClasses(teacher)).firstWhere((c) => c.id == made.classId);
    final aid = await AssignmentRepository(db).create(
        schoolClass: cls,
        teacherId: teacher,
        episodeId: episode,
        title: 'Fener',
        dueAt: DateTime.now().add(const Duration(days: 2)));
    await signInAs('veli');
    await links.link(observerId: observer, invite: (await links.findInvite(invite))!);

    await openAll(t, 'ogrenci', [...studentPaths, studentAssignmentPath(aid), Routes.episode(episode), ...common]);
    await openAll(t, 'ogretmen', [
      ...teacherPaths,
      TeacherPaths.classDetail(cls.id),
      TeacherPaths.classReport(cls.id),
      '${TeacherPaths.classEdit}?id=${cls.id}',
      '${TeacherPaths.assignmentEdit}?id=$aid',
      Routes.episode(episode),
      '/words/storm',
    ]);
    await openAll(t, 'veli', [ObserverPaths.home, ObserverPaths.student(uid)]);

    await signInAs('ogrenci');
    await links.unlink((await links.watchForStudent(uid).first).single);
    await signInAs('ogretmen');
    await classes.delete(classId: cls.id, teacherId: teacher);
    await library.deleteEpisode(episode);
    await db.collection(Collections.shows).doc(show).delete();
  });
}
