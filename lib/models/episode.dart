import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

import '../core/text/lexicon.dart' show cefrLevels;
import 'show.dart';

/// Bolumde saklanan seviyeler (kural validLevel): A1-C2 + UNKNOWN. A0 (islevsel kelime) bolume yazilmaz.
const storedLevels = [...cefrLevels, 'UNKNOWN'];

/// `episodes` dokumani (docs/04 #8). TELIF: metin / cumle alani YOK; kural onlyKeys listesi disindaki alani reddeder.
class Episode {
  const Episode({
    required this.id,
    required this.showId,
    required this.ownerId,
    required this.title,
    this.season,
    this.number,
    required this.sentenceCount,
    required this.tokenCount,
    required this.uniqueLemmas,
    required this.levelCounts,
    this.createdAt,
  });

  final String id;
  final String showId;
  final String ownerId;
  final String title;
  final int? season;
  final int? number;
  final int sentenceCount;
  final int tokenCount;

  /// Bolume yazilan (A0 ve isim disi) farkli kelime sayisi.
  final int uniqueLemmas;

  /// Seviye -> o seviyedeki farkli kelime sayisi.
  final Map<String, int> levelCounts;
  final DateTime? createdAt;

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

  /// Zorluk: seviyeli kelimelerin en az %90'ini kapsayan en dusuk seviye ('B1' -> bu bolumun cogu B1'e kadar).
  /// Seviyeli kelime yoksa null. Kutuphane suzgeci ve satirdaki zorluk etiketi bunu kullanir.
  String? get difficulty {
    final total = cefrLevels.fold<int>(0, (s, l) => s + (levelCounts[l] ?? 0));
    if (total == 0) return null;
    var running = 0;
    for (final l in cefrLevels) {
      running += levelCounts[l] ?? 0;
      if (running * 10 >= total * 9) return l;
    }
    return cefrLevels.last;
  }

  /// Kelime paketinden uretilen bolumun kimligi: ayni ogretmen ayni paketi ikinci kez verdiginde ayni bolum yeniden
  /// kullanilir (kelimeler tekrar yazilmaz).
  static String packId(String wordPackId, String teacherId) => 'pack_${wordPackId}_$teacherId';

  /// Odev icin kelime paketinden uretilmis bolum: kutuphanede gosterilmez, odevde 'paket' olarak secilir.
  bool get isPack => id.startsWith('pack_');

  /// 'S1 B3' gibi kisa etiket; ikisi de yoksa bos.
  String get code {
    final parts = [if (season != null) 'S$season', if (number != null) 'B$number'];
    return parts.join(' ');
  }

  static int _int(Object? v) => v is num ? v.toInt() : 0;

  factory Episode.fromMap(String id, Map<String, dynamic> map) {
    final raw = map[fLevelCounts];
    return Episode(
      id: id,
      showId: (map[fShowId] as String?) ?? '',
      ownerId: (map[fOwnerId] as String?) ?? '',
      title: (map[fTitle] as String?) ?? '',
      season: (map[fSeason] as num?)?.toInt(),
      number: (map[fNumber] as num?)?.toInt(),
      sentenceCount: _int(map[fSentenceCount]),
      tokenCount: _int(map[fTokenCount]),
      uniqueLemmas: _int(map[fUniqueLemmas]),
      levelCounts: raw is Map ? {for (final e in raw.entries) '${e.key}': _int(e.value)} : const {},
      createdAt: (map[fCreatedAt] as Timestamp?)?.toDate(),
    );
  }

  /// Olusturma alanlari; createdAt'i repository ekler. Bos sezon / bolum no yazilmaz.
  Map<String, dynamic> toCreateMap() => {
    fShowId: showId,
    fOwnerId: ownerId,
    fTitle: title,
    fSeason: ?season,
    fNumber: ?number,
    fSentenceCount: sentenceCount,
    fTokenCount: tokenCount,
    fUniqueLemmas: uniqueLemmas,
    fLevelCounts: levelCounts,
  };
}

/// `episode_words/{episodeId}_{lemma}` (docs/04 #9): bolumdeki kelime, gecis sayisi, seviye.
class EpisodeWord {
  const EpisodeWord({required this.episodeId, required this.lemma, required this.count, required this.level});

  final String episodeId;
  final String lemma;
  final int count;
  final String level;

  static const fEpisodeId = 'episodeId';
  static const fLemma = 'lemma';
  static const fCount = 'count';
  static const fLevel = 'level';

  /// Bilesik kimlik: ayni bolumde ayni kelime iki kez yazilamaz; kural da bu bicimi ister.
  static String docId(String episodeId, String lemma) => '${episodeId}_$lemma';

  factory EpisodeWord.fromMap(Map<String, dynamic> map) => EpisodeWord(
    episodeId: (map[fEpisodeId] as String?) ?? '',
    lemma: (map[fLemma] as String?) ?? '',
    count: (map[fCount] as num?)?.toInt() ?? 0,
    level: storedLevels.contains(map[fLevel]) ? map[fLevel] as String : 'UNKNOWN',
  );

  Map<String, dynamic> toMap() => {fEpisodeId: episodeId, fLemma: lemma, fCount: count, fLevel: level};
}

/// `episode_progress/{uid}_{episodeId}` (docs/04 #15): ogrencinin bolumde kac kelimeyi bildigi.
class EpisodeProgress {
  const EpisodeProgress({
    required this.userId,
    required this.episodeId,
    required this.knownCount,
    required this.totalCount,
    required this.done,
    this.lastOpenedAt,
  });

  final String userId;
  final String episodeId;
  final int knownCount;
  final int totalCount;
  final bool done;
  final DateTime? lastOpenedAt;

  static const fUserId = 'userId';
  static const fEpisodeId = 'episodeId';
  static const fKnownCount = 'knownCount';
  static const fTotalCount = 'totalCount';
  static const fDone = 'done';
  static const fLastOpenedAt = 'lastOpenedAt';

  static String docId(String uid, String episodeId) => '${uid}_$episodeId';

  /// Bilinmeyen kelime sayisi (eksiye dusmez).
  int get unknownCount => totalCount > knownCount ? totalCount - knownCount : 0;

  factory EpisodeProgress.fromMap(Map<String, dynamic> map) => EpisodeProgress(
    userId: (map[fUserId] as String?) ?? '',
    episodeId: (map[fEpisodeId] as String?) ?? '',
    knownCount: (map[fKnownCount] as num?)?.toInt() ?? 0,
    totalCount: (map[fTotalCount] as num?)?.toInt() ?? 0,
    done: map[fDone] == true,
    lastOpenedAt: (map[fLastOpenedAt] as Timestamp?)?.toDate(),
  );

  /// lastOpenedAt'i repository ekler (serverTimestamp).
  Map<String, dynamic> toMap() => {
    fUserId: userId,
    fEpisodeId: episodeId,
    fKnownCount: knownCount,
    fTotalCount: totalCount,
    fDone: done,
  };
}

/// Kutuphane satiri: bolum + dizisi + (ogrencide) ilerlemesi.
class LibraryEntry {
  const LibraryEntry({required this.episode, this.show, this.progress});
  final Episode episode;
  final Show? show;
  final EpisodeProgress? progress;

  /// 'bilinmeyen X kelime': ilerleme yoksa bolumun butun kelimeleri.
  int get unknownCount => progress?.unknownCount ?? episode.uniqueLemmas;
}
