# Modül: Kimlik Doğrulama

**Gereksinimler:** FR-01 … FR-07 · **Prompt:** `prompts/01-kimlik-dogrulama.md` · **Durum:** Bitti (FR-07 ekranı planlı)

## Amaç ve kapsam
Kullanıcının kayıt olması, giriş/çıkış yapması, oturumun hatırlanması, şifre sıfırlama ve girişten
sonra rolüne göre doğru ana sayfaya gitmesi. Kapsam dışı: sosyal giriş (Google), e-posta doğrulama
zorunluluğu (yol haritasında).

## Veri modelleri
- `AppUser` (`lib/models/app_user.dart`): `uid, email, displayName, role (AppRole), active, level?`.
  `fromMap/toMap` Firestore alan adlarını tek yerde tutar.
- `AppRole` (`lib/core/roles.dart`): `admin, teacher, student, observer`; `homePath`, `label`,
  `selfRegisterable` (sadece student/observer `true`).

## Koleksiyonlar
`users` (oluştur, oku), `user_settings` (oluştur). Ayrıntı 04.

## Ekranlar
| Ekran | Davranış |
|---|---|
| Açılış `/splash` | Logo + yükleniyor. Yönlendirici durumu çözünce kendiliğinden geçer. |
| Giriş `/login` | E-posta, şifre (göster/gizle), "Giriş yap", "Şifremi unuttum", "Hesabın yok mu? Kayıt ol". İşlem sürerken buton kilitli + gösterge. |
| Kayıt `/register` | Ad soyad, e-posta, şifre, şifre tekrar, rol seçimi (Öğrenci / Veli). Başarılı olunca rol ana sayfası. |
| Şifremi unuttum `/forgot-password` | E-posta → "Bağlantı gönderildi" mesajı (her durumda aynı). |

## İş kuralları ve validasyon
- E-posta biçimi kontrolü; boş alan yok.
- Şifre ≥ 8 karakter, en az bir harf ve bir rakam; iki şifre aynı olmalı.
- Ad soyad 2–60 karakter, baş/son boşluk kırpılır.
- Kayıtta rol yalnızca `student` / `observer`. Kural da aynı şeyi zorlar.
- Profil yazımı başarısızsa Auth hesabı silinir (yarım hesap kalmaz).
- Profili bulunamayan ya da `active == false` kullanıcı oturumu kapatılır ve mesaj gösterilir.

## Backend iletişimi
`AuthRepository` (soyut) → `FirebaseAuthRepository`:
`authStateChanges()`, `signIn`, `register`, `signOut`, `sendPasswordReset`, `loadProfile(uid)`.
Firebase hata kodları `core/auth_errors.dart` ile Türkçeye çevrilir (`invalid-credential`,
`email-already-in-use`, `weak-password`, `too-many-requests`, `network-request-failed`…).

## Yetkilendirme
- Yönlendirici `redirect` (03, 06): korumalı adresler oturum ister; rol öneki (`/admin`, `/teacher`,
  `/student`, `/observer`) role uymuyorsa kendi ana sayfasına döner.
- Firestore: `users` oluşturma kuralı (06 "Kayıt").

## Hata yönetimi
Hata mesajı formun altında kırmızı kutuda; ağ hatasında "İnternet bağlantını kontrol et".
Yükleniyor sırasında tekrar basma engellenir.

## Diğer modüllerle ilişki
Bütün modüller `AuthProvider.user` (rol, uid) kullanır. Rol yönetimi modülü `role/active` alanlarını değiştirir.

## Test senaryoları
| Kimlik | Senaryo | Test |
|---|---|---|
| T-AUTH-1 | Boş e-posta/şifreyle giriş butonu hata gösterir, repository çağrılmaz | `test/login_screen_test.dart` |
| T-AUTH-2 | Doğru bilgiyle giriş → öğrenci ana sayfası | `test/login_screen_test.dart` |
| T-AUTH-3 | Hatalı şifre → Türkçe hata mesajı | `test/login_screen_test.dart` |
| T-AUTH-4 | Kayıt: şifreler uyuşmuyor → hata | `test/register_screen_test.dart` |
| T-AUTH-5 | Öğrenci `/admin` adresine giderse `/student`'a döner | `test/router_redirect_test.dart` |
| T-AUTH-6 | Oturum yokken korumalı adres → `/login` | `test/router_redirect_test.dart` |
| T-AUTH-7 | Kendine `admin` rolüyle profil yazmak kuralda reddedilir | `firebase/tests/rules.test.mjs` |
| T-AUTH-8 | Pasif kullanıcı kendi verisini okuyamaz | `firebase/tests/rules.test.mjs` |
