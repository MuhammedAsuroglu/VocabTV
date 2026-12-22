# Prompt 00 - Proje kurulumu, tema, yönlendirme iskeleti, durum bileşenleri

- **Tarih:** 2026-12-22
- **Araç / model:** Claude Code (Claude Opus 5.5)
- **Dayandığı belgeler:** 01, 03, 05
- **Gereksinimler:** NFR-03, NFR-04, NFR-06, NFR-07
- **Beklenen çıktı:** Flutter projesi, `lib/` katman klasörleri, tema, `go_router` iskeleti, `widgets/state_views.dart`, widget testi

## Prompt
```
Bu repoda docs/01, docs/03 ve docs/05'i oku. Onlara uyarak:

1. Repo kökünde Flutter projesi oluştur: proje adı vocabtv_flutter, org io.github.muhammedasuroglu,
   platformlar android ve ios. com.vocabtv.app paket adını KULLANMA.
2. Bağımlılıklar: provider, go_router, firebase_core, firebase_auth, cloud_firestore. Başka paket ekleme;
   eklemen gerekirse nedenini docs/03'e yaz.
3. lib/ altında docs/03'teki katman klasörlerini kur. Bağımlılık yönü: screens -> providers -> repositories -> services;
   ekranlar firebase paketlerini import etmez.
4. core/theme.dart: docs/05'teki "Altyazı" renkleri; açık ve koyu tema; degrade/gölge yok;
   butonlar en az 48 px; girdi ve kart köşeleri 10/12. CEFR seviye rozet renkleri sabit tablo.
5. widgets/state_views.dart: LoadingView, ErrorView (mesaj + "Tekrar dene"), EmptyView (ikon, metin, isteğe bağlı eylem)
   ve bunları seçen AsyncBody<T>. Metinler Türkçe.
6. Kod yorumları Türkçe ve ASCII; yalnızca "neden"i açıklayan kısa yorumlar.
7. Varsayılan sayaç uygulamasını ve testini sil; state_views için widget testi yaz.
8. flutter analyze sıfır uyarı, flutter test geçmeli.
```

## İnceleme notları (insan)
- Üretilen kod incelendi: `flutter create` çıktısındaki sayaç örneği silindi, `analysis_options.yaml` korundu.
- Sonuç: bkz. `09-prompt-kaydi.md`.
