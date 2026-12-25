import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/auth_errors.dart';
import '../core/roles.dart';
import '../models/app_user.dart';
import '../repositories/auth_repository.dart';

enum AuthStatus { unknown, signedOut, loadingProfile, signedIn }

/// Oturum durumu. Yonlendirici (router/app_router.dart) bunu dinler; ekranlar yalnizca yontemlerini cagirir.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repo) {
    _sub = _repo.authStateChanges().listen(_onAuthChanged);
  }

  final AuthRepository _repo;
  late final StreamSubscription<String?> _sub;
  StreamSubscription<AppUser?>? _profileSub;

  AuthStatus _status = AuthStatus.unknown;
  AppUser? _user;
  bool _busy = false;
  String? _error;

  // Kayit sirasinda Auth hesabi profil yazilmadan ONCE olusur ve authStateChanges tetiklenir. O anda profil
  // okunursa 'profil yok' sanilip oturum kapatiliyordu; kayit bitene kadar bu olay yok sayilir.
  bool _registering = false;

  AuthStatus get status => _status;
  AppUser? get user => _user;
  bool get busy => _busy;
  String? get errorMessage => _error;

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) => _run(() => _repo.signIn(email: email, password: password));

  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required AppRole role,
  }) async {
    _registering = true;
    try {
      await _run(() async {
        await _repo.register(email: email, password: password, displayName: displayName, role: role);
      });
    } finally {
      _registering = false;
    }
    if (_error == null) await _refreshCurrent();
  }

  Future<void> signOut() async {
    await _repo.signOut();
  }

  /// Basariliysa true. Kayitli olmayan e-posta icin de true (hesap varligi sizdirilmaz).
  Future<bool> sendPasswordReset(String email) async {
    await _run(() => _repo.sendPasswordReset(email));
    return _error == null;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return; // cift dokunma ikinci istegi baslatmasin
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } on AuthFailure catch (e) {
      _error = e.message;
    } catch (_) {
      _error = authErrorMessage('unknown');
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  String? _currentUid;

  Future<void> _onAuthChanged(String? uid) async {
    _currentUid = uid;
    unawaited(_profileSub?.cancel());
    _profileSub = null;
    if (_registering) return;
    if (uid == null) {
      _user = null;
      _status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }
    await _loadProfile(uid);
  }

  Future<void> _refreshCurrent() async {
    final uid = _currentUid;
    if (uid != null) await _loadProfile(uid);
  }

  /// Profil ekrani adi/seviyeyi kaydedince cagirir: karsilama metni eski adla kalmasin. Durum 'loadingProfile'a
  /// cekilmez (yonlendirici ekrani kapatirdi); okunamazsa eldeki profil kalir, kayit zaten basarili.
  Future<void> refreshProfile() async {
    final uid = _currentUid;
    if (uid == null || _status != AuthStatus.signedIn) return;
    try {
      final profile = await _repo.loadProfile(uid);
      if (profile == null || uid != _currentUid) return;
      _user = profile;
      notifyListeners();
    } on AuthFailure catch (_) {}
  }

  Future<void> _loadProfile(String uid) async {
    _status = AuthStatus.loadingProfile;
    notifyListeners();
    AppUser? profile;
    String? problem;
    try {
      profile = await _repo.loadProfile(uid);
      if (profile == null) {
        problem = 'profile-missing';
      } else if (!profile.active) {
        problem = 'inactive';
      }
    } on AuthFailure catch (e) {
      problem = e.code;
    }
    if (uid != _currentUid) return; // bu sirada baska hesaba gecildi ya da cikildi
    if (problem != null) return _reject(problem);
    _user = profile;
    _status = AuthStatus.signedIn;
    notifyListeners();
    unawaited(_profileSub?.cancel());
    _profileSub = _repo.watchProfile(uid).listen((p) => _onProfile(uid, p));
  }

  /// Oturum acikken admin rolu degistirir ya da hesabi pasif yaparsa beklemeden uygulanir; eskiden kullanici uygulamayi
  /// yeniden baslatana kadar eski menuyu ve anlamsiz 'yuklenemedi' hatalarini goruyordu.
  Future<void> _onProfile(String uid, AppUser? p) async {
    if (uid != _currentUid || _status != AuthStatus.signedIn) return;
    if (p == null) return _reject('profile-missing');
    if (!p.active) return _reject('inactive');
    _user = p;
    notifyListeners();
  }

  Future<void> _reject(String problem) async {
    _user = null;
    _error = authErrorMessage(problem);
    _status = AuthStatus.signedOut;
    notifyListeners();
    await _repo.signOut();
  }

  @override
  void dispose() {
    _sub.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
