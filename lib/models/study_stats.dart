import 'package:cloud_firestore/cloud_firestore.dart' show FieldValue, Timestamp;

/// `review_logs` (docs/04 #14): her tekrar cevabi, yalnizca eklenir.
class ReviewLog {
  const ReviewLog({
    required this.userId,
    required this.lemma,
    required this.rating,
    required this.intervalDays,
    this.reviewedAt,
  });

  final String userId;
  final String lemma;

  /// 1 Tekrar, 2 Zor, 3 Iyi, 4 Kolay (kural 1-4 disini reddeder).
  final int rating;
  final num intervalDays;
  final DateTime? reviewedAt;

  static const fUserId = 'userId';
  static const fLemma = 'lemma';
  static const fRating = 'rating';
  static const fIntervalDays = 'intervalDays';
  static const fReviewedAt = 'reviewedAt';

  factory ReviewLog.fromMap(Map<String, dynamic> map) => ReviewLog(
    userId: (map[fUserId] as String?) ?? '',
    lemma: (map[fLemma] as String?) ?? '',
    rating: (map[fRating] as num?)?.toInt() ?? 0,
    intervalDays: (map[fIntervalDays] as num?) ?? 0,
    reviewedAt: (map[fReviewedAt] as Timestamp?)?.toDate(),
  );

  /// reviewedAt'i repository ekler (serverTimestamp).
  Map<String, dynamic> toCreateMap() => {fUserId: userId, fLemma: lemma, fRating: rating, fIntervalDays: intervalDays};
}

/// `daily_stats/{uid}_{yyyy-mm-dd}` (docs/04 #20): gunluk calisma ozeti. Tarih scheduler'in calisma gunu (04:00 donumu):
/// gece yarisi tekrar yapan icin gun bolunmesin, Tekrar kuyrugu ile ayni gun.
class DailyStat {
  const DailyStat({required this.userId, required this.date, this.reviews = 0, this.correct = 0, this.newWords = 0});

  final String userId;

  /// 'YYYY-MM-DD'
  final String date;

  /// Verilen tekrar cevabi.
  final int reviews;

  /// 'Tekrar' (1) disindaki cevaplar: kelime hatirlandi.
  final int correct;

  /// O gun kaydedilen yeni kelime (yeni kart).
  final int newWords;

  static const fUserId = 'userId';
  static const fDate = 'date';
  static const fReviews = 'reviews';
  static const fCorrect = 'correct';
  static const fNewWords = 'newWords';

  static String docId(String uid, String date) => '${uid}_$date';

  factory DailyStat.fromMap(Map<String, dynamic> map) => DailyStat(
    userId: (map[fUserId] as String?) ?? '',
    date: (map[fDate] as String?) ?? '',
    reviews: (map[fReviews] as num?)?.toInt() ?? 0,
    correct: (map[fCorrect] as num?)?.toInt() ?? 0,
    newWords: (map[fNewWords] as num?)?.toInt() ?? 0,
  );

  /// set(merge: true) ile yazilan artis. Uc sayac da HER ZAMAN yazilir: dokuman ilk kez olusurken kural uc alani da
  /// nonNegInt diye denetler, eksik alan butun toplu yazmayi reddederdi.
  static Map<String, dynamic> incrementMap(
    String uid,
    String date, {
    int reviews = 0,
    int correct = 0,
    int newWords = 0,
  }) => {
    fUserId: uid,
    fDate: date,
    fReviews: FieldValue.increment(reviews),
    fCorrect: FieldValue.increment(correct),
    fNewWords: FieldValue.increment(newWords),
  };

  /// Dogru orani (0-100), ASAGI yuvarlanir (VocabTV kurali). Tekrar yoksa null.
  int? get accuracy => reviews == 0 ? null : (correct * 100) ~/ reviews;
}
