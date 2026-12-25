import 'dart:convert';
import 'dart:io';

// Kurallar (firebase/firestore.rules) alan listelerinin DOGRULUK KAYNAGI. Model/repository testleri yazdiklari
// alanlari buradan okunan listeyle karsilastirir: kural degisip model unutulursa test kirilir.
// Testler paket kokunden calisir (flutter test), yollar ona gore.

String _rules() => File('firebase/firestore.rules').readAsStringSync();

String _block(String collection) {
  final rules = _rules();
  final start = rules.indexOf('match /$collection/{');
  if (start < 0) throw ArgumentError('Kuralda koleksiyon yok: $collection');
  final next = rules.indexOf('match /', start + 1);
  return rules.substring(start, next < 0 ? rules.length : next);
}

List<String> _quoted(String s) => [for (final m in RegExp(r"'(\w+)'").allMatches(s)) m.group(1)!];

/// Koleksiyonun kural blogundaki ilk onlyKeys([...]) listesi (olusturmada izinli alanlar).
List<String> ruleCreateKeys(String collection) {
  final m = RegExp(r'onlyKeys\(\[([^\]]*)\]\)').firstMatch(_block(collection));
  if (m == null) throw ArgumentError('onlyKeys yok: $collection');
  return _quoted(m.group(1)!);
}

/// Koleksiyonun kural blogundaki butun changedOnly([...]) listeleri (guncellemede degisebilen alanlar).
List<List<String>> ruleUpdateKeys(String collection) => [
      for (final m in RegExp(r'changedOnly\(\[([^\]]*)\]\)').allMatches(_block(collection))) _quoted(m.group(1)!),
    ];

/// Kurallardaki butun kok koleksiyon adlari.
Set<String> ruleCollections() => {
      for (final m in RegExp(r'match /(\w+)/\{').allMatches(_rules()))
        if (m.group(1) != 'databases') m.group(1)!,
    };

/// firebase/seed/roles.json: rol -> {name, perms}.
Map<String, dynamic> seedRoles() =>
    jsonDecode(File('firebase/seed/roles.json').readAsStringSync()) as Map<String, dynamic>;
