# Prompt 08 - Sınıf ve ödev: öğretmen ve öğrenci tarafı

- **Tarih:** 2026-12-25
- **Araç / model:** Claude Code (Opus 5.5 planladı, Opus alt ajan uyguladı)
- **Dayandığı belgeler:** 03 ("Modül sözleşmesi"), 04, 05 (ekran 13-19), 06, `modules/sinif-ve-odev.md`
- **Gereksinimler:** FR-40…FR-44, NFR-01, NFR-03, NFR-04
- **Koleksiyonlar:** classes, class_members, invite_codes, assignments, assignment_progress, word_packs,
  notifications (yalnızca oluşturma)

## Prompt
```
Rol: uygulayici. Repo C:\Dev\VocabTV-Flutter. Baska iki ajan ayni anda baska modulleri yaziyor; ONCE kendi
worktree'ini ac: git -C C:\Dev\VocabTV-Flutter worktree add C:\Dev\VocabTV-Flutter-sinif -b sinif
ve SADECE orada calis.

Once oku: docs/03 (ozellikle "Modul sozlesmesi"), docs/04, docs/05 (ekran 13-19), docs/06 (ozel durumlar: kodla
katilma), docs/modules/sinif-ve-odev.md, firebase/firestore.rules (classes, class_members, invite_codes,
assignments, assignment_progress, word_packs, notifications; alan listeleri DOGRULUK KAYNAGI) ve
firebase/tests/rules.test.mjs'teki "sinif ve kod" testleri (kodla katilmanin kurallarca beklenen yazma sirasi).

Ogretmen ekranlari: 15 Ogretmen ana sayfa (siniflar ozeti, son odevler), 16 Sinif olustur/duzenle/sil (silmede
uyelik/odev/kodlari WriteBatch ile temizle; ConfirmDialog), 17 Sinif detayi (ogrenciler, odevler, katilma kodu
olustur/yenile/kapat, ogrenciyi siniftan cikar), 18 Odev olustur/duzenle/sil (kelime paketi secerek ya da yeni paket:
word_packs; teslim tarihi; olusturunca sinif ogrencilerine notifications), 19 Sinif raporu (her ogrenci icin odev
ilerlemesi; assignment_progress).
Ogrenci ekranlari: 13 Sinifa katil (6 haneli kod; kurallarin bekledigi sekilde class_members olustur; hatali/kapali
kod icin anlasilir Turkce mesaj), 14 Odevlerim (siniflarimdaki odevler, ilerleme; odev detayi: paketteki kelimeler,
"bildiklerim" sayisi known_words'ten okunur ve assignment_progress guncellenir).
Kod uretimi: 6 karakter, karistirilan harfler (0/O, 1/I) yok; ayni kod varsa yeniden dene (var olan kodun ustune
yazmak kuralda reddediliyor).

Kurallar:
- Katman: ekran -> provider (gerekirse) -> repository (lib/repositories/) -> Firestore. Her liste/okuma ekraninda
  yukleniyor/hata/bos durumu. Eylem dugmeleri PermissionProvider.can(...) ile.
- Belge kimlikleri ve alanlar docs/04 + kurallarla birebir. Kuralda eksik/yanlis gordugun yer olursa
  firestore.rules'a DOKUNMA, raporla.
- Sadece kendi dosyalarin: lib/screens/teacher/, lib/screens/classes/, ilgili lib/models/, lib/repositories/,
  lib/providers/ dosyalari, lib/router/routes_teacher.dart, routes_student.dart'ta SADECE /student/join ve
  /student/assignments girdileri (baska ajan ayni dosyanin diger girdilerini yaziyor; kucuk tut), test/ altinda
  kendi testlerin. pubspec, app.dart, role_shell, diger dosyalar: dokunma, raporla.
- Testler (FakeFirebaseFirestore + pump_app): sinif CRUD, kod uretme/cakisma, kodla katilma (gecerli/hatali/kapali),
  odev olusturunca bildirimler, ilerleme hesabi, her ekranin bos + dolu durumu, ogrenci ogretmen ekranina gidemez.
- Yorumlar Turkce ASCII; arayuz Turkce; Altyazi temasi; 360 px ve 1000 px genislikte tasma yok.
- Kendi dalinda kucuk Turkce mesajli commit'ler (dosyalari tek tek; Co-Authored-By YOK; push YOK; git add . / stash /
  reset YOK).
Bitti: worktree'de flutter analyze temiz, flutter test hepsi geciyor.
Rapor (en fazla 300 kelime): commit listesi, ekran->dosya->rota tablosu, test sayisi, gereken bilesik indeksler,
kurallarda gordugun sorunlar, eksik biraktigin.
```

## İnceleme notları (insan)
- Ayrı git çalışma kopyasında (`sinif` dalı) yazıldı, 5 commit; `main`'e birleştirildi (`0eaae1b`).
- `snapshots().first` telefondaki önbellekten eksik gelebiliyor: ödev formunda sınıflar eksik listelenir, kod
  yenilemede eski kod silinmeden geçerli kalabilirdi → tek seferlik okumalar `get()` oldu (`40f8114`).
- Ödev/sınıf silinince ilerleme kayıtları öksüz kalıyordu; kural ve silme sırası düzeltildi. Ödev artık yalnız
  öğretmenin kendi bölümüne bağlanır (`7664346`).
- Kelime paketi ödeve bölüm olarak bağlanır (04 #16); paket bölümleri kütüphanede gizli. İki modülde ayrı yazılmış
  bölüm/kelime modelleri tek modele indirildi (`b4e88b7`).
