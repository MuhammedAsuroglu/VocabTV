import 'dart:async';

import 'package:vocabtv_flutter/core/auth_errors.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/models/app_user.dart';
import 'package:vocabtv_flutter/repositories/auth_repository.dart';

/// Bellekte calisan sahte repository: testler gercek Firebase'e ve aga gitmez.
class FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<String?>.broadcast();
  final Map<String, ({String password, AppUser user})> accounts = {};
  int signInCalls = 0;
  int registerCalls = 0;
  String? _current;

  void addAccount(AppUser user, String password) => accounts[user.email] = (password: password, user: user);

  /// Uygulama acilisinda Firebase'in ilk olayi: oturum yok.
  void emitSignedOut() => _controller.add(null);

  @override
  Stream<String?> authStateChanges() => _controller.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    final acc = accounts[email.trim()];
    if (acc == null || acc.password != password) {
      throw AuthFailure('invalid-credential', authErrorMessage('invalid-credential'));
    }
    _current = acc.user.uid;
    _controller.add(_current);
  }

  @override
  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required AppRole role,
  }) async {
    registerCalls++;
    if (accounts.containsKey(email)) {
      throw AuthFailure('email-already-in-use', authErrorMessage('email-already-in-use'));
    }
    final user = AppUser(uid: 'u${accounts.length + 1}', email: email, displayName: displayName, role: role, active: true);
    addAccount(user, password);
    _current = user.uid;
    _controller.add(_current);
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  final _profiles = StreamController<AppUser>.broadcast();

  /// Admin baskasinin profilini degistirdi: canli profil akisi yeni hali verir.
  void changeProfile(AppUser user) {
    final acc = accounts[user.email]!;
    accounts[user.email] = (password: acc.password, user: user);
    _profiles.add(user);
  }

  @override
  Stream<AppUser?> watchProfile(String uid) => _profiles.stream.where((u) => u.uid == uid);

  @override
  Future<AppUser?> loadProfile(String uid) async {
    for (final a in accounts.values) {
      if (a.user.uid == uid) return a.user;
    }
    return null;
  }
}
