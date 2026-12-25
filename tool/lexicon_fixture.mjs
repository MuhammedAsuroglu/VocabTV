// Altin ornek uretici: VocabTV'nin KENDI lexicon.js'ini calistirip test/fixtures/lexicon.json yazar.
// Dart lexicon.dart ayni girdiye ayni ciktiyi vermeli (test/core/lexicon_test.dart).
// Kullanim (repo kokunden): node tool/lexicon_fixture.mjs C:/Dev/NLP
// VocabTV klasorune SADECE okur. Cumleler bu proje icin elle yazildi (telifli altyazi yok);
// ornek/deniz_feneri.srt kullanicinin kendi yazdigi kisa hikaye.
import { readFileSync, writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

const root = (process.argv[2] || 'C:/Dev/NLP').replace(/\\/g, '/');
const core = (name) => pathToFileURL(`${root}/mobile/www/js/core/${name}`).href;
const L = await import(core('lexicon.js'));
const T = await import(core('text.js'));

const lex = L.prepareLexicon(JSON.parse(readFileSync(`${root}/mobile/www/data/lexicon.json`, 'utf8')));

const SENTENCES = [
  "I'm sure it can't be an e-mail, Mara. Don't go!",
  'Her self-esteem is low.',
  'A well-known man.',
  'T-shirts and Grown-ups',
  'a Rick-level plan',
  'Wh-what? Th-then w-we go.',
  'a re-read book',
  "It's a so-called self-esteem test.",
  'Wait - well-known, right?',
  "He is sportin' a hat and nothin' else.",
  'He was runnin’ fast, wasn’t he?',
  'Good-bye, Tom! See you at the check-up.',
  'Uh-huh, bye-bye, twenty-one ha-ha.',
  'The constructor called toString and hasOwnProperty.',
  'Two constructors here, and valueOf too.',
  'Odds are we will be fine, the news said.',
  'The media used the data from three theses about crises.',
  'NASA sent a rocket. OK, Kemal, listen!',
  'Mara, wait! Mara is not here.',
  'Kemal went home; Kemal codes every night.',
  'Ayşe ve Çağrı İstanbul’da kaldı.',
  'Hopping hats and scars under the stars.',
  'They decoys were cheaper than the walkie-talkies.',
  "We've got a so-so ex-wife and a sci-fi six-pack.",
  'I a i A o u.',
  "Y'all don't know what you're doin', do ya?",
  'Ice-cold mother-in-law, e-mail me.',
  'Frodo? Frodo! Where is Frodo going?',
  'Is it raining? Yes, it rained yesterday and it rains today.',
  'She studied, he tried, they played.',
  'The thinnest dancers were dancing happily.',
  'Self-Esteem, SELF-ESTEEM and self-esteems.',
];

const srt = readFileSync(new URL('../ornek/deniz_feneri.srt', import.meta.url), 'utf8');
const srtSentences = T.toSentences(srt).sentences;

const tokens = SENTENCES.map((s) => ({
  sentence: s,
  plain: L.tokenize(s).map((t) => ({ text: t.text, index: t.index, ...(t.dropped ? { dropped: true } : {}) })),
  tokens: L.tokenize(s, lex).map((t, position) => ({
    text: t.text, index: t.index, ...(t.dropped ? { dropped: true } : {}), ...(t.lemma ? { lemma: t.lemma } : {}),
    resolved: L.tokenLemma(t, lex), name: L.nameCandidate(t, position, s, lex),
  })),
}));

// kok kurallari: tablo kelimeleri + seviye listesinden bir orneklem ve cekimli halleri
const words = new Set(['went', 'codes', 'decoys', 'odds', 'news', 'goods', 'savings', 'species', 'series', 'cats', 'media', 'data',
  'criteria', 'phenomena', 'bacteria', 'agenda', 'theses', 'crises', 'hypotheses', 'indices', 'hopping', 'hats', 'stars', 'scars',
  'constructor', 'constructors', 'tostring', 'valueof', 'hasownproperty', '__proto__', 'prototype', 'studied', 'tried', 'stopped',
  'buses', 'boxes', 'glasses', 'status', 'virus', 'basis', 'famous', 'thinnest', 'happily', 'politically']);
const lemmaKeys = Object.keys(lex.lemmas);
lemmaKeys.forEach((w, i) => { if (i % 3 === 0) words.add(w); });
const levelKeys = Object.keys(raw().levels);
levelKeys.forEach((w, i) => {
  if (i % 15 !== 0 || /[^a-z]/.test(w)) return;
  for (const suf of ['', 's', 'es', 'ed', 'ing', 'ies', 'ly']) words.add(w + suf);
});
function raw() { return JSON.parse(readFileSync(`${root}/mobile/www/data/lexicon.json`, 'utf8')); }

// prototipsiz nesne: duz {} icinde '__proto__' anahtari yazilinca anahtar olmuyor, prototip degisiyordu
const lemmaOf = Object.create(null), inList = Object.create(null);
for (const w of words) { lemmaOf[w] = L.lemmaOf(w, lex); inList[w] = L.inList(lemmaOf[w], lex); }

const chains = ['self-esteem', 'well-known', 'good-bye', 'e-mail', 'bye-bye', 'uh-huh', 'twenty-one', 'I-I', 'ha-ha', 'so-so',
  'T-shirts', 'Grown-ups', 'Rick-level', 'walkie-talkies', 'mother-in-law', 're-read', 'ice-cold', 'no-no-no', 'sci-fi', 'x-ray', 'X-rays'];
const compound = Object.fromEntries(   // fromEntries __proto__'yu kendi anahtari yapar
chains.map((c) => [c, L.compoundLemma(c, lex)]));

const summaries = [
  { name: 'cumleler', sentences: SENTENCES, rows: L.summarize(SENTENCES, lex) },
  { name: 'deniz_feneri.srt', sentences: srtSentences, rows: L.summarize(srtSentences, lex) },
];

// Turkce anlam: VocabTV dictionary.js TAM Wiktionary dosyasiyla; Dart ayni sonucu alt kumeden (assets/data/meanings_tr.json) vermeli.
// Once python tool/build_meanings.py calismis olmali.
const D = await import(core('dictionary.js'));
const wik = JSON.parse(readFileSync(`${root}/data/cefr/wiktionary_en_tr.json`, 'utf8'));
const subset = Object.keys(JSON.parse(readFileSync(new URL('../assets/data/meanings_tr.json', import.meta.url), 'utf8')));
const meaningWords = ['run', 'pass', 'excuse', 'bank', 'self-esteem', 'go', 'book', 'light', 'odd', 'news'].filter((w) => subset.includes(w));
subset.forEach((w, i) => { if (i % 20 === 0) meaningWords.push(w); });
const meanings = meaningWords.map((w) => ({ word: w, translate: D.translate(wik, w), verb: D.translate(wik, w, 'verb'),
  uncertain: D.uncertain(wik, w), meanings: D.meanings(wik, w) }));

const out = { _doc: 'node tool/lexicon_fixture.mjs uretti (VocabTV mobile/www/js/core/lexicon.js + dictionary.js ciktisi). Elle degistirme.',
  tokens, lemmaOf, inList, compound, summaries, meanings };
writeFileSync(new URL('../test/fixtures/lexicon.json', import.meta.url), JSON.stringify(out) + '\n');
console.log('words', words.size, 'sentences', SENTENCES.length, 'srt', srtSentences.length);
