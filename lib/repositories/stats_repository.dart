import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../core/srs/scheduler.dart' show studyDay, studyDayIso;
import '../models/study_stats.dart';

/// daily_stats okuma (yazma WordRepository'de, tekrar cevabiyla ayni toplu yazmada).
class StatsRepository {
  StatsRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _stats => _db.collection(Collections.dailyStats);

  /// Bugunun (04:00 donumlu calisma gunu) ozeti; dokuman yoksa sifirlar.
  Stream<DailyStat> watchToday(String uid, {DateTime? now}) {
    final date = studyDayIso(now ?? DateTime.now());
    return _stats
        .doc(DailyStat.docId(uid, date))
        .snapshots()
        .map((s) => s.data() == null ? DailyStat(userId: uid, date: date) : DailyStat.fromMap(s.data()!));
  }

  /// Son [days] gun, eskiden yeniye, calisilmayan gunler sifirla doldurulur (grafik bosluksuz).
  /// Sorgu: userId == uid ve date >= ilk gun -> bilesik indeks daily_stats(userId, date) (firestore.indexes.json'da var).
  Stream<List<DailyStat>> watchRange(String uid, int days, {DateTime? now}) {
    final today = studyDay(now ?? DateTime.now());
    final dates = [
      for (var i = days - 1; i >= 0; i--) studyDayIso(DateTime(today.year, today.month, today.day - i, 12)),
    ];
    return _stats
        .where(DailyStat.fUserId, isEqualTo: uid)
        .where(DailyStat.fDate, isGreaterThanOrEqualTo: dates.first)
        .orderBy(DailyStat.fDate)
        .snapshots()
        .map((q) {
          final byDate = {
            for (final d in q.docs) (d.data()[DailyStat.fDate] as String?) ?? '': DailyStat.fromMap(d.data()),
          };
          return [for (final d in dates) byDate[d] ?? DailyStat(userId: uid, date: d)];
        });
  }
}
