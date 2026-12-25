# Prompt 06 - Kelime çekirdeği: sözlük, kelime durumu, tekrar zamanlaması

- **Tarih:** 2026-12-25
- **Araç / model:** Claude Code (Opus 5.5 planladı, Opus alt ajan uyguladı)
- **Dayandığı belgeler:** 01 (telif), 03, `modules/metin-isleme-cekirdegi.md`, `modules/tekrar-srs.md`
- **Gereksinimler:** FR-21, FR-22, FR-30, FR-31, NFR-02
- **Beklenen çıktı:** saf Dart çekirdek + VocabTV ile birebir sonuç veren altın örnek testleri

## Prompt
```
Rol: uygulayici. Kaynak (SADECE OKU, hicbir seye yazma): C:\Dev\NLP (VocabTV). Hedef: C:\Dev\VocabTV-Flutter.
Ayni anda baska bir ajan hedef repoda pubspec/lib/router/widgets uzerinde calisiyor. Cakismamak icin ONCE
kendi git worktree'ini ac: git -C C:\Dev\VocabTV-Flutter worktree add C:\Dev\VocabTV-Flutter-cekirdek -b cekirdek
ve SADECE orada calis. pubspec.yaml'a DOKUNMA (assets/data/ girdisini diger ajan ekliyor); testlerde veri
dosyalarini File ile oku, uygulama tarafi icin yukleyici fonksiyon String alsin (rootBundle'i cagiran ince
sarmalayici ayri olsun).

Amac: VocabTV'nin kelime mantigini Dart'a tasimak; Flutter uygulamasi ayni girdiye VocabTV ile ayni ciktiyi versin.
Daha once text.js -> lib/core/text/text_pipeline.dart tasindi; ayni yaklasim ve stil (oku, ornek al).

1. mobile/www/js/core/lexicon.js -> lib/core/text/lexicon.dart: tokenize, lemmaOf, summarize ve bunlarin
   gerektirdigi yardimcilar (kelime ailesi, cogul vb.). Veri: mobile/www/data/lexicon.json (+ gerekiyorsa
   word_families.json) -> assets/data/. Altin ornekler: mobile/tests/core.test.js, lexicon_plural.test.js.
2. Turkce anlamlar: data/cefr/wiktionary_en_tr.json'dan SADECE lexicon.json'daki lemmalari iceren alt kume ->
   assets/data/meanings_tr.json (hedef < 1.5 MB; buyukse kisa anlamlari tut, kurali raporla). Kucuk yardimci:
   meaningOf(lemma).
3. mobile/www/js/core/wordstate.js -> lib/core/srs/word_state.dart (mobile/tests/wordstate.test.js).
4. mobile/www/js/core/scheduler.js (+ spec.js, kaynagi shared/scheduler.json) -> lib/core/srs/scheduler.dart ve
   lib/core/srs/spec.dart (sabitler; ustte "kaynak: VocabTV shared/scheduler.json, elle degil oradan" notu).
   Altin ornekler: mobile/tests/scheduler.test.js + mobile/tests/fixtures/scheduler.json (buyukse testte
   anlamli bir alt kumeyi test/fixtures/'a kopyala, hepsini degil).
5. assets/data/KAYNAKLAR.md: lexicon/anlam verisinin kaynaklari ve lisanslari (CEFR-J Wordlist, Octanove
   Vocabulary Profile C1/C2 CC BY-SA 4.0, FrequencyWords/OpenSubtitles CC BY-SA 4.0, Wiktionary CC BY-SA;
   C:\Dev\NLP\data\cefr\*LICENSE*.txt dosyalarina bak; kullanilmayani yazma).
6. Docs: docs/modules/metin-isleme-cekirdegi.md ve tekrar-srs.md'ye JS -> Dart eslestirme tablosu ekle (ne
   tasindi, ne tasinmadi, neden).

Kisitlar: Saf Dart (lib/core/ Flutter'a bagimli olmasin; rootBundle sarmalayicisi lib/services/ altinda olabilir).
JS'teki davranisi "duzeltme"; farkli gorursen birebir tasi ve raporla. Dart regex/sort farklarina dikkat
(text_pipeline.dart'taki notlar). Yorumlar Turkce ASCII. Telifli altyazi/transkript metni teste/dosyaya girmez
(kendin yazdigin cumleler kullan). Kendi dalinda kucuk Turkce mesajli commit'ler at (dosyalari tek tek ekle,
Co-Authored-By satiri YOK, push YOK).
Bitti: worktree'de flutter analyze temiz ve flutter test geciyor (pubspec degismedigi icin assets'i testte File ile oku).
Rapor (en fazla 250 kelime): commit listesi, dosyalar, gecen test sayisi, tasinmayan fonksiyonlar, JS'ten
farkli davranmak zorunda kaldigin yer, asset boyutlari.
```

## İnceleme notları (insan)
- Ayrı git çalışma kopyasında (`cekirdek` dalı) yazıldı, 4 commit; altyapı birleştirildikten sonra `main`'e
  birleştirildi. Birleşik hâlde `flutter analyze` temiz, `flutter test` 170/170.
- Altın örnekler VocabTV'nin kendi JS kodu çalıştırılarak üretildi (`tool/lexicon_fixture.mjs`): elle yazılmış
  32 cümle, ~6300 kelime, `deniz_feneri.srt`; zamanlayıcıda 24 senaryo (212 cevap) + tüm Leitner kayıtları.
- JS ile Dart'ın farklı davrandığı yerler (JS davranışı korundu): `toLowerCase` (İ, kelime sonu Σ, ß) →
  `js_case.dart`; `round(-2.5)` → `jsRound`; kararsız `List.sort`; `DateTime.parse` taşması.
- Taşınmayanlar: `word_families` (tokenize/summarize kullanmıyor), diğer dil modülleri.
- `meanings_tr.json` 1.21 MB, 8146 kelime (Wiktionary, CC BY-SA); kaynaklar `assets/data/KAYNAKLAR.md`.
- Belge düzeltmesi: "bilinen yapılınca kart silinir" değil "askıya alınır" (wordstate.js böyle).
