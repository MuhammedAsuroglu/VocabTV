# Prompt 04 - Gerçek Firebase ders projesine bağlanma

- **Tarih:** 2026-12-23 / 2026-12-25
- **Araç / model:** Claude Code (Opus 5.5)
- **Dayandığı belgeler:** 01 (kısıtlar: public repo, ayrı Firebase projesi), 03, 06, 07 Adım 1
- **Gereksinimler:** FR-01, FR-03, FR-04, FR-06, FR-12, NFR-01
- **Beklenen çıktı:** uygulamanın `vocabtv-ders`'e bağlanması, kuralların ve rol matrisinin yüklenmesi,
  Android emülatöründe gerçek kayıt/giriş denemesi

## Prompt
```
Firebase'de vocabtv-ders projesini açtım. E-posta/Şifre girişini etkinleştirdim, Firestore'u eur3 konumunda
üretim modunda oluşturdum. docs/07-yol-haritasi.md Adım 1'in kalanını (4-7) yap: flutterfire configure,
firebase_options bağlantısı, kuralların vocabtv-ders'e yüklenmesi ve başlangıç verisi. Yayındaki vocabtv
projesine dokunma. Giriş gereken yerde bana komutu ver. Sonra uygulamayı Android emülatöründe çalıştırıp
kayıt ve girişi gerçek Firebase ile dene.
```

## İnceleme notları (insan)
- `flutterfire configure` yerine Firebase CLI kullanıldı: flutterfire istemci anahtarını repoya yazıyordu, repo
  public. Ayar `--dart-define-from-file=firebase_ders.env.json` ile geliyor (`.gitignore`'da). Ayar dosyası yoksa
  uygulama emülatörde çalışıyor, testler etkilenmiyor.
- Yayındaki projeye yanlışlıkla bağlanmaya karşı iki kontrol var: uygulama `vocabtv` kimliğini reddediyor
  (`checkProjectAllowed`); `make_env.mjs` ve `seed_ders.mjs` de başka projenin dosyası/anahtarı verilirse duruyor.
- Gerçek projede bilinen şifreli deneme hesabı açılmadı. İlk admin: kullanıcı uygulamadan kendi şifresiyle
  öğrenci olarak kayıt oldu, `seed_ders.mjs --role` ile admin yapıldı (rol değişikliği `audit_logs`'a da yazılıyor).
- Deneme: kayıt sonrası `users` (rol student, aktif, e-posta eşleşiyor) ve `user_settings` belgeleri yönetici
  SDK ile okunarak kontrol edildi; admin rolünden sonra yeniden girişte "VocabTV · Yönetici" ekranı açıldı.
  Yanlış şifre denemesi kullanıcıya verildi.
