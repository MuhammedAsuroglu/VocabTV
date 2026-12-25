import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/router/routes_student.dart';
import 'package:vocabtv_flutter/router/routes_teacher.dart';

import '../helpers/pump_app.dart';
import 'class_test_data.dart';

// Ekran testleri: her ekranin bos ve dolu durumu, ana akislar (sinif olustur/sil, odev ver, kodla katil),
// rol korumasi ve 360/1000 px'te tasma olmamasi. pumpApp kullanicilari: teacher-1, student-1.

const _t = 'teacher-1';
const _s = 'student-1';

Future<FakeFirebaseFirestore> _teacherData() async {
  final db = FakeFirebaseFirestore();
  await seedClass(db, id: 'c1', name: '9-A', teacherId: _t);
  await seedMember(db, classId: 'c1', studentId: _s, name: 'Ayşe Yılmaz');
  await seedMember(db, classId: 'c1', studentId: 's2', name: 'Can Demir');
  await seedCode(db, code: 'ABC234', classId: 'c1', ownerId: _t);
  return db;
}

void main() {
  group('ogretmen ana sayfa (15)', () {
    testWidgets('bos: selam + sinif olustur cagrisi', (tester) async {
      await pumpApp(tester, role: AppRole.teacher);
      expect(find.text('Merhaba, ${testUser(AppRole.teacher).displayName}'), findsOneWidget);
      expect(find.textContaining('Henüz sınıfın yok'), findsOneWidget);
      expect(find.textContaining('Henüz ödev vermedin'), findsOneWidget);
    });

    testWidgets('dolu: sinif karti ogrenci ve aktif odev sayisiyla, son odevler', (tester) async {
      final db = await _teacherData();
      await seedAssignment(db, id: 'a1', classId: 'c1', teacherId: _t, title: 'Deniz kelimeleri');
      await pumpApp(tester, role: AppRole.teacher, db: db);
      expect(find.text('9-A'), findsOneWidget);
      expect(find.text('2 öğrenci · 1 aktif ödev'), findsOneWidget);
      expect(find.text('Deniz kelimeleri'), findsOneWidget);
    });

    testWidgets('1000 px: ana sayfa, sinif detayi ve kod sekmesi tasmaz', (tester) async {
      final db = await _teacherData();
      await seedAssignment(db, id: 'a1', classId: 'c1', teacherId: _t, title: 'Deniz kelimeleri');
      final app = await pumpApp(tester, role: AppRole.teacher, db: db, size: kTabletSize);
      expect(find.text('2 öğrenci · 1 aktif ödev'), findsOneWidget);
      await app.push(TeacherPaths.classDetail('c1'));
      await tester.tap(find.text('Kod'));
      await tester.pumpAndSettle();
      expect(find.text('ABC234'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('siniflar sekmesi ve sinif formu (16)', () {
    testWidgets('bos liste ve dolu liste', (tester) async {
      final app = await pumpApp(tester, role: AppRole.teacher, location: TeacherPaths.classes);
      expect(find.textContaining('Henüz sınıfın yok'), findsOneWidget);
      await seedClass(app.db, id: 'c5', name: '11-C', teacherId: _t);
      await tester.pumpAndSettle();
      expect(find.text('11-C'), findsOneWidget);
      expect(find.text('0 öğrenci'), findsOneWidget);
    });

    testWidgets('sinif olustur: kayit + kod, detay sayfasina gecer', (tester) async {
      final app = await pumpApp(tester, role: AppRole.teacher, location: TeacherPaths.classes);
      await tester.tap(find.text('Sınıf oluştur'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sınıfı oluştur'));
      await tester.pumpAndSettle();
      expect(find.text('Sınıf adını yaz.'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('class-name')), '12-D');
      await tester.tap(find.text('Sınıfı oluştur'));
      await tester.pumpAndSettle();
      final classes = await app.db.collection(Collections.classes).get();
      expect(classes.docs.single.data()['name'], '12-D');
      final id = classes.docs.single.id;
      final codes = await app.db.collection(Collections.inviteCodes).where('targetId', isEqualTo: id).get();
      expect(codes.docs, hasLength(1));
      expect(app.router.state.uri.path, TeacherPaths.classDetail(id));
      expect(find.widgetWithText(AppBar, '12-D'), findsOneWidget);
    });

    testWidgets('duzenle ve sil (onayla): sinif ve uyelikleri silinir', (tester) async {
      final db = await _teacherData();
      final app = await pumpApp(tester, role: AppRole.teacher, db: db);
      await app.push('${TeacherPaths.classEdit}?id=c1');
      expect(find.widgetWithText(TextFormField, '9-A'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('class-delete')));
      await tester.tap(find.byKey(const Key('class-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-dialog-ok')));
      await tester.pumpAndSettle();
      expect((await db.collection(Collections.classes).doc('c1').get()).exists, isFalse);
      expect((await db.collection(Collections.classMembers).get()).docs, isEmpty);
      expect((await db.collection(Collections.inviteCodes).get()).docs, isEmpty);
      expect(app.router.state.uri.path, TeacherPaths.classes);
    });

    testWidgets('olmayan sinifi duzenleme: bulunamadi', (tester) async {
      final app = await pumpApp(tester, role: AppRole.teacher);
      await app.push('${TeacherPaths.classEdit}?id=yok');
      expect(find.textContaining('Sınıf bulunamadı'), findsOneWidget);
    });
  });

  group('sinif detayi (17)', () {
    testWidgets('ogrenciler listelenir, ogrenci cikarilir; kod sekmesi kodu gosterir', (tester) async {
      final db = await _teacherData();
      final app = await pumpApp(tester, role: AppRole.teacher, db: db);
      await app.push(TeacherPaths.classDetail('c1'));
      expect(find.text('Ayşe Yılmaz'), findsOneWidget);
      expect(find.text('Can Demir'), findsOneWidget);
      await tester.tap(find.byTooltip('Sınıftan çıkar').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-dialog-ok')));
      await tester.pumpAndSettle();
      expect(find.text('Can Demir'), findsNothing);
      expect((await db.collection(Collections.classMembers).doc('c1_s2').get()).exists, isFalse);

      await tester.tap(find.text('Kod'));
      await tester.pumpAndSettle();
      expect(find.text('ABC234'), findsOneWidget);
      await tester.tap(find.text('Katılımı kapat'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-dialog-ok')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Katılma kodu kapalı'), findsOneWidget);
      await tester.tap(find.text('Kod oluştur'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('invite-code')), findsOneWidget);
    });

    testWidgets('bos sinif: ogrenci ve odev yok mesajlari', (tester) async {
      final db = FakeFirebaseFirestore();
      await seedClass(db, id: 'c1', teacherId: _t);
      final app = await pumpApp(tester, role: AppRole.teacher, db: db);
      await app.push(TeacherPaths.classDetail('c1'));
      expect(find.textContaining('Sınıfta henüz öğrenci yok'), findsOneWidget);
      await tester.tap(find.text('Ödevler'));
      await tester.pumpAndSettle();
      expect(find.text('Bu sınıfa henüz ödev vermedin.'), findsOneWidget);
      expect(find.text('Ödev ver'), findsOneWidget);
    });
  });

  group('odev formu (18)', () {
    testWidgets('sinif yoksa bos durum', (tester) async {
      final app = await pumpApp(tester, role: AppRole.teacher);
      await app.push(TeacherPaths.assignmentEdit);
      expect(find.text('Ödev vermek için önce bir sınıf oluştur.'), findsOneWidget);
    });

    testWidgets('paketten odev ver: odev + paket bolumu + ogrencilere bildirim', (tester) async {
      final db = await _teacherData();
      await db.collection(Collections.wordPacks).doc('p1').set({
        'title': 'Deniz',
        'level': 'B1',
        'ownerId': 'admin-1',
        'lemmas': ['storm', 'wave'],
      });
      final app = await pumpApp(tester, role: AppRole.teacher, db: db);
      await app.push('${TeacherPaths.assignmentEdit}?classId=c1');
      await tester.tap(find.byKey(const Key('assignment-pack')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deniz · B1 · 2 kelime').last);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextFormField, 'Deniz'), findsOneWidget); // baslik paketten doldu
      await tester.ensureVisible(find.text('Ödevi ver'));
      await tester.tap(find.text('Ödevi ver'));
      await tester.pumpAndSettle();

      final a = (await db.collection(Collections.assignments).get()).docs.single.data();
      expect(a['classId'], 'c1');
      expect(a['teacherId'], _t);
      expect(a['episodeId'], 'pack_p1_$_t');
      expect((await db.collection(Collections.episodeWords).get()).docs, hasLength(2));
      final notes = (await db.collection(Collections.notifications).get()).docs;
      expect(notes.map((n) => n.data()['userId']).toSet(), {_s, 's2'});
      expect(app.router.state.uri.path, TeacherPaths.home);
    });

    testWidgets('yeni paketle odev ver; duzenle ve sil', (tester) async {
      final db = await _teacherData();
      final app = await pumpApp(tester, role: AppRole.teacher, db: db, size: kTabletSize);
      await app.push('${TeacherPaths.assignmentEdit}?classId=c1');
      // Paket yok: varsayilan secenek 'Yeni paket'.
      await tester.enterText(find.byKey(const Key('assignment-title')), 'Hafta 1');
      await tester.enterText(find.byKey(const Key('pack-title')), 'Hafta 1 kelimeleri');
      await tester.enterText(find.byKey(const Key('pack-words')), 'storm, wave\nlighthouse');
      await tester.tap(find.text('Ödevi ver'));
      await tester.pumpAndSettle();
      final pack = (await db.collection(Collections.wordPacks).get()).docs.single.data();
      expect(pack['lemmas'], ['storm', 'wave', 'lighthouse']);
      final aDoc = (await db.collection(Collections.assignments).get()).docs.single;
      expect(aDoc.data()['title'], 'Hafta 1');

      await app.push('${TeacherPaths.assignmentEdit}?id=${aDoc.id}');
      expect(find.widgetWithText(TextFormField, 'Hafta 1'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('assignment-title')), 'Hafta 1 (güncel)');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect((await db.collection(Collections.assignments).doc(aDoc.id).get()).data()!['title'], 'Hafta 1 (güncel)');

      await app.push('${TeacherPaths.assignmentEdit}?id=${aDoc.id}');
      await tester.tap(find.text('Ödevi sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-dialog-ok')));
      await tester.pumpAndSettle();
      expect((await db.collection(Collections.assignments).get()).docs, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('sinif raporu (19)', () {
    testWidgets('ogrenci yoksa bos durum', (tester) async {
      final db = FakeFirebaseFirestore();
      await seedClass(db, id: 'c1', teacherId: _t);
      final app = await pumpApp(tester, role: AppRole.teacher, db: db);
      await app.push(TeacherPaths.classReport('c1'));
      expect(find.textContaining('Sınıfta henüz öğrenci yok'), findsOneWidget);
    });

    for (final size in [kPhoneSize, kTabletSize]) {
      testWidgets('dolu: yuzdeler ve gecikme vurgusu, ${size.width.toInt()} px tasma yok', (tester) async {
        final db = await _teacherData();
        await seedAssignment(db, id: 'a1', teacherId: _t, title: 'Geçmiş ödev', due: DateTime(2020, 1, 1));
        await seedAssignment(db, id: 'a2', teacherId: _t, title: 'Gelecek ödev uzun bir başlıkla yazıldı');
        await seedProgress(db, assignmentId: 'a1', classId: 'c1', studentId: _s, percent: 100);
        await seedProgress(db, assignmentId: 'a2', classId: 'c1', studentId: _s, percent: 50);
        await seedProgress(db, assignmentId: 'a1', classId: 'c1', studentId: 's2', percent: 20);
        final app = await pumpApp(tester, role: AppRole.teacher, db: db, size: size);
        await app.push(TeacherPaths.classReport('c1'));
        expect(find.text('Ayşe Yılmaz'), findsOneWidget);
        expect(find.text('%75'), findsOneWidget); // Ayse ortalama
        expect(find.text('1 gecikmiş ödev'), findsOneWidget); // Can
        expect(find.textContaining('1 öğrencinin gecikmiş ödevi var'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('ogrenci: sinifa katil (13)', () {
    Future<FakeFirebaseFirestore> data() async {
      final db = FakeFirebaseFirestore();
      await seedClass(db, id: 'c1', name: '9-A', teacherId: _t);
      await seedCode(db, code: 'ABC234', classId: 'c1', ownerId: _t);
      return db;
    }

    testWidgets('gecerli kod: onizleme, katil, uyelik yazilir', (tester) async {
      final db = await data();
      final app = await pumpApp(tester, role: AppRole.student, db: db, location: StudentPaths.assignments);
      await tester.tap(find.text('Sınıfa katıl'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('join-code')), 'abc234');
      await tester.tap(find.text('Kodu kontrol et'));
      await tester.pumpAndSettle();
      expect(find.text('9-A'), findsOneWidget);
      expect(find.text('Bu sınıfa katılacaksın.'), findsOneWidget);
      await tester.tap(find.text('Katıl'));
      await tester.pumpAndSettle();
      final m = (await db.collection(Collections.classMembers).doc('c1_$_s').get()).data()!;
      expect(m['studentName'], testUser(AppRole.student).displayName);
      expect(app.router.state.uri.path, StudentPaths.assignments);
    });

    testWidgets('hatali ve kapali kod Turkce mesaj gosterir', (tester) async {
      final db = await data();
      final app = await pumpApp(tester, role: AppRole.student, db: db);
      await app.push(StudentPaths.join);
      await tester.enterText(find.byKey(const Key('join-code')), 'ZZZ999');
      await tester.tap(find.text('Kodu kontrol et'));
      await tester.pumpAndSettle();
      expect(find.textContaining('bulunamadı ya da kapatılmış'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('join-code')), 'AB');
      await tester.tap(find.text('Kodu kontrol et'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Kod 6 karakter olmalı'), findsOneWidget);
      expect((await db.collection(Collections.classMembers).get()).docs, isEmpty);
    });
  });

  group('ogrenci: odevlerim (14)', () {
    testWidgets('bos: katil cagrisi', (tester) async {
      await pumpApp(tester, role: AppRole.student, location: StudentPaths.assignments);
      expect(find.textContaining('Henüz ödevin yok'), findsOneWidget);
      expect(find.text('Sınıfa katıl'), findsOneWidget);
    });

    testWidgets('1000 px: liste ve detay tasmaz', (tester) async {
      final db = await _teacherData();
      await seedAssignment(db, id: 'a1', teacherId: _t, title: 'Deniz kelimeleri', due: DateTime(2020, 1, 1));
      await seedEpisodeWords(db, 'e1', ['storm']);
      final app = await pumpApp(
        tester,
        role: AppRole.student,
        db: db,
        size: kTabletSize,
        location: StudentPaths.assignments,
      );
      expect(find.text('Gecikti'), findsOneWidget);
      await app.push(studentAssignmentPath('a1'));
      expect(find.text('Bildiklerim: 0 / 1 kelime'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dolu: odev listesi, detayda bilinenler ve ilerleme yazilir', (tester) async {
      final db = await _teacherData();
      await seedAssignment(db, id: 'a1', teacherId: _t, title: 'Deniz kelimeleri');
      await seedEpisodeWords(db, 'e1', ['storm', 'wave', 'tide', 'shore'], title: 'Deniz paketi');
      await seedKnown(db, _s, ['storm', 'wave']);
      final app = await pumpApp(tester, role: AppRole.student, db: db, location: StudentPaths.assignments);
      expect(find.text('Deniz kelimeleri'), findsOneWidget);
      expect(find.textContaining('9-A'), findsOneWidget);
      expect(find.text('%0'), findsOneWidget);

      await tester.tap(find.text('Deniz kelimeleri'));
      await tester.pumpAndSettle();
      expect(app.router.state.uri.path, studentAssignmentPath('a1'));
      expect(find.text('Bildiklerim: 2 / 4 kelime'), findsOneWidget);
      expect(find.text('shore'), findsOneWidget);
      await tester.pumpAndSettle();
      final p = (await db.collection(Collections.assignmentProgress).doc('a1_$_s').get()).data()!;
      expect(p['percent'], 50);
      expect(p['classId'], 'c1');

      // Bilinen kelime eklenince sayi kendiliginden artar.
      await seedKnown(db, _s, ['tide']);
      await tester.pumpAndSettle();
      expect(find.text('Bildiklerim: 3 / 4 kelime'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('rol korumasi', () {
    testWidgets('ogrenci ogretmen ekranlarina gidemez', (tester) async {
      final app = await pumpApp(tester, role: AppRole.student);
      for (final path in [
        TeacherPaths.classes,
        TeacherPaths.classEdit,
        TeacherPaths.classDetail('c1'),
        TeacherPaths.classReport('c1'),
        TeacherPaths.assignmentEdit,
      ]) {
        await app.go(path);
        expect(app.router.state.uri.path, StudentPaths.home, reason: path);
      }
    });

    testWidgets('ogretmen ogrencinin katil ekranina gidemez', (tester) async {
      final app = await pumpApp(tester, role: AppRole.teacher);
      await app.go(StudentPaths.join);
      expect(app.router.state.uri.path, TeacherPaths.home);
    });
  });
}
