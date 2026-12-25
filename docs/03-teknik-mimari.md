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
  router/app_router.dart     # rol korumasi (authRedirect) + rotalarin birlesimi
  router/role_tabs.dart      # rol -> kabuk sekmeleri
  router/routes_<rol>.dart   # modul rotalari (student, teacher, observer, admin, common)
  screens/
    auth/                    # splash, login, register, forgot_password
    home/                    # rol bazli ana ekran kabugu
  app.dart                   # repository disaridan verilir (testte sahte)
  widgets/                   # state_views, form_shell, role_shell, page_body, firestore_list_view, confirm_dialog, show_message
test/                        # birim + widget testleri (Firebase'siz, sahte repository ile)
firebase/
  firebase.json, .firebaserc, firestore.rules, firestore.indexes.json
  seed/roles.json            # rol-yetki matrisi tohum verisi
  tests/                     # kural testleri (Node)
docs/                        # PDD belgeleri
```

## Modül sözleşmesi (prompt 05; modül ajanları buna uyar)
- **AppServices** (`lib/services/app_services.dart`): `db` (FirebaseFirestore) + `auth` (AuthRepository). Kökte
  `Provider` ile verilir. Ortak kayıt dosyası yok: ekran/provider repository'sini kendisi kurar:
  `XRepository(context.read<AppServices>().db)`. Testte `FakeFirebaseFirestore`.
- **Repository deseni** (`user_repository.dart` örnek): yapıcıda `FirebaseFirestore`; koleksiyon adı
  `core/collections.dart` (`Collections.x`), alan adları modelde (`fromMap`/`toMap`, `static const fAlan`).
  Alanlar `firestore.rules` `keys().hasOnly` listeleriyle BİREBİR; testte `test/helpers/rules_source.dart`
  (`ruleCreateKeys`, `ruleUpdateKeys`) ile karşılaştır.
- **PermissionProvider**: `context.watch<PermissionProvider>().can(Collections.x, Op.create)`; matris
  yüklenmeden/yoksa `false` (varsayılan ret). Yalnızca düğme gizler; asıl koruma kurallarda.
- **Rotalar**: her modül yalnız kendi `routes_<rol>.dart` dosyasını değiştirir. `xBranches()` = kabuk sekmeleri
  (sıra `role_tabs.dart` ile aynı, test denetler; sekme sayfası Scaffold/AppBar KURMAZ), `xPages()` = kabuk dışı
  tam sayfalar (kendi Scaffold + AppBar, `context.push` ile açılır). Ortak adresler `routes_common.dart`;
  yeni ortak adres `*PathRoles` tablosuna da eklenir, yoksa `authRedirect` ana sayfaya döndürür.
  Yer tutucu: `UnderConstruction(title:, fullPage:)`; ana sayfa yer tutucusu `RoleHomeScreen`.
- **Ortak bileşenler**: `PageBody(child, wide: false, scrollable: false, padding)` (560 px / geniş 1100 px),
  `FirestoreListView<T>(stream: () => repo.watchX(), itemBuilder:, filter:, header:, emptyMessage:,
  emptyActionLabel:, onEmptyAction:, wide:)` (stream bir fabrika; sorgu değişirse yeni `Key`),
  `showConfirmDialog(context, title:, message:) -> Future<bool>`, `showMessage(context, metin)`,
  `showError(context, hata)` (ham hata gösterilmez).
- **Test**: `pumpApp(tester, role: AppRole.student, size: kPhoneSize | kTabletSize, location:, db:)` girişli
  uygulamayı roller tohumlu `FakeFirebaseFirestore` ile kurar; `app.db`, `app.go()`, `app.push()`, `testUser(rol)`.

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
