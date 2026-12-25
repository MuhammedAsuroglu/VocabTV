# Modül: Kelime Kartları ve Tekrar (SRS)

**Gereksinimler:** FR-30 … FR-33 · **Prompt:** `prompts/06-kelime-cekirdegi.md` (çekirdek) · **Durum:** Çekirdek bitti, ekranlar planlı

## Amaç
Bilinen/kaydedilen kelimeler ve VocabTV'nin Anki tarzı zamanlayıcısıyla tekrar.

## Koleksiyonlar
`known_words`, `saved_words` (zamanlama alanları), `review_logs`, `daily_stats`, `translations`.

## Çekirdek
`lib/core/srs/scheduler.dart` = VocabTV `core/scheduler.js` (`answer`, `isAvailable`, `preview`,
`studyDay` 04:00 gün dönümü). Parametreler `shared/scheduler.json` ile aynı. Altın örnekler VocabTV
`tools/mobile_fixtures.py` çıktısından kopyalanır.

### JS → Dart eşleştirme
| VocabTV (JS) | Dart | Not |
|---|---|---|
| `shared/scheduler.json` → `core/spec.js` (`build_shared.py`) | `lib/core/srs/spec.dart` | **Üretilir:** `python tool/build_spec.py C:/Dev/NLP`, elle değiştirilmez |
| `scheduler.js` `AGAIN/HARD/GOOD/EASY`, `RATINGS`, `fmt`, `parseDt`, `studyDay`, `studyDayIso`, `normalize`, `isAvailable`, `answer`, `describeInterval`, `preview`, `goodsToMature` | `lib/core/srs/scheduler.dart` (`again/hard/good/easy`, `ratings`, aynı adlar) | Kart = `Map<String, dynamic>` (`Card`): VocabTV ile aynı alan adları, bilinmeyen alanlar (not, çeviri) korunur |
| `wordstate.js` `wordState`, `tokenClass`, `cardKnowAction`, `planSave`, `dueDays`, `undoneCard` | `lib/core/srs/word_state.dart` | `wordState` enum döner (`WordState.newWord.key == 'new'`); `planSave` → `SavePlan` |
| `scheduler.js` `ROLLOVER_HOUR`, `MIN_EASE`, `LEARN_AHEAD_MINUTES`, `DEFAULT_CONFIG`, `LEGACY_BOX_DAYS` | `rolloverHourValue`, `minEase`, `learnAheadMinutes`, `defaultConfig`, `legacyBoxDays` | spec.dart'tan |

Taşınmayan: yok (iki dosyanın bütün dışa açık fonksiyonları taşındı). Kuyruk (`queue.js`, günlük yeni/tekrar sınırı,
`study_defaults`, `hard_word`) bu prompt'un kapsamında değil; sabitleri spec.dart'ta hazır.

### JS → Dart farkları (davranış aynı kalsın diye)
- **Yuvarlama:** JS `Math.round(-2.5) = -2`, Dart `(-2.5).round() = -3` → `jsRound` (yarım yukarı).
- **Tarih:** JS `Date` yerel saat; Dart `DateTime` yerel saat. Gün farkı iki tarafta da UTC gece yarıları üzerinden.
  `dueDays`: JS `new Date('YYYY-MM-DD')` UTC gece yarısıdır ve V8 31'e kadar günü taşırır (30 Şubat → 2 Mart), 13. ay / 32. gün
  geçersizdir; Dart `DateTime.parse` hepsini taşırdığı için aynı sınırlar elle denetlenir. JS'in ISO dışı serbest biçimleri
  (`'12/25/2026'`) okunmaz.
- **Bozuk tarih metni:** JS `parseDt` "Invalid Date" verip karşılaştırmayı sessizce `false` yapar; Dart `FormatException` atar.
- **`undoneCard`:** JS `JSON.stringify` karşılaştırması; Dart'ta `1` ile `1.0` aynı sayılsın diye tam sayı değerli double int yazılır.
  JS `undefined` = Dart'ta anahtar yok (`containsKey`).

### Test
`test/core/scheduler_test.dart`: VocabTV'nin 120 senaryosundan 24'ü (altı ayar setinin her biri 4 kez, 212 cevap; her adımda
önizleme + kart alanları) ve bütün eski Leitner kayıtları (`test/fixtures/scheduler.json`), `goodsToMature`, 04:00 gün dönümü.
`test/core/word_state_test.dart`: VocabTV `wordstate.test.js`'in birebir karşılığı + `dueDays` / `undoneCard`.

## Ekranlar
| Ekran | Davranış |
|---|---|
| Tekrar | Sıradaki kart: ön yüz kelime, dokununca arka yüz çeviri; 4 buton (Tekrar / Zor / İyi / Kolay) altında sonraki aralık önizlemesi. Bitince özet. Boş: "Bugün tekrar yok". |
| Kelimelerim | Kayıtlı kelimeler; arama, duruma göre süzgeç (yeni/öğreniliyor/olgun); silme (onaylı). |

## İş kuralları
Her cevap tek `WriteBatch`: `saved_words` güncelle + `review_logs` ekle + `daily_stats` artır (`FieldValue.increment`).
Bir kelime hem "bilinen" hem "kayıtlı" olamaz (`wordstate.js` kuralı: bilinen kelimenin kartı silinmez, **askıya alınır**
(`suspended_reason: 'known'`); kaydetmek "öğrenmek istiyorum" demektir, kelime bilinenlerden çıkar ve askıdaki kart Tekrar'a döner).

## Test senaryoları
Zamanlayıcı altın örnekleri (birim); cevap sonrası üç yazma (sahte repository); başkasının kartını güncelleme reddi (kural);
`review_logs` güncelleme reddi (kural).
