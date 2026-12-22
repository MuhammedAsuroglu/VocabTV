# Modül: Admin İçerik (Sözlük, Çeviri, Kelime Paketleri)

**Gereksinimler:** FR-70 … FR-72 · **Prompt:** planlı (`prompts/10-admin-icerik.md`) · **Durum:** Kurallar bitti, ekranlar planlı

## Amaç
Ortak sözlüğün (`lexicon`: kelime → CEFR seviyesi) ve Türkçe çevirilerin (`translations`) yönetimi;
öğretmen/admin kelime paketleri (`word_packs`).

## Tohum veri
VocabTV'nin sözlük verisinden küçük bir alt küme (`firebase/seed/`) emülatöre yüklenir. Lisans: VocabTV
sözlük kaynaklarının lisans notları (Wiktionary CC BY-SA) tohum klasöründe korunur. Tam sözlük
(on binlerce kelime) uygulamaya **varlık (asset)** olarak gömülür; Firestore'daki `lexicon` yalnızca admin
düzeltmeleri ve yeni kelimeler içindir (okuma maliyeti).

## Ekranlar
| Ekran | Davranış |
|---|---|
| Sözlük / çeviri yönetimi | Kelime ara; seviye değiştir; çeviri ekle/düzenle/sil; her değişiklik denetim kaydına. |
| Kelime paketleri | Paket oluştur (başlık, seviye, kelimeler), düzenle, sil; öğrenci listeyi görür ve kartlarına ekler. |

## Test senaryoları
Öğrenci `lexicon` yazamaz; öğretmen `translations` ekler ama silemez; paket 500 kelime sınırı (kural).
