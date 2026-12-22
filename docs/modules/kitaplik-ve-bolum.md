# Modül: Kütüphane ve Bölüm

**Gereksinimler:** FR-21 … FR-24, NFR-02, NFR-03 · **Prompt:** planlı (`prompts/05-kitaplik.md`) · **Durum:** Planlı

## Amaç
Öğrencinin (ve öğretmenin) bir altyazı dosyasından bölüm oluşturması, kütüphanesini araması/süzmesi,
bölümün kelimelerini seviyeye göre görmesi.

## Koleksiyonlar
`shows`, `episodes`, `episode_words`, `lexicon` (okuma), `known_words`, `saved_words`, `episode_progress`.

## Ekranlar
| Ekran | Davranış |
|---|---|
| Kütüphane | Dizi → bölüm listesi; arama kutusu (başlık), seviye süzgeci; her satırda "bilinmeyen X kelime" ve zorluk etiketi. Boş: "İlk bölümünü ekle". |
| Bölüm ekle | Dizi seç/oluştur, başlık, sezon/bölüm no, dosya seç (`file_picker`). "Hazırla" → cihazda işleme (ilerleme göstergesi) → özet (cümle, kelime, seviye dağılımı) → "Kaydet". |
| Bölüm detayı | Seviye sekmeleri (A1…C2, UNKNOWN); her kelime: geçiş sayısı, çeviri, "Biliyorum" / "Kaydet". |
| Kelime detayı | Çeviri, seviye, geçtiği bölümler (episode_words sorgusu), kart durumu. |

## İş kuralları
- Altyazı metni **hiçbir koleksiyona** yazılmaz; kurallar `episodes` alan listesini sınırlar.
- `episode_words` tek `WriteBatch`'te (en fazla 500 yazma; daha fazlası parçalanır).
- Yüzdeler "anlama" diye gösterilmez: ekranda "X kelime" + zorluk etiketi; yuvarlama aşağı (VocabTV kuralı).
- Bölüm silinince `episode_words` ve kullanıcının `episode_progress`'i de silinir (toplu yazma).

## Test senaryoları
Bölüm kaydı alan listesi dışı `text` alanı reddedilir (kural); başkasının bölümünü silme reddedilir (kural);
kütüphane boş/hata/yükleniyor durumları (widget); arama süzgeci (widget).
