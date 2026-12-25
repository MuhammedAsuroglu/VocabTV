import 'dart:async';

import 'package:flutter/material.dart';

import '../models/user_settings.dart';
import '../repositories/user_settings_repository.dart';
import 'auth_provider.dart';

/// Ayarlar'da secilen temayi uygulamaya uygular. `user_settings/{uid}` canli dinlenir: baska cihazda
/// degistirilen tema da gelir. Oturum yokken (giris ekranlari) cihazin temasi kullanilir.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._repo, this._auth) {
    _auth.addListener(_onAuth);
    _onAuth();
  }

  final UserSettingsRepository _repo;
  final AuthProvider _auth;
  StreamSubscription<UserSettings>? _sub;
  String? _uid;
  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  void _onAuth() {
    final uid = _auth.user?.uid;
    if (uid == _uid) return; // AuthProvider busy/hata icin de haber verir; ayni kullanicida yeniden abone olma
    _uid = uid;
    _sub?.cancel();
    _sub = null;
    if (uid == null) {
      _set(ThemeMode.system);
      return;
    }
    // Ayar okunamazsa (ag, yetki) tema oldugu gibi kalir; bunun icin ekranda hata gostermeye degmez.
    _sub = _repo.watch(uid).listen((s) => _set(_modeOf(s.theme)), onError: (_) {});
  }

  static ThemeMode _modeOf(String theme) => switch (theme) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  void _set(ThemeMode mode) {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuth);
    _sub?.cancel();
    super.dispose();
  }
}
