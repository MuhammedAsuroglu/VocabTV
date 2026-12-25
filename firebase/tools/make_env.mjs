// google-services.json'dan (firebase apps:sdkconfig ANDROID ... --out) uygulamanin --dart-define-from-file
// dosyasini uretir. Cikti dosyasi .gitignore'da: istemci anahtari public repoya girmez (docs/07 Adim 1).
// Kullanim: node tools/make_env.mjs <google-services.json> <cikti.env.json>
import { readFileSync, writeFileSync } from 'node:fs';

const [src, out] = process.argv.slice(2);
if (!src || !out) {
  console.error('kullanim: node tools/make_env.mjs <google-services.json> <cikti.env.json>');
  process.exit(1);
}
const gs = JSON.parse(readFileSync(src, 'utf8'));
const projectId = gs.project_info.project_id;
// Yayindaki uygulamanin projesi: gercek kullanicilar var, ders uygulamasi oraya ASLA baglanmaz.
if (projectId === 'vocabtv') {
  console.error('HATA: yayindaki vocabtv projesi kullanilamaz.');
  process.exit(1);
}
const client = gs.client[0];
const env = {
  FB_PROJECT_ID: projectId,
  FB_API_KEY: client.api_key[0].current_key,
  FB_APP_ID: client.client_info.mobilesdk_app_id,
  FB_SENDER_ID: gs.project_info.project_number,
  FB_STORAGE_BUCKET: gs.project_info.storage_bucket ?? '',
};
writeFileSync(out, JSON.stringify(env, null, 2) + '\n');
console.log(`yazildi: ${out} (proje ${projectId})`);
