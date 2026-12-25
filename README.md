# VocabTV – Flutter

İnönü Üniversitesi *Mobil Yazılım Geliştirme* dersi dönem projesi.

Dizi/film altyazılarından ve metinlerden İngilizce kelime çıkarıp CEFR seviyesine (A1–C2) göre ayıran,
aralıklı tekrarla öğreten, **öğretmen – öğrenci – veli – yönetici** rollerini destekleyen çevrim içi mobil uygulama.
Google Play'deki VocabTV uygulamasının Flutter + Firebase ile, çok kullanıcılı olarak yeniden kurulmuş hâli.
Geliştirme **PDD (Prompt Driven Development)** ile yapılır: önce belge, sonra prompt, sonra kod ve test.

## Belgeler (PDD)
| Belge | İçerik |
|---|---|
| [01 Genel bakış](docs/01-proje-genel-bakis.md) | Problem, roller, hedefler, kısıtlar, varsayımlar |
| [02 Gereksinimler](docs/02-islevsel-gereksinimler.md) | Numaralı FR / NFR listesi ve durumları |
| [03 Mimari](docs/03-teknik-mimari.md) | Katmanlar, klasörler, akışlar, kodlama standartları |
| [04 Veritabanı](docs/04-veritabani-tasarimi.md) | 22 Firestore koleksiyonu, alanlar, ilişki şeması |
| [05 UI/UX](docs/05-ui-ux-kurallari.md) | Tasarım kimliği, durumlar, 32 ekranlık liste |
| [06 Yetkilendirme](docs/06-kimlik-dogrulama-yetkilendirme.md) | Roller, yetki matrisi, backend kuralları |
| [07 Yol haritası](docs/07-yol-haritasi.md) | Yapılan ve kalan iş, "kendin yaz" parçaları |
| [08 İzlenebilirlik](docs/08-izlenebilirlik.md) | Gereksinim → prompt → kod → test |
| [09 Prompt kaydı](docs/09-prompt-kaydi.md) | Hangi prompt hangi commit'i üretti, doğrulama sonuçları |
| [modules/](docs/modules) · [prompts/](docs/prompts) | Modül gereksinimleri · promptların tam metni |

## Durum (25 Aralık 2026, ~%75)
32 ekran, 22 Firestore koleksiyonu, 4 rol. Çalışanlar:
- **Öğrenci:** altyazıdan bölüm ekleme, kelimeler (seviye, anlam), aralıklı tekrar, istatistik, sınıfa katılma, ödevler.
- **Öğretmen:** sınıf ve katılma kodu, bölüm ya da kelime paketinden ödev, sınıf raporu.
- **Veli:** öğrencinin verdiği kodla bağlanma, salt okunur ilerleme.
- **Yönetici:** kullanıcı ve rol yönetimi, yetki matrisi, sözlük/çeviri, denetim kaydı.

Yetkiler hem ekranda hem Firestore kurallarında uygulanır. Kalanlar: [07 Yol haritası](docs/07-yol-haritasi.md).

## Çalıştırma
Gerekenler: Flutter 3.47+, Node 20+, Java 17+ (Firebase emülatörü için), Firebase CLI (`npm i -g firebase-tools`).

```
# 1) Firebase emulatorleri (ayri terminal) - gercek projeye baglanmaz
cd firebase
npm install
npm run emulators

# 2) Rolleri ve deneme hesaplarini yukle (baska terminal)
cd firebase
npm run seed

# 3) Uygulama (Android emulatoru)
flutter pub get
flutter run
```

Deneme hesapları (yalnızca emülatörde geçerli, şifre `Deneme1234`):
`admin@vocabtv.test`, `ogretmen@vocabtv.test`, `ogrenci@vocabtv.test`, `veli@vocabtv.test`.

Gerçek ders projesine (`vocabtv-ders`) bağlı çalıştırmak için `flutter run --dart-define-from-file=firebase_ders.env.json`.
Bu dosya istemci anahtarı içerdiği için repoda yok; nasıl üretildiği [07 Adım 1](docs/07-yol-haritasi.md)'de.

Gerçek telefonda emülatöre bağlanmak için: `flutter run --dart-define=EMULATOR_HOST=<bilgisayarın yerel IP'si>`.

## Testler
```
flutter analyze
flutter test               # birim + widget (Firebase'siz, sahte repository)
cd firebase && npm test    # Firestore kural testleri (emulatoru kendisi acar)
```

Uçtan uca (Android emülatörü + gerçek kurallar): Firebase emülatörü açık ve tohum yüklüyken (Çalıştırma 1–2).
Testler veri yazar; gerçek projeye bağlanmayı reddeder.
```
flutter test integration_test/app_test.dart -d emulator-5554
```

## Kısıtlar
- Yayındaki VocabTV'nin Firebase projesi kullanılmaz; geliştirme `demo-vocabtv-ders` emülatör projesinde.
- Altyazı / transkript metni buluta ve repoya girmez; buluta yalnızca kelime listesi ve ilerleme gider.
- Paket adı: `io.github.muhammedasuroglu.vocabtv_flutter`.
