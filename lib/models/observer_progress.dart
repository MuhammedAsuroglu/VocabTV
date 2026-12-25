/// Velinin gordugu ozet: `daily_stats` (docs/04 #20) son gunler + kelime sayilari. Yalniz okunur.
class ObserverDay {
  const ObserverDay({required this.date, this.reviews = 0, this.correct = 0, this.newWords = 0});

  /// yyyy-MM-dd (belge kimligindeki bicim).
  final String date;
  final int reviews;
  final int correct;
  final int newWords;

  static const fUserId = 'userId';
  static const fDate = 'date';
  static const fReviews = 'reviews';
  static const fCorrect = 'correct';
  static const fNewWords = 'newWords';

  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  factory ObserverDay.fromMap(Map<String, dynamic> map) => ObserverDay(
        date: map[fDate] as String? ?? '',
        reviews: map[fReviews] as int? ?? 0,
        correct: map[fCorrect] as int? ?? 0,
        newWords: map[fNewWords] as int? ?? 0,
      );
}

class ObserverProgress {
  const ObserverProgress({required this.days, required this.knownCount, required this.savedCount});

  /// Eskiden yeniye; calisilmayan gunler sifirla doldurulmus.
  final List<ObserverDay> days;
  final int knownCount;
  final int savedCount;

  bool get isEmpty => knownCount == 0 && savedCount == 0 && days.every((d) => d.reviews == 0 && d.newWords == 0);
}
