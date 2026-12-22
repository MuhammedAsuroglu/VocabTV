# Modül: Bildirimler, Raporlar, Profil ve Ayarlar

**Gereksinimler:** FR-60 … FR-63 · **Prompt:** planlı (`prompts/09-bildirim-rapor.md`) · **Durum:** Planlı

## Bildirimler
- Koleksiyon `notifications`. Liste en yeniden eskiye; okunmamışlar kalın; tümünü okundu işaretle; kaydırarak sil.
- Oluşturan: öğretmen (yeni ödev), admin (rol değişikliği), sistem (veli bağlandı). Alıcı yalnızca kendi bildirimini görür.
- Ana sayfa üst çubuğunda okunmamış sayısı rozeti.
- Anlık bildirim (FCM) bu dönem kapsam dışı; uygulama içi liste yeterli.

## Raporlar
- Öğrenci İstatistiklerim: son 14 gün tekrar sayısı (çubuk grafik, `fl_chart`), doğru oranı, öğrenilen kelime, seviye dağılımı.
- Öğretmen sınıf raporu: `modules/sinif-ve-odev.md`.
- Veli öğrenci görünümü: aynı istatistik bileşeni, salt okunur.

## Profil ve Ayarlar
- Profil: ad (düzenlenebilir), e-posta, rol rozeti, seviye; öğrenciye "Veli kodu oluştur".
- Ayarlar (`user_settings`): günlük hedef (5–200), tema (sistem/açık/koyu), çıkış yap.
- **SEN YAZ:** Profil ve Ayarlar ekranları — form + tek dokümana yazma; kimlik doğrulama ekranlarını örnek alarak yazılabilir.

## Test senaryoları
Başkasının bildirimini okuma reddi; bildirimde `read` dışında alan güncelleme reddi (kural); günlük hedef sınır dışı değer reddi (birim + kural);
istatistik boş durumu (widget).
