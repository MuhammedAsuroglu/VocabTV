import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/collections.dart';
import '../models/user_settings.dart';

/// `user_settings/{uid}`: yalnizca sahibi okur/yazar (kural isSelf). Desen icin UserRepository'ye bak.
class UserSettingsRepository {
  UserSettingsRepository(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection(Collections.userSettings).doc(uid);

  /// Dokuman yoksa varsayilan ayarlar (eski hesaplarda kayit sirasinda yazilmamis olabilir).
  Future<UserSettings> get(String uid) async => UserSettings.fromMap((await _doc(uid).get()).data());

  Stream<UserSettings> watch(String uid) => _doc(uid).snapshots().map((s) => UserSettings.fromMap(s.data()));

  /// Tam dokuman yazilir (merge degil): kural gelen dokumanin alanlarini tek tek denetler, eski fazla alan kalmaz.
  Future<void> save(String uid, UserSettings settings) {
    if (!settings.isValid) throw ArgumentError('Gecersiz ayar: $settings');
    return _doc(uid).set(settings.toMap());
  }
}
