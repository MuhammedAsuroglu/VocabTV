import 'package:flutter/foundation.dart';

// Iki calisma bicimi var (docs/03, docs/07 Adim 1):
// 1) Varsayilan: Firebase Emulator Suite, 'demo-vocabtv-ders' projesi. Gercek proje/anahtar gerekmez;
//    'demo-' onekli projeler emulator disinda hicbir yere baglanmaz. Testler ve repoyu yeni klonlayan herkes bunu kullanir.
// 2) Gercek ders projesi 'vocabtv-ders': `flutter run --dart-define-from-file=firebase_ders.env.json`.
//    O dosya firebase/tools/make_env.mjs ile uretilir ve .gitignore'dadir: istemci anahtari public repoya girmez.
//    flutterfire configure'un yazdigi firebase_options.dart / google-services.json bu yuzden kullanilmiyor.
// Yayindaki 'vocabtv' projesine ASLA baglanilmaz (gercek kullanicilar var): [checkProjectAllowed].

const String _fbProjectId = String.fromEnvironment('FB_PROJECT_ID');

/// Gercek projeye mi baglaniyoruz? (env dosyasi verildiyse)
const bool kRealFirebase = _fbProjectId != '';

const String kProjectId = kRealFirebase ? _fbProjectId : 'demo-vocabtv-ders';

/// Gercek proje verildiyse emulator varsayilan olarak kapali; ikisini birlikte denemek icin USE_EMULATOR=true.
const bool kUseEmulator = bool.fromEnvironment('USE_EMULATOR', defaultValue: !kRealFirebase);

const String kForbiddenProjectId = 'vocabtv';

/// Emulatorde anahtar dogrulanmaz; demo degerleri yalnizca bicim olarak gecerli olmali.
Map<String, String> firebaseOptionValues() {
  if (!kRealFirebase) {
    return const {
      'apiKey': 'demo-api-key',
      'appId': '1:000000000000:android:0000000000000000',
      'messagingSenderId': '000000000000',
      'projectId': 'demo-vocabtv-ders',
      'storageBucket': '',
    };
  }
  return const {
    'apiKey': String.fromEnvironment('FB_API_KEY'),
    'appId': String.fromEnvironment('FB_APP_ID'),
    'messagingSenderId': String.fromEnvironment('FB_SENDER_ID'),
    'projectId': _fbProjectId,
    'storageBucket': String.fromEnvironment('FB_STORAGE_BUCKET'),
  };
}

/// Yanlis projeye baglanmayi baslangicta durdurur (sessizce yayindaki veriye yazmaktansa acilmasin).
void checkProjectAllowed(String projectId) {
  if (projectId == kForbiddenProjectId) {
    throw StateError('Yayindaki "$kForbiddenProjectId" projesi ders uygulamasinda kullanilamaz.');
  }
}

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
