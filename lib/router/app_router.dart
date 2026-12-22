import 'package:go_router/go_router.dart';

import '../core/roles.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/home/role_home_screen.dart';

class Routes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
}

const _publicPaths = {Routes.login, Routes.register, Routes.forgotPassword};

/// Rol korumasinin istemcideki TEK kapisi (docs/06). Saf fonksiyon: test/router_redirect_test.dart.
/// Not: bu yalnizca gezinmeyi korur; veri yetkisi firestore.rules'tadir.
String? authRedirect({required AuthStatus status, required AppRole? role, required String path}) {
  if (status == AuthStatus.unknown || status == AuthStatus.loadingProfile) {
    return path == Routes.splash ? null : Routes.splash;
  }
  if (status == AuthStatus.signedOut || role == null) {
    return _publicPaths.contains(path) ? null : Routes.login;
  }
  // Oturum acik: giris/kayit/acilis ekranlari yerine rol ana sayfasi.
  if (path == Routes.splash || _publicPaths.contains(path) || path == '/') return role.homePath;
  final owner = AppRole.ownerOfPath(path);
  if (owner != null && owner != role) return role.homePath;
  return null;
}

GoRouter buildRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: auth,
    redirect: (context, state) => authRedirect(
      status: auth.status,
      role: auth.user?.role,
      path: state.matchedLocation,
    ),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: Routes.register, builder: (_, _) => const RegisterScreen()),
      GoRoute(path: Routes.forgotPassword, builder: (_, _) => const ForgotPasswordScreen()),
      for (final role in AppRole.values)
        GoRoute(path: role.homePath, builder: (_, _) => RoleHomeScreen(role: role)),
    ],
  );
}
