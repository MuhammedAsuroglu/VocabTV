import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'class_and_study.dart';
import 'helpers.dart';
import 'roles_and_observer.dart';
import 'screens_smoke.dart';

/// Tek giris: her *_test.dart dosyasi icin APK yeniden derlenir (~3 dk), bu yuzden gruplar buradan cagrilir.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(connect);
  // Ekranlar ONCE: tohumdan yeni cikmis, hic verisi olmayan hesapla acilsin.
  group('ekranlar', screenSmokeTests);
  group('rol, veli, admin', rolesAndObserverTests);
  group('icerik, tekrar, sinif, odev', classAndStudyTests);
}
