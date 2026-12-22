// Form dogrulayicilari: hata metni ya da null (TextFormField.validator ile ayni sozlesme).

final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _letter = RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü]');
final _digit = RegExp(r'\d');

String? validateEmail(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'E-posta gerekli.';
  if (!_email.hasMatch(v)) return 'E-posta adresi geçerli görünmüyor.';
  return null;
}

/// Firebase en az 6 ister; ders projesinde daha guclu kural (docs/06).
String? validatePassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return 'Şifre gerekli.';
  if (v.length < 8) return 'Şifre en az 8 karakter olmalı.';
  if (!_letter.hasMatch(v) || !_digit.hasMatch(v)) return 'Şifrede en az bir harf ve bir rakam olmalı.';
  return null;
}

/// Giriste sadece bos olmamasi yeter: eski/kisa sifreli hesaplar da girebilsin.
String? validateLoginPassword(String? value) => (value ?? '').isEmpty ? 'Şifre gerekli.' : null;

String? validateDisplayName(String? value) {
  final v = value?.trim() ?? '';
  if (v.length < 2) return 'Ad soyad en az 2 karakter olmalı.';
  if (v.length > 60) return 'Ad soyad en fazla 60 karakter olabilir.';
  return null;
}
