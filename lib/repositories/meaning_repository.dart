import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;

import '../core/collections.dart';
import '../core/text/lexicon.dart';
import '../core/text/meanings.dart';
import '../services/word_data_loader.dart';

/// Paketle gelen sozluk + anlamlar, uygulama boyunca BIR KEZ okunur (lexicon 330 KB, anlamlar 1.2 MB; her ekranda
/// yeniden cozmek acilisi yavaslatiyordu).
/// rootBundle.loadString degil load + utf8: buyuk dosyada loadString compute() (ayri isolate) kullaniyor, widget
/// testinde sahte zamanda hic bitmiyordu.
class WordData {
  WordData._();

  static Future<Lexicon>? _lexicon;
  static Future<Meanings>? _meanings;
  static Lexicon? _lexiconValue;
  static Meanings? _meaningsValue;

  static Future<String> _asset(String key) async {
    final data = await rootBundle.load(key);
    return utf8.decode(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
  }

  // Yuklenen deger ayrica saklanir ve her cagrida YENI Future verilir: baska bir zone'da (testin setUpAll'i) olusmus
  // tamamlanmis Future'in devami o zone'da calisiyor, widget testinin sahte saatinde hic gelmiyordu.
  static Future<Lexicon> lexicon() {
    final v = _lexiconValue;
    if (v != null) return Future.value(v);
    return _lexicon ??= _asset(WordDataLoader.lexiconAsset).then((s) => _lexiconValue = Lexicon.fromJsonString(s));
  }

  static Future<Meanings> meanings() {
    final v = _meaningsValue;
    if (v != null) return Future.value(v);
    return _meanings ??= _asset(WordDataLoader.meaningsAsset).then((s) => _meaningsValue = Meanings.fromJsonString(s));
  }

  /// Testler veriyi dosyadan bir kez okuyup verir (rootBundle beklemesin).
  @visibleForTesting
  static void debugSet({Lexicon? lexicon, Meanings? meanings}) {
    if (lexicon != null) _lexiconValue = lexicon;
    if (meanings != null) _meaningsValue = meanings;
  }
}

/// Kelimenin seviyesi ve Turkce anlami. Anlam once ortak ceviri tablosundan (translations/{lemma}_tr; ogretmen/admin
/// duzeltmis olabilir), yoksa paketteki Wiktionary anlamlarindan.
class MeaningRepository {
  MeaningRepository(this._db);

  final FirebaseFirestore _db;

  static const lang = 'tr';
  static const fText = 'text';

  static String translationId(String lemma) => '${lemma}_$lang';

  /// Bos metin: anlam bulunamadi.
  Future<String> translationOf(String lemma) async {
    final snap = await _db.collection(Collections.translations).doc(translationId(lemma)).get();
    final text = snap.data()?[fText];
    if (text is String && text.trim().isNotEmpty) return text.trim();
    return (await WordData.meanings()).meaningOf(lemma);
  }

  /// Ayrintili anlamlar (tur bazli), yalnizca paketten.
  Future<List<MeaningGroup>> meaningGroups(String lemma) async => (await WordData.meanings()).meaningsOf(lemma);

  /// Paketteki CEFR seviyesi; listede yoksa 'UNKNOWN'.
  Future<String> levelOf(String lemma) async => (await WordData.lexicon()).levelOf(lemma) ?? 'UNKNOWN';
}
