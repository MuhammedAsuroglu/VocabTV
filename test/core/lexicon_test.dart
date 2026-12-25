import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/text/compounds.dart';
import 'package:vocabtv_flutter/core/text/js_case.dart';
import 'package:vocabtv_flutter/core/text/lexicon.dart';
import 'package:vocabtv_flutter/core/text/meanings.dart';
import 'package:vocabtv_flutter/core/text/text_pipeline.dart';

// Altin ornekler: test/fixtures/lexicon.json = VocabTV'nin KENDI JS kodunun (lexicon.js, dictionary.js) ciktisi
// (node tool/lexicon_fixture.mjs). Cumleler bu proje icin elle yazildi; telifli altyazi yok.
// pubspec'te assets girdisi olmasa da calissin diye veri File ile okunur (rootBundle degil).
final Map<String, dynamic> _fx = jsonDecode(File('test/fixtures/lexicon.json').readAsStringSync()) as Map<String, dynamic>;
final Lexicon lex = Lexicon.fromJsonString(File('assets/data/lexicon.json').readAsStringSync());
final Meanings meanings = Meanings.fromJsonString(File('assets/data/meanings_tr.json').readAsStringSync());

Map<String, Object> _tokenJson(Token t, {String? resolved, bool? name}) => {
      'text': t.text,
      'index': t.index,
      if (t.dropped) 'dropped': true,
      'lemma': ?t.lemma,
      'resolved': ?resolved,
      'name': ?name,
    };

List<String> _lemmas(String s) => [for (final t in tokenize(s, lex)) tokenLemma(t, lex)];

void main() {
  group('T-LEX-1: JS ile ayni kelimeler (altin ornek)', () {
    for (final c in (_fx['tokens'] as List).cast<Map<String, dynamic>>()) {
      final s = c['sentence'] as String;
      test(s, () {
        expect([for (final t in tokenize(s)) _tokenJson(t)], c['plain'], reason: 'sozluksuz');
        final tokens = tokenize(s, lex);
        expect([
          for (var i = 0; i < tokens.length; i++)
            _tokenJson(tokens[i], resolved: tokenLemma(tokens[i], lex), name: nameCandidate(tokens[i], i, s, lex)),
        ], c['tokens']);
      });
    }
  });

  test('T-LEX-2: lemmaOf ve inList ${(_fx['lemmaOf'] as Map).length} kelimede JS ile ayni', () {
    final want = (_fx['lemmaOf'] as Map).cast<String, String>();
    final listed = (_fx['inList'] as Map).cast<String, bool>();
    final wrong = <String>[];
    want.forEach((w, lemma) {
      final got = lemmaOf(w, lex);
      if (got != lemma || inList(got, lex) != listed[w]) wrong.add('$w: $got != $lemma');
    });
    expect(wrong, isEmpty);
  });

  test('T-LEX-3: tireli kelimeler (compoundLemma) JS ile ayni', () {
    (_fx['compound'] as Map).cast<String, String>().forEach((chain, want) => expect(compoundLemma(chain, lex), want, reason: chain));
  });

  for (final s in (_fx['summaries'] as List).cast<Map<String, dynamic>>()) {
    test('T-LEX-4: summarize JS ile ayni: ${s['name']}', () {
      final sentences = (s['sentences'] as List).cast<String>();
      expect([for (final r in summarize(sentences, lex)) r.toJson()], s['rows']);
    });
  }

  test('ornek/deniz_feneri.srt: Dart cumle hatti JS ile ayni cumleleri verir', () {
    final srt = (_fx['summaries'] as List).cast<Map<String, dynamic>>().firstWhere((s) => s['name'] == 'deniz_feneri.srt');
    expect(toSentences(File('ornek/deniz_feneri.srt').readAsStringSync()).sentences, srt['sentences']);
  });

  // ---- VocabTV mobile/tests/*.test.js'teki elle yazilmis ornekler
  test('core.test.js: ekler ve tireler spaCy kurali', () {
    expect(tokenize("I'm sure it can't be an e-mail, Mara. Don't go!").map((t) => t.text),
        ['I', 'sure', 'it', 'ca', 'be', 'an', 'mail', 'Mara', 'Do', 'go']);
    expect(lemmaOf('went', lex), 'go');
    expect(lemmaOf('codes', lex), 'code');
    expect(lemmaOf('decoys', lex), 'decoy');
  });

  test('core.test.js: ornek bolum (deniz feneri) seviye, isim, ornek cumle', () {
    final rows = summarize(toSentences(File('ornek/deniz_feneri.srt').readAsStringSync()).sentences, lex);
    final by = {for (final r in rows) r.lemma: r};
    expect(by['lighthouse']!.cefrLevel, isNot('UNKNOWN'));
    expect(by['the']!.cefrLevel, 'A0');
    expect(by['mara']!.isName, isTrue);
    expect(by['hear']!.count, greaterThanOrEqualTo(1));
    expect(by['hear']!.exampleSentence, contains('hear'));
  });

  test('lexicon_plural.test.js: cogulu ayri kelime olanlar tekile inmez', () {
    for (final w in ['odds', 'news', 'goods', 'savings', 'species', 'series']) {
      expect(lemmaOf(w, lex), w);
    }
    expect(lemmaOf('cats', lex), 'cat');
    expect(lemmaOf('codes', lex), 'code');
    expect(lemmaOf('media', lex), 'media');
    expect(lemmaOf('data', lex), 'data');
    for (final w in ['criteria', 'phenomena', 'bacteria', 'agenda']) {
      expect(lemmaOf(w, lex), w);
    }
    expect(lemmaOf('theses', lex), 'thesis');
    expect(lemmaOf('crises', lex), 'crisis');
    expect(lemmaOf('hypotheses', lex), 'hypothesis');
    expect(lemmaOf('indices', lex), 'index');
  });

  test('compounds.test.js: tireli kelime tek kelime, kekeleme kelime degil', () {
    expect(_lemmas('Her self-esteem is low.'), ['she', 'self-esteem', 'be', 'low']);
    final rows = summarize(['Her self-esteem is low.', 'A well-known man.'], lex);
    expect(rows.firstWhere((w) => w.lemma == 'self-esteem').cefrLevel, 'B2');
    expect(rows.firstWhere((w) => w.lemma == 'well-known').cefrLevel, 'A2');
    expect(rows.any((w) => w.lemma == 'esteem'), isFalse);
    expect(_lemmas('T-shirts and Grown-ups'), ['t-shirt', 'and', 'grown-up']);
    expect(compoundLemma('good-bye', lex), 'goodbye');
    expect(compoundLemma('e-mail', lex), 'email');
    expect(_lemmas('a Rick-level plan'), ['a', 'rick', 'level', 'plan']);
    for (final w in ['bye-bye', 'uh-huh', 'twenty-one', 'I-I', 'ha-ha']) {
      expect(compoundLemma(w, lex), '', reason: w);
    }
    expect(_lemmas('Wh-what? Th-then w-we go.'), ['what', 'then', 'we', 'go']);
    for (final s in ["It's a so-called self-esteem test.", 'Wait - well-known, right?']) {
      for (final t in tokenize(s, lex)) {
        expect(s.substring(t.index, t.index + t.text.length), t.text);
      }
    }
    expect(tokenize('Her self-esteem').map((t) => t.text), ['Her', 'self', 'esteem']); // sozluksuz: bilgisayarla ayni
    expect(compounds['self-esteem'], 'B2');
  });

  test("web_word.test.js: dusen g (sportin') yalin hale doner", () {
    final rows = summarize(["He is sportin' a hat."], lex);
    expect(rows.any((w) => w.lemma == 'sport'), isTrue);
    expect(rows.any((w) => w.lemma == 'sportin'), isFalse);
  });

  test("proto_words.test.js: 'constructor' gibi kelimeler siradan kelime", () {
    expect(lemmaOf('constructor', lex), 'constructor');
    final rows = summarize(['The constructor called toString and hasOwnProperty.', 'Two constructors here, and valueOf too.'], lex);
    expect(rows.every((r) => r.lemma.isNotEmpty), isTrue);
  });

  test('js_case: JS toLowerCase / toUpperCase ozel kurallari', () {
    expect(jsLower('İstanbul'), 'i\u0307stanbul');
    expect(jsLower('ΟΔΟΣ ΑΣ'), 'οδος ας');
    expect(jsLower('ΣΑ'), 'σα');
    expect(jsLower('Hello'), 'hello');
    expect(jsIsUpper('NASA'), isTrue);
    expect(jsIsUpper('STRAßE'), isFalse); // JS: 'STRASSE'
    expect(jsIsUpper('Nasa'), isFalse);
  });

  group('T-LEX-5: Turkce anlamlar JS dictionary.js ile ayni', () {
    test('veri boyutu ve kapsam', () {
      expect(File('assets/data/meanings_tr.json').lengthSync(), lessThan(1500000));
      expect(meanings.length, greaterThan(5000));
    });
    final cases = (_fx['meanings'] as List).cast<Map<String, dynamic>>();
    test('${cases.length} kelimede kisa karsilik, fiil karsiligi, belirsizlik ve tur bazli anlamlar', () {
      for (final c in cases) {
        final w = c['word'] as String;
        expect(meanings.meaningOf(w), c['translate'], reason: w);
        expect(meanings.meaningOf(w, pos: 'verb'), c['verb'], reason: '$w (verb)');
        expect(meanings.uncertain(w), c['uncertain'], reason: w);
        expect([for (final g in meanings.meaningsOf(w)) {'pos': g.pos, 'terms': g.terms}], c['meanings'], reason: w);
      }
    });
    test("'run' Turkcesi kosmak", () {
      expect(meanings.meaningOf('run'), startsWith('koşmak'));
    });
    test('cekimli hal yalin hale iner, bilinmeyen kelime bos', () {
      expect(meanings.meaningOf('cats'), meanings.meaningOf('cat'));
      expect(meanings.meaningOf('cat'), isNotEmpty);
      expect(meanings.meaningOf('qwzxv'), '');
      expect(meanings.meaningsOf('qwzxv'), isEmpty);
    });
  });
}
