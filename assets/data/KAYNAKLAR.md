# Kelime verisinin kaynakları ve lisansları

Bu klasördeki veri dosyaları VocabTV'den (`C:\Dev\NLP`) kopyalanmış ya da onun verisinden üretilmiştir.
Hiçbiri altyazı / transkript metni içermez; sadece kelime, seviye ve anlam tabloları vardır.

## `lexicon.json` (VocabTV `mobile/www/data/lexicon.json` ile birebir aynı)

| Alan | Kaynak | Lisans |
|---|---|---|
| `levels` A1–B2, `listed` | CEFR-J Wordlist — Yukio Tono, Tono Laboratuvarı, Tokyo Yabancı Diller Üniversitesi (https://www.cefr-j.org/) | Araştırma ve ticari kullanım ücretsiz, **atıf zorunlu** |
| `levels` C1–C2, `listed` | Octanove Vocabulary Profile C1/C2 — Octanove Labs | CC BY-SA 4.0 (atıf + aynı lisansla paylaşma) |
| `levels` içinde listede olmayan kelimelerin **tahmini** seviyesi | FrequencyWords (Hermit Dave, https://github.com/hermitdave/FrequencyWords, `content/2018/en/en_50k.txt`), OPUS OpenSubtitles 2018 derleminden (P. Lison ve J. Tiedemann, 2016). Dosyaya liste girmez, sadece ondan hesaplanan seviyeler (VocabTV `tools/build_levels.py`) | CC BY-SA 4.0 |
| `stop` (işlevsel kelimeler), `lemmas` ve `intj` tabloları | spaCy İngilizce durak kelime listesi ve VocabTV'nin spaCy (`en_core_web_sm`) çıktısından topladığı biçim → yalın hal tablosu | MIT |

Octanove ve FrequencyWords CC BY-SA olduğu için `lexicon.json` da **CC BY-SA 4.0** ile paylaşılır.

## `meanings_tr.json` (Türkçe anlamlar)

İngilizce → Türkçe çeviriler İngilizce Vikisözlük'ten (https://en.wiktionary.org/), Wiktextract verisiyle
(https://kaikki.org/, Tatu Ylonen, "Wiktextract", LREC 2022) çıkarılmıştır.
Lisans: **CC BY-SA 4.0** (ve GNU FDL). Bu dosya da aynı lisansla paylaşılır.

Değişiklikler: VocabTV `data/cefr/wiktionary_en_tr.json` dosyasından (o da yalnızca Türkçe çevirileri tutar,
eski / lehçe / kaba anlamları atar) sadece `lexicon.json`'daki kelimeler alındı; argo / eski / kaba etiketli anlamlar
ve çevirisi olmayan anlamlar atıldı (`python tool/build_meanings.py`). Bazı anlamlardaki `core` işareti VocabTV'nin
kendi temel karşılık listesinden (`core_tr.txt`) gelir.

## Atıf (uygulamada "Hakkında" ekranına konacak metin)

- Word levels A1–B2: CEFR-J Wordlist (Yukio Tono, Tono Laboratory, Tokyo University of Foreign Studies, cefr-j.org)
- Word levels C1–C2: Octanove Vocabulary Profile (Octanove Labs, CC BY-SA 4.0)
- Estimated levels: FrequencyWords by Hermit Dave, from OpenSubtitles 2018 / OPUS (CC BY-SA 4.0)
- Turkish meanings: Wiktionary via Wiktextract / kaikki.org (CC BY-SA 4.0)
