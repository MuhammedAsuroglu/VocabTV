import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/roles.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../widgets/role_shell.dart';
import '../widgets/state_views.dart';
import 'paths.dart';
import 'routes_admin.dart';
import 'routes_common.dart';
import 'routes_observer.dart';
import 'routes_student.dart';
import 'routes_teacher.dart';

export 'paths.dart';

/// Rol korumasinin istemcideki TEK kapisi (docs/06). Saf fonksiyon: test/router_redirect_test.dart.
/// Not: bu yalnizca gezinmeyi korur; veri yetkisi firestore.rules'tadir.
String? authRedirect({required AuthStatus status, required AppRole? role, required String path}) {
  if (status == AuthStatus.unknown || status == AuthStatus.loadingProfile) {
    return path == Routes.splash ? null : Routes.splash;
  }
  if (status == AuthStatus.signedOut || role == null) {
    return publicPaths.contains(path) ? null : Routes.login;
  }
  // Oturum acik: giris/kayit/acilis ekranlari yerine rol ana sayfasi.
  if (path == Routes.splash || publicPaths.contains(path) || path == '/') return role.homePath;
  final owner = AppRole.ownerOfPath(path);
  if (owner != null) return owner == role ? null : role.homePath;
  final allowed = commonRolesFor(path);
  if (allowed != null) return allowed.contains(role) ? null : role.homePath;
  // Ne rol alani ne ortak adres: varsayilan ret. Yeni ortak adres routes_common.dart tablosuna eklenmeli.
  return role.homePath;
}

/// Rol kabuklari: her rol icin ayri StatefulShellRoute (sekme gecmisleri birbirine karismaz).
StatefulShellRoute _shell(AppRole role, List<StatefulShellBranch> branches) => StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => RoleShell(role: role, navigationShell: shell),
      branches: branches,
    );

GoRouter buildRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: auth,
    redirect: (context, state) => authRedirect(
      status: auth.status,
      role: auth.user?.role,
      // uri.path: eslesmeyen adreste de dolu (matchedLocation bos kalabiliyor), sorgu parametresi haric.
      path: state.uri.path,
    ),
    errorBuilder: (context, state) => const _NotFoundScreen(),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: Routes.register, builder: (_, _) => const RegisterScreen()),
      GoRoute(path: Routes.forgotPassword, builder: (_, _) => const ForgotPasswordScreen()),
      _shell(AppRole.student, studentBranches()),
      _shell(AppRole.teacher, teacherBranches()),
      _shell(AppRole.observer, observerBranches()),
      _shell(AppRole.admin, adminBranches()),
      ...studentPages(),
      ...teacherPages(),
      ...observerPages(),
      ...adminPages(),
      ...commonPages(),
    ],
  );
}

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('VocabTV')),
      body: EmptyView(
        message: 'Aradığın sayfa bulunamadı.',
        icon: Icons.explore_off_outlined,
        actionLabel: 'Ana sayfaya dön',
        onAction: () => context.go('/'),
      ),
    );
  }
}
