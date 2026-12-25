import 'package:cloud_firestore/cloud_firestore.dart';

/// `lexicon/{lemma}` (docs/04 #10): yoneticinin seviye duzeltmeleri ve yeni kelimeler.
class AdminWord {
  const AdminWord({required this.lemma, required this.level, this.pos = ''});

  final String lemma;
  final String level;
  final String pos;

  static const fLemma = 'lemma';
  static const fLevel = 'level';
  static const fPos = 'pos';
  static const levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2', 'UNKNOWN'];

  factory AdminWord.fromMap(Map<String, dynamic> map) => AdminWord(
        lemma: map[fLemma] as String? ?? '',
        level: map[fLevel] as String? ?? 'UNKNOWN',
        pos: map[fPos] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {fLemma: lemma, fLevel: level, fPos: pos};
}

/// `translations/{lemma}_{lang}` (docs/04 #11). Yonetici ekranindan yazilan her ceviri 'manual'.
class AdminTranslation {
  const AdminTranslation({required this.lemma, required this.text, this.lang = 'tr', this.source = 'manual'});

  final String lemma;
  final String text;
  final String lang;
  final String source;

  String get id => '${lemma}_$lang';

  static const fLemma = 'lemma';
  static const fLang = 'lang';
  static const fText = 'text';
  static const fSource = 'source';
  static const fUpdatedBy = 'updatedBy';
  static const fUpdatedAt = 'updatedAt';
  static const maxTextLength = 200;

  factory AdminTranslation.fromMap(Map<String, dynamic> map) => AdminTranslation(
        lemma: map[fLemma] as String? ?? '',
        text: map[fText] as String? ?? '',
        lang: map[fLang] as String? ?? 'tr',
        source: map[fSource] as String? ?? 'manual',
      );

  Map<String, dynamic> toMap(String updatedBy) => {
        fLemma: lemma,
        fLang: lang,
        fText: text,
        fSource: source,
        fUpdatedBy: updatedBy,
        fUpdatedAt: FieldValue.serverTimestamp(),
      };
}
