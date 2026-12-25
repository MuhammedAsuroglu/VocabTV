# Prompt 09 - Veli, yönetici ve ortak ekranlar (bildirim, profil, ayarlar)

- **Tarih:** 2026-12-25
- **Araç / model:** Claude Code (Opus 5.5 planladı, Sonnet alt ajan uyguladı)
- **Dayandığı belgeler:** 03 ("Modül sözleşmesi"), 04, 05 (ekran 20-29), 06, `modules/veli-gozlem.md`,
  `modules/rol-yonetimi.md`, `modules/admin-icerik.md`, `modules/bildirim-rapor-ayarlar.md`
- **Gereksinimler:** FR-10…FR-12, FR-50, FR-51, FR-60…FR-63, FR-70…FR-72, NFR-01, NFR-03, NFR-04
- **Koleksiyonlar:** observer_links, invite_codes (veli kodu), users (admin), roles, lexicon, translations,
  audit_logs, notifications, user_settings

## Prompt
```
Rol: uygulayici. Repo C:\Dev\VocabTV-Flutter. Baska iki ajan ayni anda baska modulleri yaziyor; ONCE kendi
worktree'ini ac: git -C C:\Dev\VocabTV-Flutter worktree add C:\Dev\VocabTV-Flutter-yonetim -b yonetim
ve SADECE orada calis.

Once oku: docs/03 (ozellikle "Modul sozlesmesi"), docs/04, docs/05 (ekran 20-29), docs/06 (yetki matrisi ve ozel
durumlar), ilgili docs/modules/ dosyalari, firebase/firestore.rules (alan listeleri DOGRULUK KAYNAGI) ve
firebase/tests/rules.test.mjs ("kisisel veri ve veli", rol testleri).

Adimlar (sirayla, her biri ayri commit):
1. Ortak: 27 Bildirimler (kendi bildirimlerim, okundu isaretle, sil, hepsini okundu yap), 28 Profil (ad, seviye
   duzenle; ogrenci icin "veli kodu olustur": invite_codes'ta observer turunde 6 haneli kod), 29 Ayarlar
   (user_settings: gunluk hedef, tema system/light/dark - tema secimi kaydedilir; uygulamaya uygulanmasi
   lider tarafindan baglanacak, sen sadece kaydet ve raporla).
2. Veli: 20 Veli ana sayfa (bagli ogrenciler), 21 Ogrenci bagla (kodla observer_links olustur; kurallarin bekledigi
   sekilde) + ogrenci ilerlemesi (SALT OKUNUR: daily_stats son 7 gun, bilinen/kayitli kelime sayilari; hicbir
   yazma dugmesi yok).
3. Admin: 22 Admin ana sayfa (kullanici sayilari rol bazinda), 23 Kullanici yonetimi (liste, arama, rol degistir,
   aktif/pasif; kendi rolunu/aktifligini degistiremez - dugme kapali; her degisiklikte audit_logs ekle: actorId,
   action, targetPath, details, at), 24 Rol ve yetki matrisi (roles belgelerini tablo olarak goster, admin c/r/u/d
   kutularini degistirebilir; admin rolunun kendi users yetkilerini kaldirmasi engellensin - kilitlenme), 25 Sozluk/
   ceviri yonetimi (lexicon ve translations CRUD: arama, ekle, duzenle, sil; audit_logs), 26 Denetim kaydi (liste,
   tarih sirali, salt okunur).

Kurallar:
- Katman: ekran -> provider (gerekirse) -> repository (lib/repositories/) -> Firestore. Her liste/okuma ekraninda
  yukleniyor/hata/bos durumu. Eylem dugmeleri PermissionProvider.can(...) ile.
- Alanlar ve belge kimlikleri docs/04 + kurallarla birebir. Kuralda eksik/yanlis gordugun yer olursa
  firestore.rules'a DOKUNMA, raporla.
- Sadece kendi dosyalarin: lib/screens/common/, lib/screens/observer/, lib/screens/admin/, ilgili lib/models/,
  lib/repositories/, lib/providers/ dosyalari, lib/router/routes_observer.dart, routes_admin.dart, routes_common.dart'ta
  SADECE /notifications, /profile, /settings girdileri (baska ajan ayni dosyanin /episodes ve /words girdilerini
  yaziyor), test/ altinda kendi testlerin. pubspec, app.dart, role_shell: dokunma, raporla.
- Testler (FakeFirebaseFirestore + pump_app): her ekranin bos + dolu durumu; admin rol degistirince audit_logs;
  admin kendi rolunu degistiremez; veli ekraninda yazma dugmesi yok; bildirim okundu/sil; ayar kaydi.
- Yorumlar Turkce ASCII; arayuz Turkce; Altyazi temasi; 360 px ve 1000 px genislikte tasma yok
  (admin tablolari dar ekranda liste/kart gorunumune gecsin).
- Kendi dalinda kucuk Turkce mesajli commit'ler (dosyalari tek tek; Co-Authored-By YOK; push YOK; git add . /
  stash / reset YOK).
Bitti: worktree'de flutter analyze temiz, flutter test hepsi geciyor.
Rapor (en fazla 300 kelime): commit listesi, ekran->dosya->rota tablosu, test sayisi, gereken bilesik indeksler,
kurallarda gordugun sorunlar, eksik biraktigin.
```

## İnceleme notları (insan)
- Ayrı git çalışma kopyasında yazıldı, 4 commit; `main`'e birleştirildi (`d77be5d`).
- Bağlantı kaldırılınca veli aynı kodla yeniden bağlanabiliyordu; kod da siliniyor (`1ae555f`).
- Rolü değişen ya da pasif yapılan kullanıcı uygulamayı yeniden başlatana kadar eski menüyü görüyordu; profil
  canlı izleniyor (`f5a3782`).
- Yetki matrisinde Türkçe koleksiyon adları; lisans atıfları için Hakkında ekranı eklendi.
- Bilinen eksik: veli kendi tarafından bağlantıyı kaldıramıyor; veli kodunun süresi yok.
