import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/app.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/models/app_user.dart';
import 'package:vocabtv_flutter/services/app_services.dart';

import 'helpers/fake_auth_repository.dart';

const _student = AppUser(uid: 's1', email: 'ogrenci@ornek.com', displayName: 'Ayşe Öğrenci', role: AppRole.student, active: true);
const _passive = AppUser(uid: 'p1', email: 'pasif@ornek.com', displayName: 'Pasif', role: AppRole.student, active: false);

Future<FakeAuthRepository> _start(WidgetTester tester) async {
  final repo = FakeAuthRepository()
    ..addAccount(_student, 'sifre1234')
    ..addAccount(_passive, 'sifre1234');
  await tester.pumpWidget(VocabTvApp(services: AppServices(db: FakeFirebaseFirestore(), auth: repo)));
  repo.emitSignedOut();
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _login(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byKey(const Key('login-email')), email);
  await tester.enterText(find.byKey(const Key('login-password')), password);
  await tester.tap(find.widgetWithText(FilledButton, 'Giriş yap'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('oturum yokken uygulama giris ekraninda acilir', (tester) async {
    await _start(tester);
    expect(find.widgetWithText(FilledButton, 'Giriş yap'), findsOneWidget);
  });

  testWidgets('T-AUTH-1: bos alanlarla giris dogrulama hatasi verir, repository cagrilmaz', (tester) async {
    final repo = await _start(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.text('E-posta gerekli.'), findsOneWidget);
    expect(find.text('Şifre gerekli.'), findsOneWidget);
    expect(repo.signInCalls, 0);
  });

  testWidgets('T-AUTH-2: dogru bilgiyle giris ogrenci ana sayfasina gider', (tester) async {
    await _start(tester);
    await _login(tester, 'ogrenci@ornek.com', 'sifre1234');
    expect(find.text('Merhaba, Ayşe Öğrenci'), findsOneWidget);
    expect(find.text('VocabTV · Öğrenci'), findsOneWidget);
  });

  testWidgets('T-AUTH-3: hatali sifre Turkce mesaj gosterir', (tester) async {
    await _start(tester);
    await _login(tester, 'ogrenci@ornek.com', 'yanlis999');
    expect(find.text('E-posta ya da şifre hatalı. Tekrar dene.'), findsOneWidget);
  });

  testWidgets('pasif kullanici giris yapsa da iceri alinmaz ve mesaj gorur', (tester) async {
    await _start(tester);
    await _login(tester, 'pasif@ornek.com', 'sifre1234');
    expect(find.text('Hesabın pasif durumda. Yöneticiye başvur.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Giriş yap'), findsOneWidget);
  });

  testWidgets('cikis yapinca giris ekranina donulur', (tester) async {
    await _start(tester);
    await _login(tester, 'ogrenci@ornek.com', 'sifre1234');
    await tester.tap(find.byTooltip('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Giriş yap'), findsOneWidget);
  });

  testWidgets('T-AUTH-4: kayitta sifreler uyusmazsa hata verir, kayit yapilmaz', (tester) async {
    final repo = await _start(tester);
    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('register-name')), 'Veli Kişi');
    await tester.enterText(find.byKey(const Key('register-email')), 'veli@ornek.com');
    await tester.enterText(find.byKey(const Key('register-password')), 'sifre1234');
    await tester.enterText(find.byKey(const Key('register-password2')), 'sifre9999');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Kayıt ol'));
    await tester.tap(find.widgetWithText(FilledButton, 'Kayıt ol'));
    await tester.pumpAndSettle();
    expect(find.text('Şifreler aynı değil.'), findsOneWidget);
    expect(repo.registerCalls, 0);
  });

  testWidgets('veli olarak kayit olan kullanici veli ana sayfasina gider', (tester) async {
    await _start(tester);
    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Veli'));
    await tester.enterText(find.byKey(const Key('register-name')), 'Veli Kişi');
    await tester.enterText(find.byKey(const Key('register-email')), 'veli@ornek.com');
    await tester.enterText(find.byKey(const Key('register-password')), 'sifre1234');
    await tester.enterText(find.byKey(const Key('register-password2')), 'sifre1234');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Kayıt ol'));
    await tester.tap(find.widgetWithText(FilledButton, 'Kayıt ol'));
    await tester.pumpAndSettle();
    expect(find.text('VocabTV · Veli / Gözlemci'), findsOneWidget);
  });
}
