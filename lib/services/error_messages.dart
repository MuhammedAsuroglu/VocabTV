import 'package:firebase_core/firebase_core.dart';

import '../core/auth_errors.dart';

/// Yakalanan hatayi kullaniciya gosterilecek Turkce cumleye cevirir. Ham hata metni (Ingilizce, teknik,
/// bazen yol/kimlik iceren) ASLA ekrana cikmaz (NFR-03). Firebase'e dokunan katmanda durur ki ekranlar
/// firebase paketlerini import etmesin; ekranlar bunu widgets/show_message.dart uzerinden kullanir.
String userMessageFor(Object error) {
  if (error is AuthFailure) return error.message;
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return authErrorMessage('permission-denied');
      case 'unavailable':
      case 'deadline-exceeded':
      case 'network-request-failed':
        return authErrorMessage('network-request-failed');
      case 'not-found':
        return 'Kayıt bulunamadı. Silinmiş olabilir.';
      case 'already-exists':
        return 'Bu kayıt zaten var.';
      default:
        return authErrorMessage(error.code);
    }
  }
  if (error is ArgumentError || error is FormatException) return 'Girdiğin değerleri kontrol edip tekrar dene.';
  return authErrorMessage('unknown');
}
