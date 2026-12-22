# Modül: Metin İşleme Çekirdeği (cihazda)

**Gereksinimler:** FR-20, FR-21, NFR-02, NFR-05, NFR-08 · **Prompt:** `prompts/03-metin-cekirdegi.md`
**Durum:** FR-20 (cümlelere ayırma) bitti; FR-21 (kelime/lemma/seviye) planlı.

## Amaç
VocabTV'nin telefon sürümündeki saf JavaScript çekirdeğini (`mobile/www/js/core/`) Dart'a taşımak.
Aynı girdiden **aynı çıktı**: VocabTV'nin Python ve JS sürümlerinin paylaştığı altın örnekler
(`test/fixtures/text.json`) Dart testlerinde de geçmelidir.

## Kaynak → hedef eşlemesi
| VocabTV (JS) | Dart | Durum |
|---|---|---|
| `core/text.js` `srtToTranscript`, `parseCues`, `textToTranscript`, `cleanLines`, `splitSentences`, `toSentences` | `lib/core/text/text_pipeline.dart` | Bitti |
| `core/text.js` `sentenceTimes`, `transcriptSections` | aynı dosya | Planlı (izleme ekranı yoksa gerekmez) |
| `core/lexicon.js` `tokenize`, `lemmaOf`, `summarize` | `lib/core/text/lexicon.dart` | Planlı — **SEN YAZ** adayı |
| `core/scheduler.js` `answer`, `isAvailable`, `preview` | `lib/core/srs/scheduler.dart` | Planlı — **SEN YAZ** adayı |
| `core/wordstate.js` | `lib/core/srs/word_state.dart` | Planlı — **SEN YAZ** (küçük, iyi başlangıç) |

## Davranış (text_pipeline)
1. **Zamanlı mı?** Metinde `-->` varsa .srt/.vtt sayılır.
2. **Cue blokları:** satır sonları normalize, BOM silinir, boş satırla bloklara bölünür; `WEBVTT/NOTE/STYLE` atlanır.
3. **Satır temizliği:** `♪ ♫` içeren satır atılır; HTML etiketleri ve `{\...}` stilleri silinir; HTML
   varlıkları çözülür (geçersiz sayısal varlık → `U+FFFD`, çökme yok); `[...]` silinir; ≤3 kelimelik `(...)` silinir.
4. **Reklam satırı** (opensubtitles, www., http...) içeren cue atılır; art arda aynı cue bir kez alınır.
5. Konuşmacı tirelerinde (`- Hello`) yeni blok; cümle sonu (`. ! ? …`) bloğu kapatır.
6. `cleanLines`: `MARA:` gibi konuşmacı satırları, `[...]`, ≤5 kelimelik `(...)`, baştaki `-` ve satır içi `İSİM: ` silinir.
7. `splitSentences`: `. ! ?` sonrası boşlukta bölünür; 220 karakteri aşan cümle kelime sınırında parçalanır.

## Düzenli ifade farkları (JS → Dart)
- JS `replace(regex, fn)` → Dart `replaceAllMapped`.
- JS geri bakış `(?<=...)` Dart `RegExp`'te de desteklenir.
- JS `\s` ve Dart `\s` aynı Unicode boşluklarını kapsar; testler bunu doğrular.
- JS `String.fromCodePoint` → Dart `String.fromCharCode` (vekil çiftleri kendisi üretir).

## Gizlilik
Bu modül hiçbir şeyi ağa göndermez. Çıktısı (cümleler) bellekte kalır; buluta yalnızca kelime
özetleri yazılır (kitaplık modülü).

## Test senaryoları
| Kimlik | Senaryo | Test |
|---|---|---|
| T-TEXT-1 | .srt altın örneği: transcript, cümleler, cue'lar birebir | `test/core/text_pipeline_test.dart` |
| T-TEXT-2 | .vtt altın örneği | aynı |
| T-TEXT-3 | Düz metin altın örneği | aynı |
| T-TEXT-4 | Konuşmacı etiketli demo metni (`cleanLines` + `splitSentences`) | aynı |
| T-TEXT-5 | Geçersiz HTML varlığı `U+FFFD` olur, emoji varlığı doğru çözülür | aynı |
| T-TEXT-6 | 220 karakteri aşan cümle parçalanır | aynı |
