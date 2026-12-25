import 'dart:math';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/models/assignment.dart';
import 'package:vocabtv_flutter/models/assignment_progress.dart';
import 'package:vocabtv_flutter/models/invite_code.dart';
import 'package:vocabtv_flutter/models/school_class.dart';
import 'package:vocabtv_flutter/models/word_pack.dart';
import 'package:vocabtv_flutter/repositories/assignment_repository.dart';
import 'package:vocabtv_flutter/repositories/class_repository.dart';
import 'package:vocabtv_flutter/repositories/invite_code_repository.dart';
import 'package:vocabtv_flutter/repositories/word_pack_repository.dart';

import '../helpers/rules_source.dart';

// Repository'lerin GERCEKTEN yazdigi belgelerin alanlari kuraldaki onlyKeys/changedOnly listeleriyle
// karsilastirilir (kurallar dogruluk kaynagi): kural degisip model unutulursa burada kirilir.

Future<Set<String>> _keysOf(FakeFirebaseFirestore db, String coll) async {
  final q = await db.collection(coll).get();
  expect(q.docs, isNotEmpty, reason: coll);
  return {for (final d in q.docs) ...d.data().keys};
}

void main() {
  group('alan listeleri kurallarla ayni', () {
    late FakeFirebaseFirestore db;

    setUp(() async {
      db = FakeFirebaseFirestore();
    });

    test('classes + invite_codes: olusturma alanlari', () async {
      await ClassRepository(db).create(name: '9-A', teacherId: 't1');
      expect(await _keysOf(db, Collections.classes), ruleCreateKeys(Collections.classes).toSet());
      expect(await _keysOf(db, Collections.inviteCodes), ruleCreateKeys(Collections.inviteCodes).toSet());
    });

    test('classes: ad degistirme changedOnly listesinde', () {
      final lists = ruleUpdateKeys(Collections.classes).map((l) => l.toSet()).toList();
      expect(lists, contains(equals(SchoolClass.renameMap('x').keys.toSet())));
    });

    test('class_members: katilma alanlari', () async {
      await db
          .collection(Collections.inviteCodes)
          .doc('ABC234')
          .set(InviteCode.classCodeMap(classId: 'c1', ownerId: 't1', label: '9-A'));
      await InviteCodeRepository(db).joinClass(code: 'ABC234', studentId: 's1', studentName: 'Ayşe');
      expect(await _keysOf(db, Collections.classMembers), ruleCreateKeys(Collections.classMembers).toSet());
    });

    test('assignments + notifications: olusturma alanlari, guncelleme changedOnly', () async {
      await db.collection(Collections.classMembers).doc('c1_s1').set({'classId': 'c1', 'studentId': 's1'});
      await AssignmentRepository(db).create(
        schoolClass: const SchoolClass(id: 'c1', name: '9-A', teacherId: 't1'),
        teacherId: 't1',
        episodeId: 'e1',
        title: 'Ödev 1',
        dueAt: DateTime(2027, 1, 10),
      );
      expect(await _keysOf(db, Collections.assignments), ruleCreateKeys(Collections.assignments).toSet());
      expect(await _keysOf(db, Collections.notifications), ruleCreateKeys(Collections.notifications).toSet());
      final upd = Assignment.updateMap(title: 'x', dueAt: DateTime(2027), episodeId: 'e2').keys.toSet();
      expect(ruleUpdateKeys(Collections.assignments).map((l) => l.toSet()), contains(equals(upd)));
    });

    test('assignment_progress: %100 tum alanlar, %50 completedAt yok', () async {
      final repo = AssignmentRepository(db);
      final a = Assignment(id: 'a1', classId: 'c1', teacherId: 't1', episodeId: 'e1', title: 'x', dueAt: null);
      await repo.syncProgress(assignment: a, studentId: 's1', known: 4, total: 4);
      expect(await _keysOf(db, Collections.assignmentProgress), ruleCreateKeys(Collections.assignmentProgress).toSet());
      await repo.syncProgress(assignment: a, studentId: 's1', known: 2, total: 4);
      final doc = (await db.collection(Collections.assignmentProgress).doc('a1_s1').get()).data()!;
      expect(doc.containsKey(AssignmentProgress.fCompletedAt), isFalse);
      expect(doc[AssignmentProgress.fPercent], 50);
    });

    test('word_packs + paket bolumu (shows, episodes, episode_words)', () async {
      final repo = WordPackRepository(db);
      final pack = await repo.create(title: 'Deniz', level: 'B1', ownerId: 't1', lemmas: ['storm', 'wave']);
      await repo.ensurePackEpisode(pack, 't1');
      expect(await _keysOf(db, Collections.wordPacks), ruleCreateKeys(Collections.wordPacks).toSet());
      expect(await _keysOf(db, Collections.shows), ruleCreateKeys(Collections.shows).toSet());
      // Paketin sezonu / bolum no'su yok: istege bagli iki alan yazilmaz.
      expect(await _keysOf(db, Collections.episodes),
          ruleCreateKeys(Collections.episodes).toSet().difference({'season', 'number'}));
      expect(await _keysOf(db, Collections.episodeWords), ruleCreateKeys(Collections.episodeWords).toSet());
      // Telif kurali: bolumde metin alani yok.
      final ep = await _keysOf(db, Collections.episodes);
      expect(ep.intersection({'text', 'sentences'}), isEmpty);
    });
  });

  group('katilma kodu', () {
    test('alfabede karisan harfler yok, kod 6 karakter', () {
      for (final c in ['0', 'O', '1', 'I']) {
        expect(InviteCode.alphabet.contains(c), isFalse, reason: c);
      }
      final r = Random(7);
      for (var i = 0; i < 200; i++) {
        final code = InviteCode.generate(r);
        expect(code.length, 6);
        expect(InviteCode.isWellFormed(code), isTrue, reason: code);
      }
    });

    test('normalize bosluk ve tireyi atar, buyuk harfe cevirir', () {
      expect(InviteCode.normalize(' abc-234 '), 'ABC234');
      expect(InviteCode.isWellFormed('ABC23'), isFalse);
      expect(InviteCode.isWellFormed('ABO234'), isFalse); // O alfabede yok
    });
  });

  group('ilerleme hesabi', () {
    test('yuzde asagi yuvarlanir, bos pakette 0, fazla bilinen 100 ile sinirli', () {
      expect(AssignmentProgress.percentOf(2, 3), 66);
      expect(AssignmentProgress.percentOf(299, 300), 99);
      expect(AssignmentProgress.percentOf(3, 3), 100);
      expect(AssignmentProgress.percentOf(0, 0), 0);
      expect(AssignmentProgress.percentOf(5, 3), 100);
    });
  });

  group('kelime paketi', () {
    test('parseLemmas virgul/satir ile ayirir, kucuk harf, tekrar ve / iceren atilir', () {
      expect(WordPack.parseLemmas('Storm, wave\nwave;  light house \n a/b,,'), ['storm', 'wave', 'light house']);
    });

    test('createMap gecersiz seviyeyi UNKNOWN yapar, 500 kelimeyle sinirlar', () {
      final m = WordPack.createMap(title: ' P ', level: 'Z9', ownerId: 't', lemmas: List.generate(600, (i) => 'w$i'));
      expect(m[WordPack.fLevel], 'UNKNOWN');
      expect((m[WordPack.fLemmas] as List).length, WordPack.maxLemmas);
      expect(m[WordPack.fTitle], 'P');
    });
  });
}
