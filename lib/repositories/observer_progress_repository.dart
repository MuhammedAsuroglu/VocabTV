import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/observer_progress.dart';

/// Bagli ogrencinin verisi. Bu sinifta YAZMA yontemi bilerek yok (veli salt okur, FR-51).
class ObserverProgressRepository {
  ObserverProgressRepository(this._db);

  final FirebaseFirestore _db;

  Future<ObserverProgress> load(String studentId, {DateTime? today, int dayCount = 7}) async {
    final now = today ?? DateTime.now();
    // Gun cikarma DateTime(y, m, d - i) ile: yaz saati gecisinde Duration bir gunu atlatabiliyor.
    final keys = [
      for (var i = dayCount - 1; i >= 0; i--) ObserverDay.dateKey(DateTime(now.year, now.month, now.day - i)),
    ];
    // Bilesik indeks: daily_stats userId + date.
    final stats = await _db
        .collection(Collections.dailyStats)
        .where(ObserverDay.fUserId, isEqualTo: studentId)
        .where(ObserverDay.fDate, isGreaterThanOrEqualTo: keys.first)
        .get();
    final byDate = {for (final d in stats.docs) d.data()[ObserverDay.fDate]: ObserverDay.fromMap(d.data())};
    return ObserverProgress(
      days: [for (final k in keys) byDate[k] ?? ObserverDay(date: k)],
      knownCount: await _count(Collections.knownWords, studentId),
      savedCount: await _count(Collections.savedWords, studentId),
    );
  }

  /// Toplama sorgusu: binlerce kelimeyi indirmeden sayar.
  Future<int> _count(String collection, String uid) async =>
      (await _db.collection(collection).where(ObserverDay.fUserId, isEqualTo: uid).count().get()).count ?? 0;
}
