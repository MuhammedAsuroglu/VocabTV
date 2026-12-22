# Prompt 01 - Kimlik doğrulama ve rol yönlendirmesi

- **Tarih:** 2026-12-22
- **Araç / model:** Claude Code (Claude Opus 5.5)
- **Dayandığı belgeler:** 03, 04 (`users`, `user_settings`), 05, 06, `modules/kimlik-dogrulama.md`
- **Gereksinimler:** FR-01 … FR-07, FR-13
- **Beklenen çıktı:** model, repository (soyut + Firebase), provider, yönlendirici, 4 kimlik ekranı, 4 rol ana sayfa kabuğu, testler

## Prompt
```
docs/modules/kimlik-dogrulama.md modülünü uygula. Kurallar docs/03 (katmanlar), docs/05 (durumlar, tasarım)
ve docs/06 (roller, kayıt kuralı) belgelerinde. Ayrıntılar:

Modeller ve çekirdek
- core/roles.dart: enum AppRole {admin, teacher, student, observer}; her biri için Türkçe etiket, ana adres
  (/admin, /teacher, /student, /observer) ve selfRegisterable (yalnızca student, observer).
  Bilinmeyen rol metni null döner (sessizce student sayma: yetki hatası olur).
- models/app_user.dart: uid, email, displayName, role, active, level. fromMap/toMap; Firestore alan adları yalnızca burada.
- core/auth_errors.dart: Firebase hata kodlarını Türkçe mesaja çeviren saf fonksiyon
  (invalid-credential, wrong-password, user-not-found, email-already-in-use, invalid-email, weak-password,
  too-many-requests, network-request-failed, user-disabled; bilinmeyen -> genel mesaj).
- core/validators.dart: e-posta, şifre (>=8, harf + rakam), ad (2-60) doğrulayıcıları; hata metni ya da null.

Veri erişimi
- repositories/auth_repository.dart: soyut AuthRepository: authStateChanges() (Stream<String?> uid),
  signIn, register(email, password, displayName, role), signOut, sendPasswordReset, loadProfile(uid).
  Hata için AuthFailure(code, message) fırlat.
- repositories/firebase_auth_repository.dart: FirebaseAuth + FirebaseFirestore ile uygulama. register:
  Auth hesabı -> users/{uid} ve user_settings/{uid} tek WriteBatch; batch başarısızsa Auth kullanıcısını sil.
  Zamanlar serverTimestamp.
- services/firebase_service.dart + core/firebase_config.dart: demo-vocabtv-ders projesi, USE_EMULATOR
  dart-define (varsayılan true), Android'de 10.0.2.2, diğerlerinde localhost; auth 9099, firestore 8080.

Durum ve yönlendirme
- providers/auth_provider.dart: ChangeNotifier. status: unknown | signedOut | loadingProfile | signedIn.
  Profil yoksa ya da active=false ise oturumu kapat ve kullanıcıya gösterilecek mesajı sakla.
  busy ve errorMessage alanları; işlem sürerken ikinci çağrıyı yok say.
- router/app_router.dart: go_router; refreshListenable = AuthProvider. redirect saf bir fonksiyon olsun
  (test edilebilir): unknown/loadingProfile -> /splash; signedOut ve korumalı adres -> /login;
  signedIn ve /login|/register|/splash -> rol ana adresi; rol öneki uymuyorsa rol ana adresi.

Ekranlar (screens/auth, screens/home)
- splash, login, register (rol seçimi: SegmentedButton Öğrenci/Veli), forgot_password, role_home
  (rol başlığı, kullanıcı adı, bu rol için planlanan modüllerin listesi ve "Çıkış yap").
- Form doğrulama istemcide; hata kutusu formun altında; işlem sürerken buton kilitli + gösterge.
- En fazla 560 px genişlik, kaydırılabilir form.

Testler (Firebase'siz, sahte repository ile)
- router redirect birim testleri (oturumsuz, rol uyumsuz, giriş sonrası).
- login: boş alan hatası (repo çağrılmaz), başarılı giriş -> öğrenci ana sayfası, hatalı şifre -> Türkçe mesaj.
- register: şifreler uyuşmuyor hatası.
- auth_errors ve validators birim testleri.
flutter analyze temiz, flutter test geçmeli.
```

## İnceleme notları (insan)
- Bkz. `09-prompt-kaydi.md`.
