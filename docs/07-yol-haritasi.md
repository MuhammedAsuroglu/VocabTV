# 07 - Yol Haritası

Final teslimi: **~4 Ocak 2027**. Bugün: 22 Aralık 2026. Yüzdeler işin tamamına göre kabaca tahmindir.

## Yapılan (~%25) — 22 Aralık 2026
| İş | Belge / prompt | Durum |
|---|---|---|
| PDD belgeleri: 01–09, 7 modül, 4 prompt + şablon | bu klasör | Bitti |
| Flutter iskeleti, Altyazı teması, durum bileşenleri | prompt 00 | Bitti |
| Giriş, kayıt, şifremi unuttum, açılış, oturum, 4 rol yönlendirmesi + ana sayfa kabukları | prompt 01 | Bitti |
| Firestore kuralları (22 koleksiyon), rol matrisi tohumu, emülatör kural testleri, tohum betiği | prompt 02 | Bitti |
| Metin çekirdeği: altyazı/metin → cümleler (VocabTV `text.js`), altın örnek testleri | prompt 03 | Bitti |

Doğrulandı: analyze temiz, 32 Flutter testi, 29 kural testi, Android debug APK derleniyor, web + emülatörde
kayıt/giriş/çıkış/rol koruması elle denendi. 25 Aralık: gerçek `vocabtv-ders` projesine bağlandı (Adım 1),
Android emülatöründe kayıt → profil + ayar belgeleri → admin rolü → yeniden giriş → Yönetici sayfası denendi.
**Denenmeyen:** iOS (ayrıntı `09-prompt-kaydi.md`).

## Kalan iş (sırayla)
Her adımda önce `prompts/` altına prompt yazılır (şablon: `prompts/_sablon.md`), sonra kod, test, `09`'a satır.

### Adım 1 — Gerçek Firebase ders projesi — BİTTİ (25 Aralık 2026)
Yapılanlar (tekrar kurmak gerekirse aynı sıra):
1. Konsolda `vocabtv-ders` projesi (yayındaki `vocabtv` DEĞİL), E-posta/Şifre girişi açık, Firestore `eur3` üretim modu. *(kullanıcı)*
2. Android uygulaması kaydı: `firebase apps:create android "VocabTV Ders Android" --package-name io.github.muhammedasuroglu.vocabtv_flutter --project vocabtv-ders`.
3. İstemci ayarı: `firebase apps:sdkconfig ANDROID <appId> --project vocabtv-ders --out <geçici>/gs.json`, sonra
   `node firebase/tools/make_env.mjs <geçici>/gs.json firebase_ders.env.json`. Çıktı `.gitignore`'da.
   **Karar:** `flutterfire configure` kullanılmadı; anahtarı (`firebase_options.dart`, `google-services.json`) repoya
   yazıyordu, repo public. Uygulama ayarı `--dart-define-from-file` ile alıyor; dosya yoksa emülatörde çalışıyor,
   yani repoyu klonlayan herkes yine çalıştırabilir. Uygulama `vocabtv` projesine bağlanmayı reddediyor (`checkProjectAllowed`).
4. Kurallar ve indeksler: `cd firebase && firebase deploy --only firestore:rules,firestore:indexes --project vocabtv-ders`.
5. Hizmet hesabı anahtarı: konsol → Proje ayarları → Hizmet hesapları → "Yeni özel anahtar oluştur" →
   `firebase/service-account-vocabtv-ders.json` (`.gitignore`'da). *(kullanıcı)*
6. Roller: `cd firebase && node seed/seed_ders.mjs`. İlk admin: önce uygulamadan öğrenci olarak kayıt ol,
   sonra `node seed/seed_ders.mjs --role <eposta> admin`. Öğretmen hesabı da aynı yolla verilir. Bilinen şifreli
   deneme hesabı gerçek projede AÇILMAZ.

### Adım 2 — Sözlük ve kelime çıkarma (~%15)
- `lexicon.js` → `lib/core/text/lexicon.dart` (`tokenize`, `lemmaOf`, `summarize`). VocabTV `data/cefr/lexicon.json`
  uygulamaya asset olarak (lisans notuyla). Altın örnekler VocabTV `mobile/tests/core.test.js`.
- Kütüphane, Bölüm ekle (.srt seç → özet → kaydet), Bölüm detayı. `episodes` + `episode_words` toplu yazma.

### Adım 3 — Kelime ve tekrar (~%15)
- `known_words`, `saved_words`; Kelime detayı; Kelimelerim (arama/süzgeç).
- `scheduler.js` → `lib/core/srs/scheduler.dart` + altın örnekler; Tekrar ekranı; `review_logs` + `daily_stats`.

### Adım 4 — Sınıf ve ödev (~%15)
- Öğretmen: sınıf oluştur/düzenle/sil, kod, sınıf detayı, ödev oluştur, sınıf raporu.
- Öğrenci: sınıfa katıl, ödevlerim, ödev ilerlemesi.

### Adım 5 — Veli, admin, bildirim, profil/ayarlar (~%15)
- Veli: kodla bağlan, öğrenci ilerlemesi (salt okunur).
- Admin: kullanıcı yönetimi, rol matrisi, sözlük/çeviri, denetim kaydı.
- Bildirimler, Profil, Ayarlar, İstatistiklerim.

### Adım 6 — Son (~%15)
- Android APK (`flutter build apk`), ekran görüntüleri, belge/kod tutarlılık kontrolü (08 tablosu), sunum.

## SEN YAZ — kendi yazacağın parçalar (kolaydan zora)
Kodun yaklaşık yarısını kendin yazıp öğrenmek istedin. Bunlar bilerek boş bırakıldı. Her biri için:
önce `prompts/_sablon.md`'den kendi "promptunu" (aslında iş tanımını) yaz, sonra kodu sen yaz,
yapay zekâyı sadece takıldığında ve kodu incelemek için kullan; `09`'a "elle yazıldı" diye not düş.

| # | Parça | Neden iyi bir başlangıç | Örnek alacağın dosya |
|---|---|---|---|
| 1 | `lib/core/srs/word_state.dart` (VocabTV `core/wordstate.js`, 28 satır) | Saf mantık, 4 küçük fonksiyon, testi kolay | `lib/core/text/text_pipeline.dart` + testi |
| 2 | Profil ekranı | Tek doküman okuma/yazma + form | `screens/auth/register_screen.dart` |
| 3 | Ayarlar ekranı (`user_settings`) | Aynı kalıp + `SegmentedButton` | `screens/auth/register_screen.dart` |
| 4 | Bildirimler listesi | İlk `StreamBuilder` + liste + boş durum | `widgets/state_views.dart` |
| 5 | Sınıfa katıl ekranı | Kural testli kod doğrulama, hata mesajları | `screens/auth/forgot_password_screen.dart` |
| 6 | `lib/core/srs/scheduler.dart` (VocabTV `core/scheduler.js`) | VocabTV'nin kalbi; altın örneklerle kendini sınarsın | `text_pipeline_test.dart` |

İpucu: bir Dart dosyasını JS'ten taşırken önce testi yaz (altın örnekler hazır), sonra testi geçirecek kodu.
