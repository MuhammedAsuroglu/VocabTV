// Firestore kural testleri (docs/06, modul belgelerindeki T-AUTH / T-ROLE senaryolari).
// Calistirma: firebase/ icinde `npm test` (emulatoru kendisi acar, gercek projeye baglanmaz).
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  deleteDoc,
  doc,
  getDoc,
  serverTimestamp,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

const roles = JSON.parse(readFileSync(new URL('../seed/roles.json', import.meta.url), 'utf8'));
let env;

const users = {
  a1: { email: 'admin@ornek.com', displayName: 'Admin', role: 'admin', active: true },
  t1: { email: 'ogretmen@ornek.com', displayName: 'Öğretmen', role: 'teacher', active: true },
  t2: { email: 'ogretmen2@ornek.com', displayName: 'Öğretmen 2', role: 'teacher', active: true },
  s1: { email: 'ogrenci@ornek.com', displayName: 'Öğrenci', role: 'student', active: true },
  s2: { email: 'ogrenci2@ornek.com', displayName: 'Öğrenci 2', role: 'student', active: true },
  o1: { email: 'veli@ornek.com', displayName: 'Veli', role: 'observer', active: true },
  o2: { email: 'veli2@ornek.com', displayName: 'Veli 2', role: 'observer', active: true },
  p1: { email: 'pasif@ornek.com', displayName: 'Pasif', role: 'student', active: false },
};

const db = (uid) => env.authenticatedContext(uid, { email: users[uid]?.email ?? `${uid}@ornek.com` }).firestore();

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-vocabtv-ders',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'), host: '127.0.0.1', port: 8080 },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const f = ctx.firestore();
    for (const [id, r] of Object.entries(roles)) await setDoc(doc(f, 'roles', id), r);
    for (const [id, u] of Object.entries(users)) await setDoc(doc(f, 'users', id), u);
    await setDoc(doc(f, 'classes', 'c1'), { name: '9-A', teacherId: 't1' });
    await setDoc(doc(f, 'invite_codes', 'ABC234'), { type: 'class', targetId: 'c1', ownerId: 't1', label: '9-A' });
    await setDoc(doc(f, 'invite_codes', 'VEL234'), { type: 'observer', targetId: 's1', ownerId: 's1', label: 'Öğrenci' });
    await setDoc(doc(f, 'observer_links', 'o1_s1'), { observerId: 'o1', studentId: 's1', studentName: 'Öğrenci', code: 'VEL234' });
    await setDoc(doc(f, 'known_words', 's1_apple'), { userId: 's1', lemma: 'apple' });
    await setDoc(doc(f, 'known_words', 's2_pear'), { userId: 's2', lemma: 'pear' });
    await setDoc(doc(f, 'known_words', 'p1_tree'), { userId: 'p1', lemma: 'tree' });
    await setDoc(doc(f, 'shows', 'sh1'), { title: 'Fener', kind: 'series', ownerId: 's1' });
    await setDoc(doc(f, 'episodes', 'e1'), { showId: 'sh1', ownerId: 's1', title: 'Bölüm 1', levelCounts: {} });
    await setDoc(doc(f, 'episodes', 'et1'), { showId: 'sht', ownerId: 't1', title: 'Öğretmen bölümü', levelCounts: {} });
    await setDoc(doc(f, 'episodes', 'et2'), { showId: 'sht2', ownerId: 't2', title: 'Diğer', levelCounts: {} });
    await setDoc(doc(f, 'audit_logs', 'L1'), { actorId: 'a1', action: 'role_change', targetPath: 'users/s1', details: '' });
    await setDoc(doc(f, 'notifications', 'n1'), { userId: 's1', fromId: 't1', type: 'assignment', title: 'Yeni ödev', body: '', read: false });
  });
});

describe('kayit ve rol yukseltme (T-AUTH-7, T-ROLE-1..4)', () => {
  const profile = (role) => ({
    email: 'yeni@ornek.com', displayName: 'Yeni Kişi', role, active: true,
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
  });
  const newUser = () => env.authenticatedContext('u9', { email: 'yeni@ornek.com' }).firestore();

  test('ogrenci olarak kayit: users + user_settings ayni toplu yazmada basarili', async () => {
    const f = newUser();
    const b = writeBatch(f);
    b.set(doc(f, 'users', 'u9'), profile('student'));
    b.set(doc(f, 'user_settings', 'u9'), { dailyGoal: 20, theme: 'system' });
    await assertSucceeds(b.commit());
  });

  test('kendine admin ya da ogretmen rolu ile kayit reddedilir', async () => {
    await assertFails(setDoc(doc(newUser(), 'users', 'u9'), profile('admin')));
    await assertFails(setDoc(doc(newUser(), 'users', 'u9'), profile('teacher')));
  });

  test('baskasinin uid si ile profil yazilamaz, e-posta Auth ile ayni olmali', async () => {
    await assertFails(setDoc(doc(newUser(), 'users', 'baska'), profile('student')));
    await assertFails(setDoc(doc(newUser(), 'users', 'u9'), { ...profile('student'), email: 'sahte@ornek.com' }));
  });

  test('ogrenci kendi rolunu yukseltemez ama adini degistirebilir', async () => {
    await assertFails(updateDoc(doc(db('s1'), 'users', 's1'), { role: 'admin' }));
    // active zaten true: ayni degeri yazmak degisiklik sayilmaz, bu yuzden false ile denenir.
    await assertFails(updateDoc(doc(db('s1'), 'users', 's1'), { active: false, displayName: 'X Y' }));
    await assertFails(updateDoc(doc(db('s1'), 'users', 's1'), { role: 'teacher' }));
    await assertSucceeds(updateDoc(doc(db('s1'), 'users', 's1'), { displayName: 'Ayşe Yılmaz' }));
  });

  test('admin baskasinin rolunu degistirir, kendi rolunu degistiremez', async () => {
    await assertSucceeds(updateDoc(doc(db('a1'), 'users', 's1'), { role: 'teacher' }));
    await assertFails(updateDoc(doc(db('a1'), 'users', 'a1'), { role: 'student' }));
    await assertFails(updateDoc(doc(db('a1'), 'users', 'a1'), { active: false }));
  });

  test('admin baskasinin adini degistiremez (yalnizca rol/aktiflik)', async () => {
    await assertFails(updateDoc(doc(db('a1'), 'users', 's1'), { displayName: 'Başka Ad' }));
  });

  test('ogrenci roles belgesini degistiremez, admin degistirebilir', async () => {
    await assertFails(updateDoc(doc(db('s1'), 'roles', 'student'), { 'perms.lexicon': ['c', 'r', 'u', 'd'] }));
    await assertSucceeds(updateDoc(doc(db('a1'), 'roles', 'student'), { name: 'Öğrenen' }));
  });

  test('ogrenci baska kullanicinin profilini okuyamaz, admin okur', async () => {
    await assertFails(getDoc(doc(db('s1'), 'users', 's2')));
    await assertSucceeds(getDoc(doc(db('a1'), 'users', 's2')));
  });
});

describe('pasif kullanici (T-AUTH-8)', () => {
  test('pasif kullanici kendi kelimelerini okuyamaz ama profilini gorebilir', async () => {
    await assertFails(getDoc(doc(db('p1'), 'known_words', 'p1_tree')));
    await assertSucceeds(getDoc(doc(db('p1'), 'users', 'p1')));
  });

  test('oturumsuz istek hicbir seyi okuyamaz', async () => {
    const anon = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(anon, 'roles', 'student')));
    await assertFails(getDoc(doc(anon, 'episodes', 'e1')));
  });
});

describe('kisisel veri ve veli (FR-51)', () => {
  test('ogrenci baskasinin known_words kaydini okuyamaz, kendisininkini okur', async () => {
    await assertFails(getDoc(doc(db('s1'), 'known_words', 's2_pear')));
    await assertSucceeds(getDoc(doc(db('s1'), 'known_words', 's1_apple')));
  });

  test('henuz olmayan KENDI belgesini okuyabilir (bos doner), baskasinin onekiyle okuyamaz', async () => {
    for (const [coll, key] of [['known_words', 'yok'], ['saved_words', 'yok'], ['daily_stats', '2026-12-25']]) {
      await assertSucceeds(getDoc(doc(db('s1'), coll, `s1_${key}`)));
      await assertFails(getDoc(doc(db('s1'), coll, `s2_${key}`)));
      await assertFails(getDoc(doc(db('p1'), coll, `p1_${key}`)));
    }
  });

  test('bagli veli okur ama yazamaz', async () => {
    await assertSucceeds(getDoc(doc(db('o1'), 'known_words', 's1_apple')));
    await assertFails(setDoc(doc(db('o1'), 'known_words', 's1_new'), { userId: 's1', lemma: 'new' }));
    await assertFails(deleteDoc(doc(db('o1'), 'known_words', 's1_apple')));
  });

  test('bagli olmayan veli okuyamaz', async () => {
    await assertFails(getDoc(doc(db('o2'), 'known_words', 's1_apple')));
  });

  test('ogretmen ogrencinin kisisel kelimelerini okuyamaz', async () => {
    await assertFails(getDoc(doc(db('t1'), 'known_words', 's1_apple')));
  });

  test('veli ogrencinin kodu ile baglanir, yanlis hedefle baglanamaz', async () => {
    const link = { observerId: 'o2', studentId: 's1', studentName: 'Öğrenci', code: 'VEL234', createdAt: serverTimestamp() };
    await assertSucceeds(setDoc(doc(db('o2'), 'observer_links', 'o2_s1'), link));
    await assertFails(setDoc(doc(db('o2'), 'observer_links', 'o2_s2'), { ...link, studentId: 's2' }));
    await assertFails(setDoc(doc(db('o2'), 'observer_links', 'o2_s1'), { ...link, code: 'ABC234' }));
  });

  test('ogrenci yalnizca kendisi icin veli kodu uretir', async () => {
    const code = { type: 'observer', targetId: 's2', ownerId: 's2', label: 'Öğrenci 2', createdAt: serverTimestamp() };
    await assertSucceeds(setDoc(doc(db('s2'), 'invite_codes', 'XYZ789'), code));
    await assertFails(setDoc(doc(db('s2'), 'invite_codes', 'XYZ788'), { ...code, targetId: 's1' }));
  });
});

describe('sinif ve kod (FR-41)', () => {
  const assignment = { classId: 'c1', teacherId: 't1', episodeId: 'et1', title: 'Ödev 1', dueAt: serverTimestamp(), createdAt: serverTimestamp() };
  const member = (code) => ({ classId: 'c1', studentId: 's2', studentName: 'Öğrenci 2', code, joinedAt: serverTimestamp() });

  test('gecerli kodla sinifa katilma basarili', async () => {
    await assertSucceeds(setDoc(doc(db('s2'), 'class_members', 'c1_s2'), member('ABC234')));
  });

  test('yanlis ya da baska turde kodla katilma reddedilir', async () => {
    await assertFails(setDoc(doc(db('s2'), 'class_members', 'c1_s2'), member('ZZZ999')));
    await assertFails(setDoc(doc(db('s2'), 'class_members', 'c1_s2'), member('VEL234')));
  });

  test('baskasi adina ya da veli olarak katilinamaz', async () => {
    await assertFails(setDoc(doc(db('s1'), 'class_members', 'c1_s2'), member('ABC234')));
    await assertFails(setDoc(doc(db('o1'), 'class_members', 'c1_o1'), { ...member('ABC234'), studentId: 'o1' }));
  });

  test('var olan kodun ustune yazilamaz (kod ele gecirilemez)', async () => {
    await assertFails(setDoc(doc(db('t2'), 'invite_codes', 'ABC234'), {
      type: 'class', targetId: 'c1', ownerId: 't2', label: 'x', createdAt: serverTimestamp(),
    }));
  });

  test('ogretmen baskasinin sinifina odev ekleyemez, kendisininkine ekler', async () => {
    await assertSucceeds(setDoc(doc(db('t1'), 'assignments', 'as1'), assignment));
    await assertFails(setDoc(doc(db('t2'), 'assignments', 'as2'), { ...assignment, teacherId: 't2', episodeId: 'et2' }));
  });

  test('odev yalnizca ogretmenin kendi bolumune baglanir (olusturma ve duzenleme)', async () => {
    const f = db('t1');
    await assertFails(setDoc(doc(f, 'assignments', 'as1'), { ...assignment, episodeId: 'e1' }));
    await assertFails(setDoc(doc(f, 'assignments', 'as1'), { ...assignment, episodeId: 'yok' }));
    await assertSucceeds(setDoc(doc(f, 'assignments', 'as1'), assignment));
    await assertFails(updateDoc(doc(f, 'assignments', 'as1'), { episodeId: 'e1' }));
    await assertSucceeds(updateDoc(doc(f, 'assignments', 'as1'), { title: 'Yeni başlık' }));
  });

  test('odev ilerlemesi: ogrenci kendi adina yazar, odevin ogretmeni siler, baskasi silemez', async () => {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'assignments', 'as1'), assignment);
      await setDoc(doc(ctx.firestore(), 'class_members', 'c1_s1'), { ...member('ABC234'), studentId: 's1' });
    });
    const p = { assignmentId: 'as1', classId: 'c1', studentId: 's1', percent: 40, updatedAt: serverTimestamp() };
    await assertSucceeds(setDoc(doc(db('s1'), 'assignment_progress', 'as1_s1'), p));
    await assertFails(setDoc(doc(db('s1'), 'assignment_progress', 'as1_s1'), { ...p, percent: 101 }));
    await assertFails(setDoc(doc(db('s2'), 'assignment_progress', 'as1_s2'), { ...p, studentId: 's2' })); // uye degil
    await assertSucceeds(getDoc(doc(db('t1'), 'assignment_progress', 'as1_s1')));
    await assertFails(deleteDoc(doc(db('t2'), 'assignment_progress', 'as1_s1')));
    await assertFails(deleteDoc(doc(db('s1'), 'assignment_progress', 'as1_s1')));
    await assertSucceeds(deleteDoc(doc(db('t1'), 'assignment_progress', 'as1_s1')));
  });

  test('ogrenci kendi bolum ilerlemesini siler, baskasininkini silemez', async () => {
    const p = { userId: 's1', episodeId: 'e1', knownCount: 1, totalCount: 4, done: false, lastOpenedAt: serverTimestamp() };
    await assertSucceeds(setDoc(doc(db('s1'), 'episode_progress', 's1_e1'), p));
    await assertFails(deleteDoc(doc(db('s2'), 'episode_progress', 's1_e1')));
    await assertSucceeds(deleteDoc(doc(db('s1'), 'episode_progress', 's1_e1')));
  });

  test('silinmis sinif ya da odev okumasi reddedilmez, var olan baskasininki reddedilir', async () => {
    await assertSucceeds(getDoc(doc(db('t1'), 'classes', 'silinmis')));
    await assertSucceeds(getDoc(doc(db('s1'), 'assignments', 'silinmis')));
    await assertFails(getDoc(doc(db('t2'), 'classes', 'c1')));
    await assertFails(getDoc(doc(db('s2'), 'classes', 'c1')));
  });

  test('ogrenci sinif olusturamaz', async () => {
    await assertFails(setDoc(doc(db('s1'), 'classes', 'c9'), { name: 'Sahte', teacherId: 's1', createdAt: serverTimestamp() }));
  });
});

describe('telif ve icerik (NFR-02, FR-22)', () => {
  const episode = { showId: 'sh1', ownerId: 's1', title: 'Bölüm 2', season: 1, number: 2, sentenceCount: 10,
    tokenCount: 80, uniqueLemmas: 40, levelCounts: { A1: 20 }, createdAt: serverTimestamp() };

  test('bolume altyazi metni (text) yazilamaz', async () => {
    await assertFails(setDoc(doc(db('s1'), 'episodes', 'e2'), { ...episode, text: 'Did you hear that?' }));
    await assertSucceeds(setDoc(doc(db('s1'), 'episodes', 'e2'), episode));
  });

  test('bolum ve kelimeleri ayni toplu yazmada olusur; baskasinin bolumune kelime yazilamaz', async () => {
    const f = db('s1');
    const b = writeBatch(f);
    b.set(doc(f, 'episodes', 'e3'), episode);
    b.set(doc(f, 'episode_words', 'e3_lighthouse'), { episodeId: 'e3', lemma: 'lighthouse', count: 3, level: 'B2' });
    await assertSucceeds(b.commit());
    await assertFails(setDoc(doc(db('s2'), 'episode_words', 'e1_storm'), { episodeId: 'e1', lemma: 'storm', count: 1, level: 'B1' }));
  });

  test('ogrenci sozluk yazamaz, admin yazar', async () => {
    await assertFails(setDoc(doc(db('s1'), 'lexicon', 'storm'), { lemma: 'storm', level: 'A1', pos: 'NOUN' }));
    await assertSucceeds(setDoc(doc(db('a1'), 'lexicon', 'storm'), { lemma: 'storm', level: 'B1', pos: 'NOUN' }));
  });
});

describe('degistirilemez kayitlar ve bildirim (FR-71, FR-60)', () => {
  test('audit_logs admin icin bile guncellenemez ve silinemez', async () => {
    await assertFails(updateDoc(doc(db('a1'), 'audit_logs', 'L1'), { details: 'degisti' }));
    await assertFails(deleteDoc(doc(db('a1'), 'audit_logs', 'L1')));
    await assertSucceeds(getDoc(doc(db('a1'), 'audit_logs', 'L1')));
    await assertFails(getDoc(doc(db('t1'), 'audit_logs', 'L1')));
  });

  test('bildirimde alici yalnizca read alanini degistirir', async () => {
    await assertFails(updateDoc(doc(db('s1'), 'notifications', 'n1'), { title: 'Değişti' }));
    await assertSucceeds(updateDoc(doc(db('s1'), 'notifications', 'n1'), { read: true }));
    await assertFails(getDoc(doc(db('s2'), 'notifications', 'n1')));
  });

  test('ogrenci bildirim gonderemez, ogretmen gonderir', async () => {
    const n = { userId: 's2', type: 'assignment', title: 'Ödev', body: '', read: false, createdAt: serverTimestamp() };
    await assertFails(setDoc(doc(db('s1'), 'notifications', 'n2'), { ...n, fromId: 's1' }));
    await assertSucceeds(setDoc(doc(db('t1'), 'notifications', 'n3'), { ...n, fromId: 't1' }));
  });

  test('review_logs eklenir ama degistirilemez', async () => {
    const f = db('s1');
    await assertSucceeds(setDoc(doc(f, 'review_logs', 'r1'), { userId: 's1', lemma: 'apple', rating: 3, intervalDays: 1, reviewedAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(f, 'review_logs', 'r1'), { rating: 4 }));
    await assertFails(setDoc(doc(f, 'review_logs', 'r2'), { userId: 's1', lemma: 'apple', rating: 7, intervalDays: 1, reviewedAt: serverTimestamp() }));
  });
});
