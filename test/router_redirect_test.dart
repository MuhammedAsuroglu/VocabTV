import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/providers/auth_provider.dart';
import 'package:vocabtv_flutter/router/app_router.dart';

void main() {
  String? go(AuthStatus s, AppRole? r, String p) => authRedirect(status: s, role: r, path: p);

  test('oturum durumu bilinmiyorken her adres acilis ekranina gider', () {
    expect(go(AuthStatus.unknown, null, '/student'), Routes.splash);
    expect(go(AuthStatus.loadingProfile, null, '/login'), Routes.splash);
    expect(go(AuthStatus.unknown, null, Routes.splash), isNull);
  });

  test('T-AUTH-6: oturum yokken korumali adres girise doner, acik adresler kalir', () {
    expect(go(AuthStatus.signedOut, null, '/admin/users'), Routes.login);
    expect(go(AuthStatus.signedOut, null, '/student'), Routes.login);
    expect(go(AuthStatus.signedOut, null, Routes.register), isNull);
    expect(go(AuthStatus.signedOut, null, Routes.forgotPassword), isNull);
  });

  test('T-AUTH-5: rol oneki uymayan adres kendi ana sayfasina doner', () {
    expect(go(AuthStatus.signedIn, AppRole.student, '/admin'), '/student');
    expect(go(AuthStatus.signedIn, AppRole.student, '/admin/users'), '/student');
    expect(go(AuthStatus.signedIn, AppRole.observer, '/teacher/classes/1'), '/observer');
    expect(go(AuthStatus.signedIn, AppRole.teacher, '/teacher'), isNull);
    expect(go(AuthStatus.signedIn, AppRole.admin, '/admin/users'), isNull);
  });

  test('giris sonrasi giris/kayit/acilis ekranlari rol ana sayfasina doner', () {
    for (final r in AppRole.values) {
      expect(go(AuthStatus.signedIn, r, Routes.login), r.homePath);
      expect(go(AuthStatus.signedIn, r, Routes.splash), r.homePath);
      expect(go(AuthStatus.signedIn, r, Routes.register), r.homePath);
    }
  });

  test('/adminx gibi benzer onekler admin alani sayilmaz', () {
    expect(AppRole.ownerOfPath('/adminx'), isNull);
    expect(AppRole.ownerOfPath('/admin/x'), AppRole.admin);
  });

  test('ortak adresler rol listesine gore acilir', () {
    // Bolum sayfalari: ogrenci + ogretmen.
    expect(go(AuthStatus.signedIn, AppRole.student, '/episodes/new'), isNull);
    expect(go(AuthStatus.signedIn, AppRole.teacher, '/episodes/abc'), isNull);
    expect(go(AuthStatus.signedIn, AppRole.observer, '/episodes/abc'), '/observer');
    expect(go(AuthStatus.signedIn, AppRole.admin, '/episodes/new'), '/admin');
    // Kelime detayi: yalnizca ogrenci.
    expect(go(AuthStatus.signedIn, AppRole.student, '/words/run'), isNull);
    expect(go(AuthStatus.signedIn, AppRole.teacher, '/words/run'), isNull);
    expect(go(AuthStatus.signedIn, AppRole.observer, '/words/run'), '/observer');
    // Hesap sayfalari: herkes.
    for (final r in AppRole.values) {
      for (final p in [Routes.notifications, Routes.profile, Routes.settings]) {
        expect(go(AuthStatus.signedIn, r, p), isNull, reason: '${r.id} $p');
      }
    }
  });

  test('ortak adresler oturum yokken girise doner', () {
    expect(go(AuthStatus.signedOut, null, Routes.notifications), Routes.login);
    expect(go(AuthStatus.signedOut, null, '/episodes/abc'), Routes.login);
  });

  test('listede olmayan adres ana sayfaya doner (varsayilan ret); benzer onek ortak sayilmaz', () {
    expect(go(AuthStatus.signedIn, AppRole.student, '/bilinmeyen'), '/student');
    expect(go(AuthStatus.signedIn, AppRole.student, '/wordsx'), '/student');
    expect(go(AuthStatus.signedIn, AppRole.teacher, '/profilex'), '/teacher');
  });

  test('bilinmeyen rol metni null doner (varsayilan rol verilmez)', () {
    expect(AppRole.fromId('superuser'), isNull);
    expect(AppRole.fromId(null), isNull);
    expect(AppRole.fromId('teacher'), AppRole.teacher);
  });
}
