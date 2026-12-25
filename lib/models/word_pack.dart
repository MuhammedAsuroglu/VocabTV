import 'class_model_utils.dart';

/// `word_packs/{otomatik}` (docs/04 #21). Kural: title (1-100), level, ownerId, lemmas (liste, en fazla 500), createdAt.
class WordPack {
  const WordPack({
    required this.id,
    required this.title,
    required this.level,
    required this.ownerId,
    required this.lemmas,
    this.createdAt,
  });

  final String id;
  final String title;
  final String level;
  final String ownerId;
  final List<String> lemmas;
  final DateTime? createdAt;

  static const fTitle = 'title';
  static const fLevel = 'level';
  static const fOwnerId = 'ownerId';
  static const fLemmas = 'lemmas';
  static const fCreatedAt = 'createdAt';

  static const maxLemmas = 500;
  static const levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2', 'UNKNOWN'];

  factory WordPack.fromMap(String id, Map<String, dynamic> map) => WordPack(
    id: id,
    title: (map[fTitle] as String?) ?? '',
    level: (map[fLevel] as String?) ?? 'UNKNOWN',
    ownerId: (map[fOwnerId] as String?) ?? '',
    lemmas: [
      for (final l in (map[fLemmas] as List?) ?? const [])
        if (l is String) l,
    ],
    createdAt: dateOf(map[fCreatedAt]),
  );

  /// Ogretmenin yazdigi listeyi kelimelere ayirir: virgul, noktali virgul ya da satir sonu ile.
  /// Kucuk harfe cevrilir, tekrarlar atilir. '/' iceren kelime alinmaz: kelime belge kimligine girer
  /// (episode_words/{episodeId}_{lemma}) ve '/' kimlikte yol ayiricisidir.
  static List<String> parseLemmas(String text) {
    final seen = <String>{};
    final out = <String>[];
    for (final raw in text.split(RegExp(r'[,;\n\r]+'))) {
      final w = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
      if (w.isEmpty || w.contains('/') || w.length > 60) continue;
      if (seen.add(w)) out.add(w);
    }
    return out;
  }

  /// createdAt repository'de eklenir.
  static Map<String, dynamic> createMap({
    required String title,
    required String level,
    required String ownerId,
    required List<String> lemmas,
  }) => {
    fTitle: title.trim(),
    fLevel: levels.contains(level) ? level : 'UNKNOWN',
    fOwnerId: ownerId,
    fLemmas: lemmas.take(maxLemmas).toList(),
  };
}
