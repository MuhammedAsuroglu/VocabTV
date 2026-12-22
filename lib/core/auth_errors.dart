/// Repository'lerin firlattigi tek hata turu: ekran yalnizca [message] gosterir.
class AuthFailure implements Exception {
  const AuthFailure(this.code, this.message);
  final String code;
  final String message;

  @override
  String toString() => 'AuthFailure($code)';
}

/// Firebase hata kodu -> Turkce mesaj. Hesabin var olup olmadigini sizdirmamak icin
/// user-not-found ve wrong-password ayni mesaji verir.
String authErrorMessage(String code) {
  switch (code) {
    case 'invalid-credential':
    case 'wrong-password':
    case 'user-not-found':
    case 'invalid-login-credentials':
      return 'E-posta ya da şifre hatalı. Tekrar dene.';
    case 'email-already-in-use':
      return 'Bu e-posta ile zaten bir hesap var. Giriş yapmayı dene.';
    case 'invalid-email':
      return 'E-posta adresi geçerli görünmüyor.';
    case 'weak-password':
      return 'Şifre çok zayıf. En az 8 karakter, harf ve rakam kullan.';
    case 'too-many-requests':
      return 'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.';
    case 'network-request-failed':
      return 'İnternet bağlantını kontrol et ve tekrar dene.';
    case 'user-disabled':
      return 'Bu hesap devre dışı bırakılmış.';
    case 'profile-missing':
      return 'Hesap profili bulunamadı. Yöneticiye başvur.';
    case 'inactive':
      return 'Hesabın pasif durumda. Yöneticiye başvur.';
    case 'permission-denied':
      return 'Bu işlem için yetkin yok.';
    default:
      return 'Bir şeyler ters gitti. Tekrar dene.';
  }
}
