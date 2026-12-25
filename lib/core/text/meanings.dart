// Uygulamayla gelen Turkce anlamlar (assets/data/meanings_tr.json; Wiktionary, CC BY-SA 4.0): internetsiz kelime karsiligi.
// VocabTV mobile/www/js/core/dictionary.js'in (senses, translate, uncertain, meanings) Ingilizce -> Turkce icin Dart karsiligi.
// Veri VocabTV data/cefr/wiktionary_en_tr.json'un lexicon.json kelimelerine indirilmis alt kumesi (python tool/build_meanings.py).
// Saf Dart; Flutter import etmez.

import 'dart:convert';

import 'js_case.dart';

final _labels = RegExp(r'\(([^)]*)\)');
final _labelSplit = RegExp(r'[,;]');
const _skip = {'slang', 'obsolete', 'archaic', 'dated', 'vulgar', 'dialectal', 'rare', 'historical', 'derogatory', 'offensive', 'euphemistic'};
// kisa karsilikta kullanim notu yok: 'affetmek (excuse me: affedersiniz)' -> 'affetmek'
final _hint = RegExp(r'\s*\([^)]*:[^)]*\)');

/// Bir anlam: tur (verb, noun...), Ingilizce aciklama, Turkce karsiliklar.
class Sense {
  const Sense({required this.pos, required this.sense, required this.tr, this.core = false, this.rev = false});

  factory Sense.fromJson(Map<String, dynamic> m) => Sense(
        pos: (m['pos'] as String?) ?? '',
        sense: (m['sense'] as String?) ?? '',
        tr: ((m['tr'] as List?) ?? const []).cast<String>(),
        core: _truthy(m['core']),
        rev: _truthy(m['rev']),
      );

  final String pos;
  final String sense;
  final List<String> tr;

  /// Temel karsilik (VocabTV core_tr.txt): varsa kisa ceviri sadece bunlardan.
  final bool core;

  /// Ters gecisle (Turkce -> Ingilizce sayfasindan) bulunmus: 'kesin degil' (≈).
  final bool rev;
}

bool _truthy(Object? v) => !(v == null || v == false || v == 0 || v == '');

/// dictionary.js usable(): argo / eski / kaba etiketli ya da cevirisiz anlam kullanilmaz.
bool usable(Sense s) {
  for (final m in _labels.allMatches(s.sense)) {
    if (m[1]!.split(_labelSplit).any((p) => _skip.contains(p.trim().toLowerCase()))) return false;
  }
  return s.tr.isNotEmpty;
}

/// Ingilizce sonek kurallari (-ies, -es, -s, -ing, -ed): cekimli hal sozlukte yoksa yalin hal denenir (dictionary.js baseForms).
List<String> baseForms(String word) {
  final out = <String>[];
  if (word.endsWith('ies') && word.length > 4) out.add('${word.substring(0, word.length - 3)}y');
  if (word.endsWith('es') && word.length > 3) out.add(word.substring(0, word.length - 2));
  if (word.endsWith('s') && !word.endsWith('ss') && word.length > 3) out.add(word.substring(0, word.length - 1));
  for (final suffix in ['ing', 'ed']) {
    if (word.endsWith(suffix) && word.length > suffix.length + 2) {
      final stem = word.substring(0, word.length - suffix.length);
      out.addAll([stem, '${stem}e']);
      if (stem.length > 2 && stem[stem.length - 1] == stem[stem.length - 2]) out.add(stem.substring(0, stem.length - 1));
      if (suffix == 'ed' && stem.endsWith('i')) out.add('${stem.substring(0, stem.length - 1)}y');
    }
  }
  return out;
}

/// Tur bazli anlam grubu (kelime kartindaki 'diger anlamlar').
class MeaningGroup {
  const MeaningGroup(this.pos, this.terms);
  final String pos;
  final List<String> terms;

  @override
  String toString() => 'MeaningGroup($pos, $terms)';
}

class Meanings {
  Meanings(this._data);

  factory Meanings.fromJsonString(String json) {
    final raw = jsonDecode(json) as Map<String, dynamic>;
    return Meanings({
      for (final e in raw.entries) e.key: [for (final s in e.value as List) Sense.fromJson(s as Map<String, dynamic>)],
    });
  }

  final Map<String, List<Sense>> _data;

  int get length => _data.length;

  /// dictionary.js senses(): kelime ya da yalin hallerinden ilk bulunanin kullanilabilir anlamlari.
  List<Sense> senses(String word) {
    final w = jsLower(word.trim());
    for (final candidate in [w, ...baseForms(w)]) {
      final found = (_data[candidate] ?? const <Sense>[]).where(usable).toList();
      if (found.isNotEmpty) return found;
    }
    return const [];
  }

  /// Kisa karsilik: ilk anlamin ilk kelimesi, farkliysa ikinci anlaminki ('yuvarlanmak; rulo'). Yoksa ''.
  /// pos ('verb' | 'noun' | 'adj') verilir ve o turun anlami varsa once o tur (dictionary.js translate).
  String meaningOf(String lemma, {String? pos}) {
    final picked = <String>[];
    var pool = senses(lemma);
    if (pool.isNotEmpty && pool[0].core) pool = pool.where((s) => s.core).toList();
    if (pos != null) {
      final same = pool.where((s) => s.pos == pos).toList();
      if (same.isNotEmpty) pool = same;
    }
    for (final sense in pool.take(2)) {
      final first = sense.tr.isNotEmpty ? sense.tr[0].replaceAll(_hint, '') : '';
      if (first.isNotEmpty && !picked.contains(first)) picked.add(first);
    }
    return picked.join('; ');
  }

  /// Karsilik ters gecisle mi bulundu (ekranda '≈').
  bool uncertain(String lemma) {
    final found = senses(lemma);
    return found.isNotEmpty && found[0].rev;
  }

  /// Tur bazli anlamlar, tur basina en fazla 6 karsilik (dictionary.js meanings).
  List<MeaningGroup> meaningsOf(String lemma) {
    final grouped = <String, List<String>>{};
    for (final sense in senses(lemma)) {
      final terms = grouped.putIfAbsent(sense.pos.isEmpty ? 'other' : sense.pos, () => []);
      for (final term in sense.tr) {
        if (!terms.contains(term) && terms.length < 6) terms.add(term);
      }
    }
    return [for (final e in grouped.entries) if (e.value.isNotEmpty) MeaningGroup(e.key, e.value)];
  }
}
