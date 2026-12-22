import 'package:flutter/material.dart';

import '../../widgets/form_shell.dart';

/// Oturum ve profil cozulene kadar gorunur; gecisi yonlendirici kendisi yapar (app_router redirect).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(),
            SizedBox(height: 24),
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Oturum kontrol ediliyor…'),
          ],
        ),
      ),
    );
  }
}
