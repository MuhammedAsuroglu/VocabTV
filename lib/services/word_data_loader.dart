import 'package:flutter/services.dart' show rootBundle;

import '../core/text/lexicon.dart';
import '../core/text/meanings.dart';

/// Kelime verisini uygulama paketinden (assets/data/) okuyan ince sarmalayici. Is mantigi core/'da: Lexicon.fromJsonString /
/// Meanings.fromJsonString metin alir; testler ayni dosyalari File ile okur (rootBundle'siz). pubspec.yaml'da assets/data/ girdisi gerekir.
class WordDataLoader {
  const WordDataLoader._();

  static const lexiconAsset = 'assets/data/lexicon.json';
  static const meaningsAsset = 'assets/data/meanings_tr.json';

  static Future<Lexicon> lexicon() async => Lexicon.fromJsonString(await rootBundle.loadString(lexiconAsset));

  static Future<Meanings> meanings() async => Meanings.fromJsonString(await rootBundle.loadString(meaningsAsset));
}
