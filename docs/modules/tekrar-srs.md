# Modül: Kelime Kartları ve Tekrar (SRS)

**Gereksinimler:** FR-30 … FR-33 · **Prompt:** planlı (`prompts/06-tekrar.md`) · **Durum:** Planlı

## Amaç
Bilinen/kaydedilen kelimeler ve VocabTV'nin Anki tarzı zamanlayıcısıyla tekrar.

## Koleksiyonlar
`known_words`, `saved_words` (zamanlama alanları), `review_logs`, `daily_stats`, `translations`.

## Çekirdek
`lib/core/srs/scheduler.dart` = VocabTV `core/scheduler.js` (`answer`, `isAvailable`, `preview`,
`studyDay` 04:00 gün dönümü). Parametreler `shared/scheduler.json` ile aynı. Altın örnekler VocabTV
`tools/mobile_fixtures.py` çıktısından kopyalanır. **SEN YAZ:** bu dosya öğrenme için ideal (saf mantık, testi hazır).

## Ekranlar
| Ekran | Davranış |
|---|---|
| Tekrar | Sıradaki kart: ön yüz kelime, dokununca arka yüz çeviri; 4 buton (Tekrar / Zor / İyi / Kolay) altında sonraki aralık önizlemesi. Bitince özet. Boş: "Bugün tekrar yok". |
| Kelimelerim | Kayıtlı kelimeler; arama, duruma göre süzgeç (yeni/öğreniliyor/olgun); silme (onaylı). |

## İş kuralları
Her cevap tek `WriteBatch`: `saved_words` güncelle + `review_logs` ekle + `daily_stats` artır (`FieldValue.increment`).
Bir kelime hem "bilinen" hem "kayıtlı" olamaz (`wordstate.js` kuralı: bilinen yapılınca kart silinir).

## Test senaryoları
Zamanlayıcı altın örnekleri (birim); cevap sonrası üç yazma (sahte repository); başkasının kartını güncelleme reddi (kural);
`review_logs` güncelleme reddi (kural).
