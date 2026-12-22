# Prompt 03 - Metin işleme çekirdeği (text.js → Dart)

- **Tarih:** 2026-12-22
- **Araç / model:** Claude Code (Claude Opus 5.5)
- **Dayandığı belgeler:** `modules/metin-isleme-cekirdegi.md`, 03 (core/ saf Dart kuralı)
- **Gereksinimler:** FR-20, NFR-02, NFR-05
- **Kaynak:** VocabTV `mobile/www/js/core/text.js` (satır 1-150), altın örnekler `mobile/tests/fixtures/text.json`

## Prompt
```
VocabTV'nin mobile/www/js/core/text.js dosyasındaki şu fonksiyonları lib/core/text/text_pipeline.dart'a
birebir taşı: isTimed, srtToTranscript, parseCues, textToTranscript, cleanLines, splitSentences, toSentences.
(sentenceTimes, transcriptSections, alignTrack, syncTrack, paragraphCounts bu adımda YOK.)

Kurallar:
- Saf Dart: Flutter ya da Firebase import etme.
- Cue için küçük değişmez sınıf: Cue(start, end, text), == ve hashCode; toSentences sonucu
  TextResult(sentences, cues, timed).
- Düzenli ifadeler JS'tekiyle aynı anlamda olsun; JS replace(fn) -> replaceAllMapped.
  Geçersiz sayısal HTML varlığı (0, vekil aralığı, 0x10FFFF üstü) U+FFFD olur, istisna atmaz.
- Zamanlar saniye, iki ondalığa yuvarlanmış double; cue'lar başlangıca göre sıralı.
- Her sabitin (AD_LINE, MAX_SENTENCE_CHARS...) yanında JS'teki adını yorumda belirt.
- test/fixtures/text.json altın örneklerini (VocabTV'den kopya; kullanıcının kendi yazdığı demo metni) okuyan
  test/core/text_pipeline_test.dart: her örnek için transcript, sentences, cues birebir. Ayrıca geçersiz
  HTML varlığı testi (text.test.js'teki 3 durum) ve 220 karakter bölme testi.
- flutter analyze temiz, flutter test geçmeli.
```

## İnceleme notları (insan)
- Bkz. `09-prompt-kaydi.md`.
