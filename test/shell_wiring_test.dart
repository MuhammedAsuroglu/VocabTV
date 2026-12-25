import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/models/app_user.dart';
import 'package:vocabtv_flutter/models/inbox_item.dart';

import 'helpers/pump_app.dart';

/// Kabuk ile modullerin baglantilari: tema ayari uygulanir, okunmamis rozeti, ad degisince karsilama yenilenir.
void main() {
  ThemeMode mode(WidgetTester t) => t.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;

  testWidgets('kayitli tema uygulanir, degisince aninda gecer, cikista cihaz temasina doner', (tester) async {
    final app = await pumpApp(tester);
    expect(mode(tester), ThemeMode.system);

    final doc = app.db.collection(Collections.userSettings).doc(app.user!.uid);
    await doc.set({'dailyGoal': 20, 'theme': 'dark'});
    await tester.pumpAndSettle();
    expect(mode(tester), ThemeMode.dark);

    await doc.set({'dailyGoal': 20, 'theme': 'light'});
    await tester.pumpAndSettle();
    expect(mode(tester), ThemeMode.light);

    await app.auth.signOut();
    await tester.pumpAndSettle();
    expect(mode(tester), ThemeMode.system);
  });

  testWidgets('bildirim rozeti yalniz okunmamislari sayar', (tester) async {
    final app = await pumpApp(tester);
    Badge badge() => tester.widget<Badge>(find.byType(Badge));
    expect(badge().isLabelVisible, isFalse);

    final col = app.db.collection(Collections.notifications);
    Map<String, dynamic> item({required bool read}) => InboxItem.createMap(
        userId: app.user!.uid, fromId: 'teacher-1', type: 'assignment', title: 'Ödev', body: '')
      ..[InboxItem.fRead] = read;
    await col.doc('a').set(item(read: false));
    await col.doc('b').set(item(read: false));
    await col.doc('c').set(item(read: true));
    await tester.pumpAndSettle();
    expect(badge().isLabelVisible, isTrue);
    expect((badge().label! as Text).data, '2');
  });

  testWidgets('profilde ad kaydedilince oturumdaki profil de yenilenir', (tester) async {
    final app = await pumpApp(tester, role: AppRole.observer, location: '/observer');
    await app.push('/profile');
    // Sahte oturum profili Firestore'dan degil kendi listesinden okur; sunucudaki yeni adi burada temsil eder.
    app.auth.addAccount(
      AppUser(
          uid: app.user!.uid, email: app.user!.email, displayName: 'Yeni Ad', role: AppRole.observer, active: true),
      kTestPassword,
    );
    await tester.enterText(find.byKey(const Key('profile-name')), 'Yeni Ad');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-name')), findsOneWidget, reason: 'kayit ekrani kapatmamali');
    final saved = await app.db.collection(Collections.users).doc(app.user!.uid).get();
    expect(saved.data()!['displayName'], 'Yeni Ad');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('Yeni Ad'), findsWidgets);
  });
}
