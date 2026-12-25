# Modül: Metin İşleme Çekirdeği (cihazda)

**Gereksinimler:** FR-20, FR-21, FR-22, NFR-02, NFR-05, NFR-08 · **Prompt:** `prompts/03-metin-cekirdegi.md`, `prompts/06-kelime-cekirdegi.md`
**Durum:** FR-20 (cümlelere ayırma) bitti; FR-21 (kelime/lemma/seviye) ve FR-22 (Türkçe anlam) çekirdeği bitti (ekran yok).

## Amaç
VocabTV'nin telefon sürümündeki saf JavaScript çekirdeğini (`mobile/www/js/core/`) Dart'a taşımak.
Aynı girdiden **aynı çıktı**: VocabTV'nin Python ve JS sürümlerinin paylaştığı altın örnekler
(`test/fixtures/text.json`) Dart testlerinde de geçmelidir.

## Kaynak → hedef eşlemesi
| VocabTV (JS) | Dart | Durum |
|---|---|---|
| `core/text.js` `srtToTranscript`, `parseCues`, `textToTranscript`, `cleanLines`, `splitSentences`, `toSentences` | `lib/core/text/text_pipeline.dart` | Bitti |
| `core/text.js` `sentenceTimes`, `transcriptSections` | aynı dosya | Planlı (izleme ekranı yoksa gerekmez) |
| `core/lexicon.js` `prepareLexicon`, `tokenize`, `compoundLemma`, `lemmaOf`, `tokenLemma`, `inList`, `nameCandidate`, `summarize`, `LEVELS` | `lib/core/text/lexicon.dart` (`Lexicon.fromMap/fromJsonString`, `Token`, `WordRow`, `cefrLevels`) | Bitti (prompt 06) |
| `core/compounds.js` `COMPOUNDS` | `lib/core/text/compounds.dart` `compounds` | Bitti |
| `core/dictionary.js` `usable`, `baseForms`, `senses`, `translate`, `uncertain`, `meanings` | `lib/core/text/meanings.dart` (`Meanings.senses`, `meaningOf`, `uncertain`, `meaningsOf`) | Bitti — sadece İngilizce → Türkçe |
| (JS'in kendi `toLowerCase`/`toUpperCase` davranışı) | `lib/core/text/js_case.dart` `jsLower`, `jsIsUpper` | Yeni: Dart farkını kapatır |
| `rootBundle` ile veri okuma | `lib/services/word_data_loader.dart` | Bitti (çekirdek metin alır, Flutter'a bağımlı değil) |
| `core/scheduler.js`, `core/wordstate.js` | `lib/core/srs/` | Bitti — bkz. `tekrar-srs.md` |

## Kelime çekirdeği (lexicon.dart): ne taşınmadı, neden
| JS | Neden taşınmadı |
|---|---|
| `bare()` (prototipsiz nesne) | JS'e özgü hata önlemi (`lemmas['constructor']` fonksiyon dönüyordu). Dart `Map`'inde böyle bir sorun yok; `proto_words` testi Dart'ta da var. |
| `summarize` `helpers` (başka dil modülleri) | Taşındı ama isteğe bağlı fonksiyon parametresi olarak (`tokenizer`, `lemmaFn`, `listedFn`, `nameFn`); başka dil modülü (`learn/*.js`) taşınmadı: proje sadece İngilizce. |
| `family.js` + `word_families.json` | `tokenize/lemmaOf/summarize` kullanmıyor (kelime ailesi ekranı içindir); asset'e kopyalanmadı. |
| `dictionary.js` `lemmaTools=false` seçeneği, `via` köprü anlamları | Başka dil kursları içindir; İngilizce → Türkçe'de gerekmez. |

## JS → Dart farkları (davranış AYNI kalsın diye)
- **Büyük/küçük harf:** Dart `toLowerCase` tek harf eşlemesi yapar; JS Unicode özel kurallarını da uygular
  (`İ` → `i̇`, kelime sonu `Σ` → `ς`, `ß`.toUpperCase → `SS`). Lemma anahtarı JS ile aynı olsun diye `js_case.dart`.
- **Sıralama:** Dart `List.sort` kararlı değil; `summarize` eşit `first_seen`'lerde eklenme sırasını indeksle korur.
- **Doğruluk testi:** JS `lex.levels[w]` boş metni "yok" sayar → `Lexicon.hasLevel`.
- **Konumlar:** JS `match.index` ve Dart `match.start` ikisi de UTF-16 birimi; `Token.index` VocabTV ile aynı.

## Veri
| Dosya | Boyut | Kaynak |
|---|---|---|
| `assets/data/lexicon.json` | 336 KB | VocabTV `mobile/www/data/lexicon.json` (birebir kopya) |
| `assets/data/meanings_tr.json` | 1,21 MB | `python tool/build_meanings.py C:/Dev/NLP`: Wiktionary alt kümesi, sadece `lexicon.json` kelimeleri (8146 kelime), argo/eski anlamlar atılmış, İngilizce açıklama dahil (sınır 1,5 MB'ı aşmadı) |
| `assets/data/KAYNAKLAR.md` | — | Lisanslar ve atıf metni |

Altın örnekler: `node tool/lexicon_fixture.mjs C:/Dev/NLP` VocabTV'nin **kendi** `lexicon.js` / `dictionary.js` kodunu
elle yazılmış 32 cümle, ~6300 kelime ve `ornek/deniz_feneri.srt` üzerinde çalıştırıp `test/fixtures/lexicon.json`'a yazar.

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
| T-LEX-1 | 32 cümlede kelime parçaları, konum, yalın hal, isim adayı JS ile birebir | `test/core/lexicon_test.dart` |
| T-LEX-2 | ~6300 kelimede `lemmaOf` + `inList` JS ile birebir | aynı |
| T-LEX-3 | Tireli kelimeler (`self-esteem`, `good-bye` → `goodbye`, `bye-bye` → yok) | aynı |
| T-LEX-4 | `summarize` satırları (seviye, sayı, örnek cümle, isim) JS ile birebir; deniz feneri örneği | aynı |
| T-LEX-5 | Türkçe anlam: kısa karşılık, fiil karşılığı, ≈ işareti, tür bazlı anlamlar JS `dictionary.js` ile birebir; dosya < 1,5 MB | aynı |
