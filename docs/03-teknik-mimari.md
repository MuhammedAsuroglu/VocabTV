# 03 - Teknik Mimari

## Teknolojiler
| Katman | Seçim | Neden |
|---|---|---|
| Uygulama | Flutter 3.47 / Dart 3.13 | Ders şartı; Android + iOS tek kod |
| Durum yönetimi | `provider` (ChangeNotifier) | Hocanın `providers/` düzeni; öğrenmesi en kolay seçenek |
| Yönlendirme | `go_router` | Adres bazlı yönlendirme + `redirect` ile rol koruması tek yerde |
| Kimlik | Firebase Authentication (e-posta/şifre) | Ders şartı; emülatörle denenebilir |
| Veri | Cloud Firestore | Koleksiyon/doküman; güvenlik kuralları backend yetkisi sağlar |
| Backend yetki | `firebase/firestore.rules` | Rol ve sahiplik kontrolü sunucu tarafında |
| Yerel geliştirme | Firebase Emulator Suite, proje `demo-vocabtv-ders` | Gerçek proje/anahtar gerekmez, yayındaki `vocabtv` projesine dokunulmaz |
| Kural testleri | Node + `@firebase/rules-unit-testing` | Kurallar emülatörde gerçekten denenir |

## Katmanlar ve bağımlılık yönü
```
screens / widgets  ->  providers  ->  repositories  ->  services (Firebase SDK)
        \                  \               \
         ------------------- models / core (saf Dart, Flutter'a bağımlı değil) ------
```
- **core/**: saf mantık (metin işleme, tema sabitleri, rol tanımları, hata çevirisi, doğrulayıcılar). Flutter/Firebase
  import etmez (istisna: `theme.dart` Material renkleri, `firebase_config.dart` platform tespiti için `foundation`).
  Birim testleri cihazsız çalışır.
- **models/**: veri sınıfları + `fromMap`/`toMap`. Firestore alan adları burada tek yerde.
- **services/**: Firebase SDK'nın ince sarmalayıcısı (`FirebaseAuth`, `FirebaseFirestore` örnekleri).
- **repositories/**: soyut arayüz + Firebase uygulaması. Ekranlar Firebase'i doğrudan görmez;
  testte sahte (fake) repository verilir.
- **providers/**: ekran durumu (`AuthProvider` vb.), repository'yi çağırır, `notifyListeners`.
- **screens/**: her ekran kendi klasöründe; iş kuralı içermez, provider'ı çağırır.
- **widgets/**: ortak parçalar (`LoadingView`, `ErrorView`, `EmptyView`, `AsyncBody`, `AppButton`).

Kural: Bir ekran `cloud_firestore` veya `firebase_auth` import ederse mimari ihlalidir.

## Klasör düzeni
```
lib/
  main.dart                  # Firebase baslat, provider'lari kur, uygulamayi ac
  app.dart                   # MaterialApp.router + tema
  core/
    firebase_config.dart     # proje kimligi, emulator ayari
    theme.dart               # Altyazi tasarim kimligi
    roles.dart               # AppRole + yetki matrisi (istemci tarafi kopya)
    auth_errors.dart         # Firebase hata kodu -> Turkce mesaj
    text/                    # VocabTV text.js karsiligi (saf Dart)
  models/                    # AppUser, ...
  services/                  # FirebaseService
  repositories/              # AuthRepository (soyut) + FirebaseAuthRepository
  providers/                 # AuthProvider
  router/app_router.dart     # adresler + rol korumasi (redirect)
  screens/
    auth/                    # splash, login, register, forgot_password
    home/                    # rol bazli ana ekran kabugu
  app.dart                   # repository disaridan verilir (testte sahte)
  widgets/                   # state_views (durumlar), form_shell (form cercevesi, hata kutusu, mesgul buton)
test/                        # birim + widget testleri (Firebase'siz, sahte repository ile)
firebase/
  firebase.json, .firebaserc, firestore.rules, firestore.indexes.json
  seed/roles.json            # rol-yetki matrisi tohum verisi
  tests/                     # kural testleri (Node)
docs/                        # PDD belgeleri
```

## Önemli akışlar

### Açılış
`main()` → `Firebase.initializeApp(demo seçenekleri)` → emülatör açıksa `useAuthEmulator/useFirestoreEmulator`
→ `AuthProvider` `authStateChanges` dinler → kullanıcı varsa `users/{uid}` okunur → `go_router.redirect`
rol ana sayfasına yönlendirir.

### Rol koruması
`app_router.dart` içindeki `redirect` tek kapıdır: oturum yoksa `/login`; oturum var ama profil
yükleniyorsa `/splash`; kullanıcı `/admin/...` adresine girmeye çalışıp rolü `admin` değilse kendi ana
sayfasına döner. Aynı kural Firestore'da da vardır (06).

### Metin işleme (cihazda)
Dosya seç → `TextPipeline.toSentences` (core/text) → (planlı) `Lexicon.summarize` → kelime listesi
+ seviye dağılımı → Firestore `episodes` + `episode_words`. Metin bellekte kalır, yazılmaz.

## Ortam ayarları
- Varsayılan: emülatör (`demo-vocabtv-ders`). Gerçek ders projesi: `flutter run --dart-define-from-file=firebase_ders.env.json`
  (dosya `.gitignore`'da, üretimi `07` Adım 1). Bu dosya verilince emülatör kapanır; ikisi birlikte istenirse `USE_EMULATOR=true`.
  Proje kimliği `vocabtv` ise uygulama açılmaz (`checkProjectAllowed`).
- Android emülatöründen bilgisayardaki Firebase emülatörüne adres `10.0.2.2`; diğer platformlarda `localhost`.

## Kodlama standartları
- `flutter analyze` temiz; `flutter_lints` kuralları.
- Dosya adı `snake_case.dart`, sınıf `PascalCase`, özel alan `_camelCase`.
- Kod yorumları Türkçe ve ASCII (ş/ğ yok), "neden"i anlatır; arayüz metinleri Türkçe karakterli.
- Firestore alan adları yalnızca `models/` içinde yazılır.
- Her yeni ekran: yükleniyor / hata / boş durumu `AsyncBody` ile.
- Her yeni koleksiyon: 04'e satır, `firestore.rules`'a kural, kural testine en az bir izin + bir ret.
