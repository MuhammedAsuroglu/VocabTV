import '../core/text/lexicon.dart';
import '../core/text/text_pipeline.dart';
import 'episode.dart';

/// Bolum ekle ekraninin cihazda hazirladigi ozet. TELIF (NFR-02): cumleler ve ornek cumle burada TUTULMAZ, sadece sayilar
/// ve kelime listesi; metin bu fonksiyondan cikinca bellekten de atilir.
class EpisodeDraft {
  const EpisodeDraft({required this.sentenceCount, required this.tokenCount, required this.words});

  final int sentenceCount;

  /// Butun kelime gecisleri (islevsel kelimeler dahil).
  final int tokenCount;

  /// Bolume yazilacak kelimeler (A0 islevsel kelimeler ve ozel isimler haric), ilk gorulme sirasiyla.
  final List<DraftWord> words;

  int get uniqueLemmas => words.length;

  /// Seviye -> farkli kelime sayisi; sifir olan seviye de yazilir (grafik bos seviyeyi gostersin).
  Map<String, int> get levelCounts {
    final out = {for (final l in storedLevels) l: 0};
    for (final w in words) {
      out[w.level] = out[w.level]! + 1;
    }
    return out;
  }

  bool get isEmpty => words.isEmpty;

  /// Dosya metni -> ozet. text_pipeline (cumleler) + lexicon.summarize (kelimeler) VocabTV ile ayni sonucu verir.
  /// Isimler ('Mara') kelime ogrenme listesine girmez; A0 (the, and) bolumde gosterilmez ve kural A0'i kabul etmez.
  static EpisodeDraft analyze(String text, Lexicon lex) {
    final sentences = toSentences(text).sentences;
    final rows = summarize(sentences, lex);
    var tokens = 0;
    final words = <DraftWord>[];
    for (final r in rows) {
      tokens += r.count;
      if (r.cefrLevel == 'A0' || r.isName || r.lemma.isEmpty) continue;
      words.add(DraftWord(r.lemma, r.count, storedLevels.contains(r.cefrLevel) ? r.cefrLevel : 'UNKNOWN'));
    }
    return EpisodeDraft(sentenceCount: sentences.length, tokenCount: tokens, words: words);
  }
}

class DraftWord {
  const DraftWord(this.lemma, this.count, this.level);
  final String lemma;
  final int count;
  final String level;
}
