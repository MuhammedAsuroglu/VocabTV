import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/models/admin_word.dart';
import 'package:vocabtv_flutter/models/role_perms.dart';
import 'package:vocabtv_flutter/models/user_settings.dart';
import 'package:vocabtv_flutter/repositories/admin_content_repository.dart';
import 'package:vocabtv_flutter/repositories/admin_repository.dart';
import 'package:vocabtv_flutter/repositories/inbox_repository.dart';
import 'package:vocabtv_flutter/repositories/observer_link_repository.dart';
import 'package:vocabtv_flutter/repositories/observer_progress_repository.dart';
import 'package:vocabtv_flutter/repositories/role_repository.dart';
import 'package:vocabtv_flutter/repositories/user_repository.dart';
import 'package:vocabtv_flutter/repositories/user_settings_repository.dart';

import 'helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(connect);

  test('profil ve ayarlar: kendi belgesini yazar, listeleyemez', () async {
    final uid = await signInAs('ogrenci');
    final users = UserRepository(db);
    await users.updateOwnProfile(uid, displayName: 'Deneme Öğrenci');
    await users.updateOwnProfile(uid, displayName: 'Deneme Öğrenci', level: 'B1');
    expect((await users.get(uid))!.level, 'B1');
    await UserSettingsRepository(db).save(uid, const UserSettings(dailyGoal: 30, theme: 'dark'));
    expect((await UserSettingsRepository(db).watch(uid).first).theme, 'dark');
    await expectDenied(() => users.watchAll().first);
    await expectDenied(() => AdminRepository(db).watchAudit().first);
  });

  test('veli: kodla baglanir, ilerlemeyi okur, baglanti silinince okuyamaz', () async {
    final links = ObserverLinkRepository(db);
    final progress = ObserverProgressRepository(db);
    final observer = await signInAs('veli');
    final student = await signInAs('ogrenci');
    final code = await links.createInvite(studentId: student, studentName: 'Deneme Öğrenci');
    expect((await links.watchInvites(student).first).map((i) => i.code), contains(code));

    await signInAs('veli');
    expect(await links.watchForObserver(observer).first, isEmpty);
    await expectDenied(() => progress.load(student));
    expect(await links.findInvite('ZZZZZZ'), isNull);
    final invite = (await links.findInvite(code))!;
    await links.link(observerId: observer, invite: invite);
    expect(await links.findLink(observer, student), isNotNull);
    expect((await progress.load(student)).days, hasLength(7));

    await signInAs('ogrenci');
    expect(await links.watchForStudent(student).first, hasLength(1));
    await links.unlink('${observer}_$student');
    await links.deleteInvite(code);

    await signInAs('veli');
    await expectDenied(() => progress.load(student));
  });

  test('admin: rol degisikligi, bildirim, denetim kaydi', () async {
    final observer = await signInAs('veli');
    final admin = await signInAs('admin');
    final repo = AdminRepository(db);
    final target = (await UserRepository(db).watchAll().first).firstWhere((u) => u.uid == observer);
    await repo.changeUser(actorId: admin, target: target, role: AppRole.student, active: true);
    final changed = (await UserRepository(db).get(observer))!;
    expect(changed.role, AppRole.student);
    await repo.changeUser(actorId: admin, target: changed, role: AppRole.observer, active: true);
    expect((await repo.watchAudit().first).where((a) => a.targetPath == 'users/$observer'), hasLength(2));

    await signInAs('veli');
    final inbox = InboxRepository(db);
    final mine = await inbox.watch(observer).first;
    expect(mine, hasLength(2));
    await inbox.markRead(mine.first.id);
    expect(await inbox.markAllRead(observer), 1);
    for (final n in mine) {
      await inbox.delete(n.id);
    }
    expect(await inbox.watch(observer).first, isEmpty);
  });

  test('admin: matris degisince yetki gercekten kapanir', () async {
    final roles = RoleRepository(db);
    final admin = await signInAs('admin');
    final before = (await roles.watchAll().first).firstWhere((r) => r.id == AppRole.student.id);
    final reduced = RolePerms(
        id: before.id,
        name: before.name,
        perms: {...before.perms, Collections.lexicon: before.perms[Collections.lexicon]!.difference({Op.read})});
    final repo = AdminRepository(db);
    await repo.saveRoles(actorId: admin, changes: [(before: before, after: reduced)]);
    try {
      await signInAs('ogrenci');
      await expectDenied(() => db.collection(Collections.lexicon).limit(1).get());
    } finally {
      await signInAs('admin');
      await repo.saveRoles(actorId: admin, changes: [(before: reduced, after: before)]);
    }
    await signInAs('ogrenci');
    await db.collection(Collections.lexicon).limit(1).get();
  });

  test('admin: sozluk ve ceviri ekler, duzenler, siler; ogrenci yazamaz', () async {
    final repo = AdminContentRepository(db);
    const word = AdminWord(lemma: 'lighthouse', level: 'B2', pos: 'noun');
    const tr = AdminTranslation(lemma: 'lighthouse', text: 'deniz feneri');
    final student = await signInAs('ogrenci');
    await expectDenied(() => repo.saveWord(student, word));

    final admin = await signInAs('admin');
    expect(await repo.wordExists(word.lemma), isFalse);
    await repo.saveWord(admin, word);
    await repo.saveWord(admin, const AdminWord(lemma: 'lighthouse', level: 'B1', pos: 'noun'));
    await repo.saveTranslation(admin, tr);
    expect((await repo.watchWords().first).single.level, 'B1');
    expect((await repo.watchTranslations().first).single.text, 'deniz feneri');
    await repo.deleteTranslation(admin, tr);
    await repo.deleteWord(admin, word);
    expect(await repo.translationExists(tr.id), isFalse);
  });
}
