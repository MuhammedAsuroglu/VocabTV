import 'package:flutter/foundation.dart';

// Gelistirme Firebase Emulator Suite ile 'demo-' projesinde yapilir (docs/03): gercek proje/anahtar gerekmez,
// yayindaki 'vocabtv' projesine ASLA dokunulmaz. 'demo-' onekli projeler emulator disinda hicbir yere baglanmaz.
//
// Gercek ders projesine gecis (docs/07 Adim 1): `flutterfire configure --project=vocabtv-ders` ile
// lib/firebase_options.dart uretilir; asagidaki [firebaseOptions] yerine DefaultFirebaseOptions.currentPlatform
// kullanilir ve uygulama --dart-define=USE_EMULATOR=false ile calistirilir.

const String kProjectId = 'demo-vocabtv-ders';

const bool kUseEmulator = bool.fromEnvironment('USE_EMULATOR', defaultValue: true);

// Emulatorde anahtar dogrulanmaz; degerler yalnizca bicim olarak gecerli olmali.
const Map<String, String> demoOptions = {
  'apiKey': 'demo-api-key',
  'appId': '1:000000000000:android:0000000000000000',
  'messagingSenderId': '000000000000',
  'projectId': kProjectId,
};

const int kAuthEmulatorPort = 9099;
const int kFirestoreEmulatorPort = 8080;

/// Android emulatoru bilgisayarin localhost'una 10.0.2.2 ile ulasir. Gercek telefonda bilgisayarin
/// yerel ag adresi gerekir: --dart-define=EMULATOR_HOST=192.168.x.x
String emulatorHost() {
  const override = String.fromEnvironment('EMULATOR_HOST');
  if (override.isNotEmpty) return override;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return '10.0.2.2';
  return 'localhost';
}
