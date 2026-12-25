# Prompt 05 - Ortak altyapı: veri katmanı, rol menüleri, yetki, ortak bileşenler

- **Tarih:** 2026-12-25
- **Araç / model:** Claude Code (Opus 5.5 planladı, Opus alt ajan uyguladı)
- **Dayandığı belgeler:** 03, 04, 05, 06, `firebase/firestore.rules`
- **Gereksinimler:** FR-06, FR-12, NFR-01, NFR-03, NFR-04 (duyarlı tasarım)
- **Beklenen çıktı:** modüllerin birbirine dokunmadan paralel yazılabileceği iskelet + testleri

## Prompt
```
Rol: uygulayici. Repo: C:\Dev\VocabTV-Flutter (Flutter 3.47, provider, go_router 18, firebase_auth, cloud_firestore).
Once oku: docs/03, docs/04, docs/05 (29 ekranlik tablo), docs/06, firebase/firestore.rules, lib/ altindaki tum dosyalar.

Amac: Sonraki adimda 3 ayri ajan modul ekranlarini PARALEL yazacak (ogrenci icerik/tekrar; sinif/odev;
veli+admin+ortak). Onlar ayni dosyalara dokunmasin diye ortak iskeleti simdi kur. Bu adimda modul
ekranlarinin kendisini YAZMA; yerlerine "Yapim asamasinda" EmptyView yer tutuculari koy.

Kararlar (bunlara uy):
1. Paketler: file_picker (.srt secimi), intl (tarih bicimi). dev: fake_cloud_firestore (cloud_firestore 7.x ile
   uyumlu surum; uyumsuzsa dur ve raporla, kendi sahte katmanini yazma). pubspec'i SADECE bu adim degistirir;
   pubspec'e `assets: - assets/data/` ekle (klasoru .gitkeep ile olustur; icerigi baska ajan koyacak).
2. lib/core/collections.dart: 22 koleksiyon adinin sabitleri (docs/04 ile ayni).
3. Veri katmani deseni: lib/repositories/<ad>_repository.dart, yapicida FirebaseFirestore alir; modeller
   lib/models/ altinda fromMap/toMap. Alan adlari firestore.rules'taki keys().hasOnly listeleriyle BIREBIR
   (kurallar dogruluk kaynagi). Bu adimda sadece desen icin users ve user_settings repository'lerini yaz.
4. lib/services/app_services.dart: FirebaseFirestore + AuthRepository tutar; app.dart'ta Provider ile koke verilir.
   Moduller kendi repository'lerini context.read<AppServices>().db ile kendileri olusturur (ortak kayit dosyasi yok).
   main.dart gercek FirebaseService'ten doldurur; testler FakeFirebaseFirestore ile.
5. Yetki: lib/providers/permission_provider.dart. Giriste roles/{rol}.perms okunur; can(koleksiyon, 'c'|'r'|'u'|'d').
   Arayuz dugmeleri bununla gizlenir/acilir; asil koruma kurallarda (docs/06). Okuma kurali roles'u kime aciyor,
   kontrol et; gerekirse kurali degistirme, raporla.
6. Yonlendirme: her rol icin StatefulShellRoute.indexedStack ve duyarli kabuk (lib/widgets/role_shell.dart):
   genislik < 600 NavigationBar, >= 600 NavigationRail. Sekmeler lib/router/role_tabs.dart'ta:
   ogrenci: Ana sayfa /student, Kutuphane /student/library, Tekrar /student/review, Kelimelerim /student/words,
   Odevlerim /student/assignments. ogretmen: Ana sayfa /teacher, Siniflar /teacher/classes, Bolumler /teacher/episodes.
   veli: Ana sayfa /observer. admin: Ana sayfa /admin, Kullanicilar /admin/users, Roller /admin/roles,
   Sozluk /admin/lexicon, Denetim /admin/audit. Her kabukta ust cubukta Bildirimler, Profil, Ayarlar, Cikis.
   Modul rotalari ayri dosyalarda: lib/router/routes_student.dart, routes_teacher.dart, routes_observer.dart,
   routes_admin.dart, routes_common.dart (bildirimler/profil/ayarlar/bolum detayi/kelime detayi - birden cok rol).
   Her dosya docs/05'teki yollari yer tutucuyla tanimlasin; sonraki ajanlar SADECE kendi routes_*.dart
   dosyalarini ve kendi ekranlarini degistirecek. authRedirect'i ortak yollar icin rol listesiyle genislet
   (ornek: /episodes ogrenci+ogretmen, /notifications herkes) ve test et.
7. Ortak bilesenler (lib/widgets/): PageBody (en fazla 560 px ortalar; genis ekranda liste/izgara icin
   wide: true secenegi), FirestoreListView<T> (Stream -> yukleniyor/hata/bos durumlari AsyncBody ile),
   ConfirmDialog (silme onayi), showMessage (SnackBar). Hata metni kullaniciya ham gosterilmez.
8. Test yardimcisi test/helpers/pump_app.dart: verilen rolde girisli kullanici + FakeFirebaseFirestore
   (roles belgeleri firebase/seed/roles.json'dan) ile uygulamayi kurar. Kabuk testleri: her rol dogru
   sekmeleri goruyor; dar ve genis ekranda dogru gezinme bileseni; ogrenci /admin'e gidemiyor.

Kisitlar: Kod yorumlari Turkce ASCII, nedeni anlatir. Arayuz metinleri Turkce. Tasarim 'Altyazi' (core/theme.dart),
degrade/emoji yok. lib/core/text/ ve lib/core/srs/ klasorlerine, assets/data icerigine DOKUNMA (baska ajan calisiyor).
Commit ATMA. firebase/ altina dokunma.
Bitti: flutter analyze temiz, flutter test hepsi geciyor (mevcut 32 + yeniler).
Rapor (en fazla 250 kelime): eklenen paketler ve surumleri, dosya listesi, modul ajanlarinin bilmesi gereken
sozlesme (AppServices, PermissionProvider, routes_*.dart, PageBody/FirestoreListView imzalari), acik sorunlar.
```

## İnceleme notları (insan)
- Lider kontrolü: `flutter analyze` temiz, `flutter test` 87/87 (eski 32 + yeni 55) kendi makinemde tekrar koşuldu.
- Briften sapma: `PermissionProvider` rol belgesini okumak zorunda olduğu için `RoleRepository` de eklendi (kabul).
- `fake_cloud_firestore` 4.5.0, `cloud_firestore` 7.x ile uyumlu çıktı; kendi sahte katmanımızı yazmaya gerek kalmadı.
- Velinin tek sekmesi var; `NavigationBar` en az iki hedef istediği için veli kabuğunda gezinme çubuğu yok (kabul).
- Kurallarda `roles` okuması `active()` ile açık; yetki matrisini istemcide okumak için yeterli, kural değişmedi.
