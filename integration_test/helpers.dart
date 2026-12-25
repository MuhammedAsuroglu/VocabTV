import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/firebase_config.dart';
import 'package:vocabtv_flutter/services/firebase_service.dart';

/// Birim testleri sahte Firestore kullanir ve KURALLARI BILMEZ. Buradaki testler repository'leri Android'de,
/// Firebase emulatorundeki GERCEK firestore.rules ile calistirir: sorgu kurala uymuyorsa burada yakalanir.
/// Calistirma: README "Testler" (emulator + tohum acik olmali).
const _password = 'Deneme1234'; // firebase/seed/seed.mjs, yalnizca yerel emulator

late FirebaseFirestore db;
FirebaseService? _service;

Future<void> connect() async {
  // Bu testler veri yazar: gercek projeye asla baglanmasin.
  if (!kUseEmulator || kRealFirebase) throw StateError('Uctan uca testler yalnizca emulatorde calisir');
  if (_service == null) {
    _service = await FirebaseService.init();
    // Kalici onbellek kapali: acikken snapshots().first once telefondaki eski belgeleri verir, sunucunun
    // (kuralin) cevabini degil; reddedilmesi gereken sorgu 'gecti' gorunuyordu.
    final f = _service!.firestore;
    f.settings = f.settings.copyWith(persistenceEnabled: false);
  }
  db = _service!.firestore;
}

/// Tohum hesabiyla girer, uid doner. Kisa ad: admin, ogretmen, ogrenci, veli.
Future<String> signInAs(String name) async {
  final cred =
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: '$name@vocabtv.test', password: _password);
  return cred.user!.uid;
}

/// Kural reddi bekler (baska hata testi dusurur).
Future<void> expectDenied(Future<Object?> Function() action) => expectLater(
      action(),
      throwsA(isA<FirebaseException>().having((e) => e.code, 'code', 'permission-denied')),
    );
