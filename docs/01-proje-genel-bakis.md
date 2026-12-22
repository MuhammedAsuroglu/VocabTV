# 01 - Proje Genel Bakış

## Proje
**VocabTV (Flutter)** — dizi/film altyazılarından ve metinlerden İngilizce kelime çıkarıp CEFR seviyesine
(A1–C2) göre ayıran, kelimeleri tekrar (aralıklı tekrar / SRS) ile öğreten, öğretmen–öğrenci–veli
rollerini destekleyen çevrim içi bir mobil uygulama.

İnönü Üniversitesi *Mobil Yazılım Geliştirme* dersi dönem projesidir. Projenin kökeni, Google Play'de
yayında olan VocabTV uygulamasıdır (Capacitor + JavaScript, tek kullanıcılı, çevrim dışı). Bu repo onun
**Flutter + Firebase** ile, çok kullanıcılı ve rol tabanlı olarak yeniden kurulmuş hâlidir.
Kod sıfırdan yazılır; mevcut uygulamanın yalnızca **mantığı** (metin temizleme, kelime çıkarma,
seviye bulma, tekrar zamanlaması) Dart'a taşınır.

## Problem
Dizi izleyerek İngilizce öğrenen biri, bir bölümde hangi kelimeleri bilmediğini izlemeden önce
göremez. Öğretmen de sınıfına verdiği bir bölümün kelime yükünü ve öğrencilerin ilerlemesini
takip edemez.

## Çözüm
1. Kullanıcı bir altyazı dosyası (.srt / .vtt) ya da düz metin seçer.
2. Metin **telefonda** cümlelere ve kelimelere ayrılır, her kelimenin CEFR seviyesi bulunur.
3. Buluta yalnızca **kelime listesi + sayılar** gider (altyazı metni gitmez, bkz. Kısıtlar).
4. Öğrenci bilmediği kelimeleri kaydeder, tekrar ekranında çalışır; ilerlemesi buluta yazılır.
5. Öğretmen sınıf kurar, bölümü ödev olarak verir, sınıf raporunu görür.
6. Veli, bağlandığı öğrencinin ilerlemesini **yalnızca görüntüler**.
7. Admin kullanıcıları, rolleri, sözlüğü ve çevirileri yönetir.

## Hedef kullanıcılar ve roller
| Rol | Kim | Ana iş |
|---|---|---|
| `admin` | Sistem yöneticisi | Kullanıcı/rol yönetimi, sözlük ve çeviri yönetimi, denetim kaydı |
| `teacher` | İngilizce öğretmeni | Sınıf, ödev, sınıf raporu (modül yöneticisi) |
| `student` | Öğrenen | Bölüm ekleme, kelime kaydetme, tekrar, kendi istatistikleri (standart kullanıcı) |
| `observer` | Veli / gözlemci | Bağlı öğrencinin ilerlemesini salt okunur görme |

Ayrıntı: `06-kimlik-dogrulama-yetkilendirme.md`.

## Hedefler
- Ders şartları: en az 15 koleksiyon, en az 15 ekran, Firebase backend, kimlik doğrulama,
  rol bazlı yetkilendirme (kurallar backend'de de), Android'de çalışan uygulama, PDD belgeleri.
- VocabTV'nin metin işleme mantığı Dart'ta **aynı çıktıyı** versin (aynı altın örneklerle test edilir).
- Kullanıcı (öğrenci) kodun yaklaşık yarısını kendisi yazarak öğrenir (bkz. `07-yol-haritasi.md`, "SEN YAZ" işaretleri).

## Hedef olmayanlar (bu dönem)
- Mevcut uygulamanın tüm özellikleri (düello, arkadaşlar, reklam, YouTube izleme, çok dilli kurslar).
- Sunucuda çeviri servisi çağırmak (çeviriler admin/öğretmen tarafından girilir ya da tohum veriden gelir).
- Play Store'a yayın.

## Başarısızlık sayılacak durumlar (anti-hedefler)
- Yetkinin sadece butonları gizleyerek yapılması (Firestore kuralları şart).
- Altyazı/transkript metninin buluta, repoya ya da hata raporlarına girmesi (telif).
- Yayındaki VocabTV'nin Firebase projesine (`vocabtv`) dokunulması — gerçek kullanıcılar var.
- Belgelerle kodun birbirinden kopması (her mimari değişiklikte belge güncellenir).

## Kısıtlar
- **Telif:** Altyazı metni yalnızca cihazda işlenir. Firestore'a kelime (lemma), sayı ve seviye gider.
- **Ayrı Firebase projesi:** Geliştirme Firebase Emulator Suite ile `demo-vocabtv-ders` projesinde yapılır.
  Gerçek bir ders projesi açılınca yalnızca `lib/core/firebase_config.dart` ve `.firebaserc` değişir.
- **Paket adı:** `io.github.muhammedasuroglu.vocabtv_flutter` (yayındaki `com.vocabtv.app` DEĞİL).
- **Public repo:** anahtar, imza dosyası, kişisel veri, telifli metin girmez.
- **Süre:** Final teslimi ~4 Ocak 2027, tek kişi.

## Varsayımlar (kullanıcı değiştirebilir)
- **İçerik girişi:** .srt/.vtt/metin telefonda seçilir, Dart çekirdeği kelimeleri çıkarır, buluta
  sadece kelime listesi ve ilerleme gider. (Alternatif: bilgisayardaki Python araçlarıyla hazırlanıp
  yüklenen hazır veri. Bu varsayım kullanıcı onayı beklemeden seçildi; değişirse 02, 04 ve modül belgeleri güncellenir.)
- Sözlük (lexicon) ve temel çeviriler, admin tarafından tohum veri olarak yüklenir.
- Uygulama dili Türkçe; öğrenilen dil İngilizce.

## Belge haritası
| Belge | İçerik |
|---|---|
| 02 | İşlevsel ve işlevsel olmayan gereksinimler (FR/NFR numaralı) |
| 03 | Teknik mimari, klasör düzeni, katmanlar |
| 04 | Veritabanı: 18 koleksiyon, alanlar, ilişkiler |
| 05 | UI/UX kuralları, ekran listesi, durumlar |
| 06 | Kimlik doğrulama, roller, yetki matrisi, Firestore kuralları |
| 07 | Yol haritası (yapılan %25 + sıralı kalan iş) |
| 08 | İzlenebilirlik: gereksinim → modül → prompt → kod → test |
| 09 | Prompt kaydı: hangi prompt, ne zaman, hangi commit |
| `modules/` | Modül bazlı gereksinimler |
| `prompts/` | Yapay zekâya verilen promptların tam metni |
