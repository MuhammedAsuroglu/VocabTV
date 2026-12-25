import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/permission_provider.dart';
import 'providers/theme_provider.dart';
import 'repositories/role_repository.dart';
import 'repositories/user_settings_repository.dart';
import 'router/app_router.dart';
import 'services/app_services.dart';

/// Uygulama koku. Baglantilar (AppServices) disaridan verilir: main.dart Firebase'li olani,
/// testler sahte Auth + FakeFirebaseFirestore'u verir (test/helpers/pump_app.dart).
class VocabTvApp extends StatefulWidget {
  const VocabTvApp({super.key, required this.services});
  final AppServices services;

  @override
  State<VocabTvApp> createState() => _VocabTvAppState();
}

class _VocabTvAppState extends State<VocabTvApp> {
  late final AuthProvider _auth = AuthProvider(widget.services.auth);
  late final PermissionProvider _perms = PermissionProvider(RoleRepository(widget.services.db), _auth);
  late final ThemeProvider _theme = ThemeProvider(UserSettingsRepository(widget.services.db), _auth);
  late final GoRouter _router = buildRouter(_auth);

  @override
  void dispose() {
    _router.dispose();
    _theme.dispose();
    _perms.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppServices>.value(value: widget.services),
        ChangeNotifierProvider<AuthProvider>.value(value: _auth),
        ChangeNotifierProvider<PermissionProvider>.value(value: _perms),
        ChangeNotifierProvider<ThemeProvider>.value(value: _theme),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) => MaterialApp.router(
          title: 'VocabTV',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: theme.mode,
          // Tarih secici ve sistem metinleri (Geri, Tamam) de Turkce olsun; arayuz tek dilli.
          locale: const Locale('tr'),
          supportedLocales: const [Locale('tr')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routerConfig: _router,
        ),
      ),
    );
  }
}
