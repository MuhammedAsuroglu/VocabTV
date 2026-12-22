import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/auth_errors.dart';
import 'package:vocabtv_flutter/core/validators.dart';

void main() {
  test('e-posta dogrulama', () {
    expect(validateEmail(''), isNotNull);
    expect(validateEmail('ali@'), isNotNull);
    expect(validateEmail('ali veli@ornek.com'), isNotNull);
    expect(validateEmail('  ali@ornek.com '), isNull);
  });

  test('sifre en az 8 karakter, harf ve rakam ister', () {
    expect(validatePassword('abc123'), 'Şifre en az 8 karakter olmalı.');
    expect(validatePassword('abcdefgh'), isNotNull);
    expect(validatePassword('12345678'), isNotNull);
    expect(validatePassword('şifre1234'), isNull);
  });

  test('ad soyad 2-60 karakter, bosluklar sayilmaz', () {
    expect(validateDisplayName(' a '), isNotNull);
    expect(validateDisplayName('Al'), isNull);
    expect(validateDisplayName('x' * 61), isNotNull);
  });

  test('hesap varligini sizdirmamak icin kullanici yok / yanlis sifre ayni mesaj', () {
    expect(authErrorMessage('user-not-found'), authErrorMessage('wrong-password'));
    expect(authErrorMessage('invalid-credential'), authErrorMessage('wrong-password'));
  });

  test('bilinmeyen kod genel mesaj verir, ham kod gostermez', () {
    final m = authErrorMessage('internal-error-xyz');
    expect(m.contains('internal'), isFalse);
  });
}
