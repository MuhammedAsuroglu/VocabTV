// GERCEK ders projesine (vocabtv-ders) rol matrisini yukler ve istenirse bir hesaba rol verir.
// Emulator tohumundan (seed.mjs) farki: bilinen sifreli deneme hesabi ACMAZ. Hesaplari kullanici uygulamadan
// kendi sifresiyle acar (kayit kurali yalnizca ogrenci/veli verir); admin/ogretmen rolu buradan verilir.
// Ilk admin baska turlu olusamaz: roles ve users.role yazmak kurallarda admin isi (docs/06).
//
// Kimlik: Firebase konsolu > Proje ayarlari > Hizmet hesaplari > "Yeni ozel anahtar olustur" ile inen dosya
// firebase/service-account-vocabtv-ders.json olarak kaydedilir (.gitignore'da; public repoya ASLA girmez).
//
// Kullanim (firebase/ icinde):
//   node seed/seed_ders.mjs                              -> sadece rolleri yukler
//   node seed/seed_ders.mjs --role ornek@eposta.com admin -> rolleri yukler + o hesabi admin yapar
import { existsSync, readFileSync } from 'node:fs';
import { cert, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

const PROJECT = 'vocabtv-ders';
const ROLES = ['admin', 'teacher', 'student', 'observer'];

// Emulator degiskenleri ortamda kalmissa admin SDK sessizce emulatore yazar; bu betik gercek proje icin.
delete process.env.FIRESTORE_EMULATOR_HOST;
delete process.env.FIREBASE_AUTH_EMULATOR_HOST;

const keyPath = process.env.GOOGLE_APPLICATION_CREDENTIALS
  ?? new URL('../service-account-vocabtv-ders.json', import.meta.url);
if (!existsSync(keyPath)) {
  console.error('Hizmet hesabi dosyasi yok: firebase/service-account-vocabtv-ders.json (bkz. dosya basi).');
  process.exit(1);
}
const key = JSON.parse(readFileSync(keyPath, 'utf8'));
// Yanlis projenin anahtari (ozellikle yayindaki 'vocabtv') verilirse hicbir sey yazmadan dur.
if (key.project_id !== PROJECT) {
  console.error(`Anahtar '${key.project_id}' projesine ait; bu betik yalnizca '${PROJECT}' icin.`);
  process.exit(1);
}

const args = process.argv.slice(2);
let target = null;
if (args.length) {
  const [flag, email, role] = args;
  if (flag !== '--role' || !email || !ROLES.includes(role)) {
    console.error(`kullanim: node seed/seed_ders.mjs [--role <eposta> <${ROLES.join('|')}>]`);
    process.exit(1);
  }
  target = { email, role };
}

initializeApp({ credential: cert(key), projectId: PROJECT });
const db = getFirestore();

const roles = JSON.parse(readFileSync(new URL('./roles.json', import.meta.url), 'utf8'));
for (const [id, role] of Object.entries(roles)) {
  await db.collection('roles').doc(id).set(role);
}
console.log(`${PROJECT}: roller yuklendi (${Object.keys(roles).join(', ')})`);

if (target) {
  let user;
  try {
    user = await getAuth().getUserByEmail(target.email);
  } catch {
    console.error('Bu e-postayla hesap yok. Once uygulamadan kayit ol, sonra tekrar calistir.');
    process.exit(1);
  }
  const ref = db.collection('users').doc(user.uid);
  const snap = await ref.get();
  if (!snap.exists) {
    console.error('Hesap var ama profil (users) yok: kayit yarim kalmis. Uygulamadan tekrar kayit ol.');
    process.exit(1);
  }
  const before = snap.get('role');
  await ref.update({ role: target.role, updatedAt: FieldValue.serverTimestamp() });
  // Rol degisikligi denetim kaydina gider (FR-71); betikle yapilan da izlensin.
  await db.collection('audit_logs').add({
    actorId: 'seed_ders.mjs',
    action: 'role_change',
    targetPath: `users/${user.uid}`,
    details: { from: before, to: target.role },
    at: FieldValue.serverTimestamp(),
  });
  console.log(`rol: ${target.email} ${before} -> ${target.role}`);
}
process.exit(0);
