// Cumleler -> kelime listesi (lemma, seviye, sayi, ornek cumle, isim mi). VocabTV mobile/www/js/core/lexicon.js'in BIREBIR Dart karsiligi
// (o da masaustu tokenize_lemmatize.extract_tokens + cefr_lookup'in spaCy'siz karsiligi): ayni cumleler uc surumde de ayni kelimeleri versin.
// Veri: assets/data/lexicon.json (VocabTV mobile/www/data/lexicon.json kopyasi). Altin ornekler: test/fixtures/lexicon.json
// (node tool/lexicon_fixture.mjs, VocabTV'nin kendi JS kodunun ciktisi). Saf Dart; Flutter import etmez, aga gitmez.
//
// JS'ten farklar (davranis AYNI, yol farkli):
// - JS'teki bare() (prototipsiz nesne) gerekmez: Dart Map'inde 'constructor' / '__proto__' sadece siradan anahtardir.
// - Kucuk/buyuk harf JS gibi olsun diye js_case.dart (Dart toLowerCase 'İ' ve son sigma'yi JS'ten farkli cevirir).
// - Dart List.sort kararli degil: summarize'da esit first_seen'lerde ilk gorulme sirasi indeksle korunur.

import 'dart:convert';

import 'compounds.dart';
import 'js_case.dart';

const nameShare = 0.6; // cefr_lookup.NAME_SHARE
const cefrLevels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']; // JS LEVELS

/// lexicon.json'dan arama yapilari (bir kez kurulur).
class Lexicon {
  Lexicon({required this.lemmas, required this.levels, required this.listed, required this.stop, required this.intj});

  /// Cekimli hal -> yalin hal (spaCy'nin gercek bolumlerde verdigi): 'went' -> 'go'.
  final Map<String, String> lemmas;

  /// Yalin hal -> seviye ('A1'...'C2'). Tireli kelime tablosu (compounds) + lexicon.json levels (ikincisi ustun).
  final Map<String, String> levels;

  /// CEFR listelerinde gecen kelimeler (isim sanilmasin diye).
  final Set<String> listed;

  /// Islevsel kelimeler (A0).
  final Set<String> stop;

  /// Unlemler (A0).
  final Set<String> intj;

  /// JS prepareLexicon(raw).
  factory Lexicon.fromMap(Map<String, dynamic> raw) {
    Map<String, String> strings(Object? m) =>
        m is Map ? {for (final e in m.entries) e.key as String: e.value as String} : <String, String>{};
    Set<String> set(Object? l) => l is List ? l.cast<String>().toSet() : <String>{};
    return Lexicon(
      lemmas: strings(raw['lemmas']),
      levels: {...compounds, ...strings(raw['levels'])},
      listed: set(raw['listed']),
      stop: set(raw['stop']),
      intj: set(raw['intj']),
    );
  }

  /// lexicon.json metninden (uygulamada rootBundle, testte File okur; bkz. lib/services/word_data_loader.dart).
  factory Lexicon.fromJsonString(String json) => Lexicon.fromMap(jsonDecode(json) as Map<String, dynamic>);

  // JS'te `lex.levels[w]` dogruluk testi: bos metin de 'yok' sayilir.
  bool hasLevel(String w) => (levels[w] ?? '').isNotEmpty;
  String? levelOf(String w) => hasLevel(w) ? levels[w] : null;
}

/// Cumledeki kelime parcasi. index: cumlede (UTF-16) baslangic; ek ayrilan kelimede ('don't' -> 'do') butun kelimenin baslangici.
class Token {
  const Token(this.text, this.index, {this.lemma, this.dropped = false});

  final String text;
  final int index;

  /// Tireli kelimenin yalin hali ('self-esteem'); duz kelimede null.
  final String? lemma;

  /// "sportin'" gibi dusen g: kesme isaretli -in.
  final bool dropped;

  @override
  String toString() => 'Token($text, $index${lemma != null ? ', lemma: $lemma' : ''}${dropped ? ', dropped' : ''})';
}

// ---- kelimelere bolme: spaCy'nin ingilizce kurallarina yakin. "I'm" -> I + 'm (harf degil, atlanir), "can't" -> ca + n't,
// "e-mail" -> e + mail ('e' tek harf, atlanir). Sadece harflerden olusan parcalar kelimedir (token.is_alpha).
final _word = RegExp(r"\p{L}+(?:['’]\p{L}+)*", unicode: true); // WORD
final _clitic = RegExp(r"^(.*?)(n['’]t|['’](?:m|s|re|ve|ll|d))$", caseSensitive: false); // CLITIC
final _apostrophe = RegExp(r"['’]");
final _ai = RegExp(r'^[ai]$', caseSensitive: false);
final _droppedG = RegExp(r'[a-z]{2}in$', caseSensitive: false);
final _apostropheAlone = RegExp(r"^['’](?!\p{L})", unicode: true);

// TIRELI KELIMELER (sadece lex verilirse; bilgisayarda yok): 'self-esteem' TEK kelimedir - eskiden self + esteem diye iki ayri kelime cikiyordu
// (VocabTV kullanicisi 2026-11-23). Once tireli hali, sonra bitisik hali (good-bye -> goodbye) seviye listesinde aranir; yoksa parcalara bolunur.
final _chain = RegExp(r"(?<![\p{L}'’-])\p{L}+(?:-\p{L}+)+(?![\p{L}-])", unicode: true); // CHAIN
final _iesEnd = RegExp(r'ies$');
final _sEnd = RegExp(r's$');

String compoundLemma(String chain, Lexicon lex) {
  final w = jsLower(chain);
  final parts = w.split('-');
  // JS replace(regex) ilk eslesmeyi degistirir; $ ile tek eslesme var
  for (final c in [w, w.replaceFirst(_iesEnd, 'y'), w.replaceFirst(_sEnd, '')]) {
    if (c != 'e-mail' && lex.hasLevel(c)) return c;
  }
  if (parts.every((p) => p == parts[0])) return ''; // bye-bye, ha-ha, no-no-no
  final joined = lemmaOf(parts.join(), lex);
  return joined.length > 4 && lex.hasLevel(joined) ? joined : '';
}

/// Kekeleme parcasi mi: 'wh-what', 'th-then' -> 'wh', 'th' (kelime degil).
bool _stutter(String part, String after, Lexicon lex) {
  final p = jsLower(part);
  return p.length <= 3 &&
      after.startsWith('-') &&
      jsLower(after.substring(1)).startsWith(p) &&
      !lex.hasLevel(p) &&
      !lex.stop.contains(p);
}

List<Token> tokenize(String sentence, [Lexicon? lex]) {
  final out = <Token>[];
  var skipTo = 0;
  final chains = <int, Token>{}; // baslangic -> tireli kelime
  if (lex != null && sentence.contains('-')) {
    for (final m in _chain.allMatches(sentence)) {
      final lemma = compoundLemma(m[0]!, lex);
      if (lemma.isNotEmpty) chains[m.start] = Token(m[0]!, m.start, lemma: lemma);
    }
  }
  for (final match in _word.allMatches(sentence)) {
    if (match.start < skipTo) continue;
    final chain = chains[match.start];
    if (chain != null) {
      out.add(chain);
      skipTo = chain.index + chain.text.length;
      continue;
    }
    var word = match[0]!;
    if (lex != null && _stutter(word, sentence.substring(match.start + word.length), lex)) continue;
    final clitic = _clitic.firstMatch(word);
    if (clitic != null && clitic[1]!.isNotEmpty) word = clitic[1]!; // ekler (n't, 's...) harf disi sayilir ve atlanir
    for (final part in word.split(_apostrophe)) {
      if (part.isEmpty || (part.length == 1 && !_ai.hasMatch(part))) continue;
      final dropped = _droppedG.hasMatch(part) && _apostropheAlone.hasMatch(sentence.substring(match.start + match[0]!.length));
      out.add(Token(part, match.start, dropped: dropped));
    }
  }
  return out;
}

final _pluralLike = RegExp(r'(ss|us|is|ous)$');

// ---- yalin hal: once tablo (spaCy'nin gercek bolumlerde verdigi), yoksa basit ek kurallari + sozlukte var mi kontrolu
String lemmaOf(String word, Lexicon lex) {
  final w = jsLower(word);
  final listed = lex.lemmas[w];
  if (listed != null && listed.isNotEmpty) return listed;
  if (lex.hasLevel(w) || lex.stop.contains(w)) return w;
  final cands = <String>[];
  // cogul: once en basit (-s), sonra -es / -ies: 'codes' -> 'code' (eskiden 'cod'), 'cares' -> 'care'
  if (w.endsWith('s') && !w.endsWith('ss') && w.length > 3) cands.add(w.substring(0, w.length - 1));
  if (w.endsWith('ies') && w.length > 4) cands.add('${w.substring(0, w.length - 3)}y');
  if (w.endsWith('es') && w.length > 3) cands.add(w.substring(0, w.length - 2));
  for (final suf in ['ing', 'ed']) {
    if (w.endsWith(suf) && w.length > suf.length + 2) {
      final stem = w.substring(0, w.length - suf.length);
      cands.addAll(['${stem}e', stem]);
      if (stem.length > 2 && stem[stem.length - 1] == stem[stem.length - 2]) cands.add(stem.substring(0, stem.length - 1));
      if (suf == 'ed' && stem.endsWith('i')) cands.add('${stem.substring(0, stem.length - 1)}y');
    }
  }
  for (final c in cands) {
    if (lex.hasLevel(c)) return c;
  }
  // sozlukte yok ama acikca cogul: 'decoys' -> 'decoy' (spaCy de boyle yapiyor)
  if (w.endsWith('s') && !_pluralLike.hasMatch(w) && w.length > 4) return w.substring(0, w.length - 1);
  return w;
}

/// Cumledeki parcanin yalin hali. "sportin'", "nothin'" (dusen g): kesme isareti varsa, kelime taninmiyorsa ve -g'li hali taniniyorsa odur.
String tokenLemma(Token token, Lexicon lex) {
  final chain = token.lemma;
  if (chain != null && chain.isNotEmpty) return chain; // tireli kelime
  final lower = jsLower(token.text);
  final lemma = lemmaOf(lower, lex);
  if (!token.dropped || lex.hasLevel(lemma) || lex.stop.contains(lemma)) return lemma;
  final full = lemmaOf('${lower}g', lex);
  return lex.hasLevel(full) || lex.stop.contains(full) ? full : lemma;
}

const _listSuffixes = [
  ['ies', 'y'], ['es', ''], ['s', ''], ['ing', ''], ['ing', 'e'], ['ed', ''], ['ed', 'e'], ['ly', ''], ['ally', 'al'], ['est', ''], ['est', 'e'], //
];

bool inList(String lemma, Lexicon lex) {
  // cefr_lookup.in_cefr_list
  if (lex.listed.contains(lemma)) return true;
  for (final pair in _listSuffixes) {
    final suffix = pair[0];
    if (lemma.endsWith(suffix) &&
        lemma.length - suffix.length >= 3 &&
        lex.listed.contains(lemma.substring(0, lemma.length - suffix.length) + pair[1])) {
      return true;
    }
  }
  return false;
}

final _upperStart = RegExp(r'^\p{Lu}', unicode: true);
final _lowerStart = RegExp(r'^\p{Ll}', unicode: true);

// isim adayi (tokenize_lemmatize.is_name'in sozluk tabanli yaklasigi): buyuk harfle baslayan, BAGIRMA olmayan, islevsel olmayan;
// cumle ortasinda ya da cumle basinda hitap ('Mara, wait!') - ve kucuk hali bilinen bir kelime degil.
bool nameCandidate(Token token, int position, String sentence, Lexicon lex) {
  final t = token.text;
  if (!_upperStart.hasMatch(t) || (t.length > 1 && jsIsUpper(t))) return false;
  final lower = jsLower(t);
  if (lex.stop.contains(lower) || lex.intj.contains(lower)) return false;
  final chain = token.lemma;
  final known = lex.hasLevel(chain != null && chain.isNotEmpty ? chain : lemmaOf(lower, lex));
  if (position > 0) return !known;
  // JS trimStart()[0]: ilk UTF-16 birimi
  final rest = sentence.substring(token.index + t.length).trimLeft();
  return !known && rest.isNotEmpty && ',?!:;'.contains(rest[0]);
}

/// summarize satiri (cefr_lookup.summarize_by_word ile ayni alanlar).
class WordRow {
  const WordRow({
    required this.lemma,
    required this.cefrLevel,
    required this.count,
    required this.exampleSentence,
    required this.firstSeen,
    required this.isName,
  });

  final String lemma;

  /// 'A0' (islevsel), 'A1'...'C2', 'UNKNOWN' (listede yok ya da isim).
  final String cefrLevel;
  final int count;
  final String exampleSentence;

  /// Ilk gectigi cumlenin sirasi.
  final int firstSeen;
  final bool isName;

  /// VocabTV ile ayni anahtarlar.
  Map<String, Object> toJson() => {
        'lemma': lemma,
        'cefr_level': cefrLevel,
        'count': count,
        'example_sentence': exampleSentence,
        'first_seen': firstSeen,
        'is_name': isName,
      };

  @override
  String toString() => 'WordRow(${toJson()})';
}

class _Entry {
  _Entry(this.lemma, this.cefrLevel, this.exampleSentence, this.firstSeen);
  final String lemma;
  final String cefrLevel;
  final String exampleSentence;
  final int firstSeen;
  int count = 0;
  int names = 0;
  int lower = 0;
  bool inList = false;
}

typedef TokenizeFn = List<Token> Function(String sentence, Lexicon lex);
typedef TokenLemmaFn = String Function(Token token, Lexicon lex);
typedef InListFn = bool Function(String lemma, Lexicon lex);
typedef NameCandidateFn = bool Function(Token token, int position, String sentence, Lexicon lex);

/// Cumleler -> kelime satirlari (cefr_lookup.summarize_by_word ile ayni kurallar).
/// Istege bagli fonksiyonlar: Ingilizce disi dil kendi kelime ayirma / kok / liste / isim kuralini verir (JS helpers);
/// verilmezse Ingilizce kurallar.
List<WordRow> summarize(
  List<String> sentences,
  Lexicon lex, {
  TokenizeFn tokenizer = tokenize,
  TokenLemmaFn lemmaFn = tokenLemma,
  InListFn listedFn = inList,
  NameCandidateFn nameFn = nameCandidate,
}) {
  final summary = <String, _Entry>{}; // Dart Map de JS Map gibi eklenme sirasini korur
  for (var sentenceId = 0; sentenceId < sentences.length; sentenceId++) {
    final sentence = sentences[sentenceId];
    final tokens = tokenizer(sentence, lex);
    for (var position = 0; position < tokens.length; position++) {
      final token = tokens[position];
      final lower = jsLower(token.text);
      final lemma = lemmaFn(token, lex);
      final fn = lex.stop.contains(lower) || lex.stop.contains(lemma) || lex.intj.contains(lemma);
      final entry = summary.putIfAbsent(
        lemma,
        () => _Entry(lemma, fn ? 'A0' : (lex.levelOf(lemma) ?? 'UNKNOWN'), sentence, sentenceId),
      );
      entry.count += 1;
      if (nameFn(token, position, sentence, lex)) entry.names += 1;
      if (_lowerStart.hasMatch(token.text)) entry.lower += 1;
      entry.inList = entry.inList || listedFn(lemma, lex);
    }
  }
  final out = <WordRow>[];
  for (final e in summary.values) {
    final isName = e.cefrLevel != 'A0' && !e.inList && e.lower == 0 && e.names / e.count >= nameShare;
    out.add(WordRow(
      lemma: e.lemma,
      cefrLevel: isName ? 'UNKNOWN' : e.cefrLevel,
      count: e.count,
      exampleSentence: e.exampleSentence,
      firstSeen: e.firstSeen,
      isName: isName,
    ));
  }
  // JS Array.sort kararli; Dart List.sort degil -> esitlerde eklenme sirasi indeksle korunur
  final indexed = out.asMap().entries.toList()
    ..sort((a, b) {
      final c = a.value.firstSeen.compareTo(b.value.firstSeen);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  return [for (final e in indexed) e.value];
}
