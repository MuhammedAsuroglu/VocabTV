import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

import '../core/srs/scheduler.dart' show Card, defaultConfig;

/// `known_words/{uid}_{lemma}` (docs/04 #12): ogrencinin bildigi kelime.
class KnownWord {
  const KnownWord({required this.userId, required this.lemma, this.createdAt});

  final String userId;
  final String lemma;
  final DateTime? createdAt;

  static const fUserId = 'userId';
  static const fLemma = 'lemma';
  static const fCreatedAt = 'createdAt';

  static String docId(String uid, String lemma) => '${uid}_$lemma';

  factory KnownWord.fromMap(Map<String, dynamic> map) => KnownWord(
    userId: (map[fUserId] as String?) ?? '',
    lemma: (map[fLemma] as String?) ?? '',
    createdAt: (map[fCreatedAt] as Timestamp?)?.toDate(),
  );

  /// createdAt'i repository ekler (serverTimestamp).
  static Map<String, dynamic> createMap(String uid, String lemma) => {fUserId: uid, fLemma: lemma};
}

/// Kelimelerim suzgecindeki durum. Olgun = tekrar asamasinda ve araligi >= 21 gun (scheduler goodsToMature ile ayni esik).
enum CardStatus {
  fresh('Yeni'),
  learning('Öğreniliyor'),
  mature('Olgun'),
  known('Bilinen');

  const CardStatus(this.label);
  final String label;
}

const matureDays = 21;

/// `saved_words/{uid}_{lemma}` (docs/04 #13): kart + zamanlama alanlari.
/// Zamanlama scheduler.dart Card'iyla ayni anlamda: Firestore'da `intervalDays`, kartta `interval`; `due` scheduler'in
/// metni ('YYYY-MM-DD' tekrar, 'YYYY-MM-DDTHH:MM:SS' ogrenme, yeni kartta null). Metin olarak saklanir ki 04:00 gun donumu
/// ve yerel saat kurallari VocabTV ile ayni kalsin (Timestamp'e cevirmek ogrenme adimlarinda saat kaydiriyordu).
/// Kartin 'askida' (suspended_reason) alani kuralda yok: kelime known_words'te ise kart askida sayilir (wordstate kurali).
class SavedWord {
  const SavedWord({
    required this.userId,
    required this.lemma,
    this.episodeId,
    this.translation = '',
    this.state = 'new',
    this.due,
    this.intervalDays = 0,
    this.ease = 2.5,
    this.reps = 0,
    this.lapses = 0,
    this.step = 0,
    this.startedOn,
    this.createdAt,
    this.updatedAt,
  });

  final String userId;
  final String lemma;
  final String? episodeId;
  final String translation;
  final String state;
  final String? due;
  final num intervalDays;
  final num ease;
  final int reps;
  final int lapses;
  final int step;

  /// Yeni kartin ILK kez cevaplandigi calisma gunu ('YYYY-MM-DD'); hic cevaplanmadiysa null. Gunluk yeni kart siniri
  /// bununla sayilir (yoksa Tekrar her acilista yeniden 20 yeni kart verirdi).
  final String? startedOn;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static const fUserId = 'userId';
  static const fLemma = 'lemma';
  static const fEpisodeId = 'episodeId';
  static const fTranslation = 'translation';
  static const fState = 'state';
  static const fDue = 'due';
  static const fIntervalDays = 'intervalDays';
  static const fEase = 'ease';
  static const fReps = 'reps';
  static const fLapses = 'lapses';
  static const fStep = 'step';
  static const fStartedOn = 'startedOn';
  static const fCreatedAt = 'createdAt';
  static const fUpdatedAt = 'updatedAt';

  static const states = ['new', 'learning', 'review', 'relearning'];

  static String docId(String uid, String lemma) => '${uid}_$lemma';

  /// Yeni kart: scheduler'in yeni kart varsayilanlari (starting_ease).
  factory SavedWord.fresh({
    required String userId,
    required String lemma,
    String? episodeId,
    String translation = '',
  }) => SavedWord(
    userId: userId,
    lemma: lemma,
    episodeId: episodeId,
    translation: translation,
    ease: defaultConfig['starting_ease'] as num,
  );

  factory SavedWord.fromMap(Map<String, dynamic> map) => SavedWord(
    userId: (map[fUserId] as String?) ?? '',
    lemma: (map[fLemma] as String?) ?? '',
    episodeId: map[fEpisodeId] as String?,
    translation: (map[fTranslation] as String?) ?? '',
    state: states.contains(map[fState]) ? map[fState] as String : 'new',
    due: map[fDue] as String?,
    intervalDays: (map[fIntervalDays] as num?) ?? 0,
    ease: (map[fEase] as num?) ?? (defaultConfig['starting_ease'] as num),
    reps: (map[fReps] as num?)?.toInt() ?? 0,
    lapses: (map[fLapses] as num?)?.toInt() ?? 0,
    step: (map[fStep] as num?)?.toInt() ?? 0,
    startedOn: map[fStartedOn] as String?,
    createdAt: (map[fCreatedAt] as Timestamp?)?.toDate(),
    updatedAt: (map[fUpdatedAt] as Timestamp?)?.toDate(),
  );

  /// Olusturmada yazilan alanlar (createdAt / updatedAt'i repository ekler).
  Map<String, dynamic> toCreateMap() => {
    fUserId: userId,
    fLemma: lemma,
    fEpisodeId: ?episodeId,
    fTranslation: translation,
    ...scheduleMap(),
  };

  /// Tekrar cevabinda degisen alanlar.
  Map<String, dynamic> scheduleMap() => {
    fState: state,
    fDue: due,
    fIntervalDays: intervalDays,
    fEase: ease,
    fReps: reps,
    fLapses: lapses,
    fStep: step,
    fStartedOn: ?startedOn,
  };

  /// scheduler.dart karti (VocabTV alan adlari).
  Card toCard() => {
    'lemma': lemma,
    'state': state,
    'due': due,
    'interval': intervalDays,
    'ease': ease,
    'reps': reps,
    'lapses': lapses,
    'step': step,
  };

  /// Cevaptan sonraki kart -> model. scheduler'in ekledigi 'reviews' / 'last_reviewed' kuralda yok, yazilmaz
  /// (reps ayni bilgiyi tasir, cevap zamani review_logs'ta).
  /// [day]: cevabin verildigi calisma gunu; kart ilk kez cevaplaniyorsa startedOn olur.
  SavedWord withCard(Card card, {required String day}) => SavedWord(
    userId: userId,
    lemma: lemma,
    episodeId: episodeId,
    translation: translation,
    state: card['state'] as String,
    due: card['due'] as String?,
    intervalDays: (card['interval'] as num?) ?? 0,
    ease: card['ease'] as num,
    reps: (card['reps'] as num).toInt(),
    lapses: (card['lapses'] as num?)?.toInt() ?? 0,
    step: (card['step'] as num?)?.toInt() ?? 0,
    startedOn: startedOn ?? (state == 'new' ? day : null),
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  /// Kelimelerim suzgeci icin durum (bilinen durumu cagiran ekler).
  CardStatus get status {
    if (state == 'new') return CardStatus.fresh;
    if (state == 'review' && intervalDays >= matureDays) return CardStatus.mature;
    return CardStatus.learning;
  }
}
