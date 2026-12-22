import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'repositories/auth_repository.dart';
import 'router/app_router.dart';

/// Uygulama koku. Repository disaridan verilir: main.dart Firebase'li olani, testler sahtesini verir.
class VocabTvApp extends StatefulWidget {
  const VocabTvApp({super.key, required this.authRepository});
  final AuthRepository authRepository;

  @override
  State<VocabTvApp> createState() => _VocabTvAppState();
}

class _VocabTvAppState extends State<VocabTvApp> {
  late final AuthProvider _auth = AuthProvider(widget.authRepository);
  late final GoRouter _router = buildRouter(_auth);

  @override
  void dispose() {
    _router.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthProvider>.value(
      value: _auth,
      child: MaterialApp.router(
        title: 'VocabTV',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        routerConfig: _router,
      ),
    );
  }
}
