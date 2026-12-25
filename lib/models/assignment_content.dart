// Odevin icerigi (bolum ve kelimeleri) ve ogrencinin bildigi kelimeler. Bu koleksiyonlarin (shows, episodes,
// episode_words, known_words) asil modelleri ogrenci icerik modulunde; sinif modulu ayni anda yazildigi icin
// yalnizca IHTIYAC DUYDUGU alanlari burada tutar. Alan adlari firestore.rules ve docs/04 ile birebir;
// birlestirmede ortak modele tasinabilir (rapor notu).

/// `episodes` belgesinin odev icin gereken kismi.
class ContentEpisode {
  const ContentEpisode({required this.id, required this.title, required this.ownerId, this.showId = ''});

  final String id;
  final String title;
  final String ownerId;
  final String showId;

  static const fShowId = 'showId';
  static const fOwnerId = 'ownerId';
  static const fTitle = 'title';
  static const fSeason = 'season';
  static const fNumber = 'number';
  static const fSentenceCount = 'sentenceCount';
  static const fTokenCount = 'tokenCount';
  static const fUniqueLemmas = 'uniqueLemmas';
  static const fLevelCounts = 'levelCounts';
  static const fCreatedAt = 'createdAt';

  /// Kelime paketinden uretilen bolumun kimligi: ayni ogretmen ayni paketi ikinci kez verdiginde ayni bolum
  /// yeniden kullanilir (kelimeler tekrar yazilmaz).
  static String packEpisodeId(String packId, String teacherId) => 'pack_${packId}_$teacherId';

  bool get isPackEpisode => id.startsWith('pack_');

  factory ContentEpisode.fromMap(String id, Map<String, dynamic> map) => ContentEpisode(
    id: id,
    title: (map[fTitle] as String?) ?? '',
    ownerId: (map[fOwnerId] as String?) ?? '',
    showId: (map[fShowId] as String?) ?? '',
  );

  /// Paketten uretilen bolum. METIN YOK (telif kurali): yalnizca sayilar. createdAt repository'de.
  static Map<String, dynamic> packEpisodeMap({
    required String showId,
    required String ownerId,
    required String title,
    required int wordCount,
    required String level,
  }) => {
    fShowId: showId,
    fOwnerId: ownerId,
    fTitle: title,
    fSeason: 0,
    fNumber: 0,
    fSentenceCount: 0,
    fTokenCount: wordCount,
    fUniqueLemmas: wordCount,
    fLevelCounts: {level: wordCount},
  };
}

/// `shows`: ogretmenin paket bolumlerini toplayan 'Kelime paketleri' kaydi.
class PackShow {
  PackShow._();

  static const fTitle = 'title';
  static const fKind = 'kind';
  static const fOwnerId = 'ownerId';
  static const fCreatedAt = 'createdAt';

  static String docId(String teacherId) => 'packs_$teacherId';

  static Map<String, dynamic> createMap(String ownerId) => {
    fTitle: 'Kelime paketleri',
    fKind: 'text',
    fOwnerId: ownerId,
  };
}

/// `episode_words/{episodeId}_{lemma}`.
class EpisodeWordRef {
  EpisodeWordRef._();

  static const fEpisodeId = 'episodeId';
  static const fLemma = 'lemma';
  static const fCount = 'count';
  static const fLevel = 'level';

  static String docId(String episodeId, String lemma) => '${episodeId}_$lemma';

  static Map<String, dynamic> createMap({required String episodeId, required String lemma, required String level}) => {
    fEpisodeId: episodeId,
    fLemma: lemma,
    fCount: 1,
    fLevel: level,
  };
}

/// `known_words/{uid}_{lemma}`: yalnizca okunur (yazma ogrenci icerik modulunde).
class KnownWordRef {
  KnownWordRef._();

  static const fUserId = 'userId';
  static const fLemma = 'lemma';
}

/// Ogrencinin odev detayinda gordugu: odevin kelimeleri ve hangilerini bildigi.
class AssignmentWords {
  const AssignmentWords({required this.episodeTitle, required this.lemmas, required this.known});

  final String episodeTitle;

  /// Alfabetik.
  final List<String> lemmas;
  final Set<String> known;

  int get knownCount => lemmas.where(known.contains).length;
  int get total => lemmas.length;
}
