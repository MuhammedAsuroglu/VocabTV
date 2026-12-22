// Emulatore rol matrisini ve her rolden bir ornek hesap yukler. SADECE emulator: asagidaki ortam degiskenleri
// firebase-admin'i yerel emulatore yonlendirir; gercek bir projeye yazmasi mumkun degil ('demo-' proje kimligi).
// Kullanim: once `npm run emulators`, sonra baska terminalde `npm run seed`.
import { readFileSync } from 'node:fs';
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

process.env.FIRESTORE_EMULATOR_HOST ??= '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST ??= '127.0.0.1:9099';

const PROJECT = 'demo-vocabtv-ders';
// Emulator disinda gecersiz, yalnizca yerel deneme icin (README'de yazili).
const PASSWORD = 'Deneme1234';

const accounts = [
  { email: 'admin@vocabtv.test', displayName: 'Deneme Yönetici', role: 'admin' },
  { email: 'ogretmen@vocabtv.test', displayName: 'Deneme Öğretmen', role: 'teacher' },
  { email: 'ogrenci@vocabtv.test', displayName: 'Deneme Öğrenci', role: 'student' },
  { email: 'veli@vocabtv.test', displayName: 'Deneme Veli', role: 'observer' },
];

initializeApp({ projectId: PROJECT });
const auth = getAuth();
const db = getFirestore();

const roles = JSON.parse(readFileSync(new URL('./roles.json', import.meta.url), 'utf8'));
for (const [id, role] of Object.entries(roles)) {
  await db.collection('roles').doc(id).set(role);
}
console.log(`roller yuklendi: ${Object.keys(roles).join(', ')}`);

for (const a of accounts) {
  let user;
  try {
    user = await auth.getUserByEmail(a.email);
  } catch {
    user = await auth.createUser({ email: a.email, password: PASSWORD, displayName: a.displayName });
  }
  await db.collection('users').doc(user.uid).set({
    email: a.email,
    displayName: a.displayName,
    role: a.role,
    active: true,
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  });
  await db.collection('user_settings').doc(user.uid).set({ dailyGoal: 20, theme: 'system' });
  console.log(`${a.role.padEnd(8)} ${a.email} / ${PASSWORD}`);
}
process.exit(0);
