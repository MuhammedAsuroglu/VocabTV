import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:vocabtv_flutter/core/collections.dart';
import 'package:vocabtv_flutter/core/roles.dart';
import 'package:vocabtv_flutter/providers/permission_provider.dart';
import 'package:vocabtv_flutter/router/role_tabs.dart';
import 'package:vocabtv_flutter/router/routes_admin.dart';
import 'package:vocabtv_flutter/router/routes_observer.dart';
import 'package:vocabtv_flutter/router/routes_student.dart';
import 'package:vocabtv_flutter/router/routes_teacher.dart';
import 'package:vocabtv_flutter/services/app_services.dart';

import 'helpers/pump_app.dart';

const _expectedTabs = {
  AppRole.student: ['Ana sayfa', 'Kütüphane', 'Tekrar', 'Kelimelerim', 'Ödevlerim'],
  AppRole.teacher: ['Ana sayfa', 'Sınıflar', 'Bölümler'],
  AppRole.observer: ['Ana sayfa'],
  AppRole.admin: ['Ana sayfa', 'Kullanıcılar', 'Roller', 'Sözlük', 'Denetim'],
};

void main() {
  test('sekme sirasi rota dallarinin sirasiyla ayni (sekme indeksi = dal indeksi)', () {
    final branches = {
      AppRole.student: studentBranches(),
      AppRole.teacher: teacherBranches(),
      AppRole.observer: observerBranches(),
      AppRole.admin: adminBranches(),
    };
    for (final role in AppRole.values) {
      final tabs = roleTabs[role]!;
      expect(tabs.map((t) => t.label).toList(), _expectedTabs[role], reason: role.id);
      final branchPaths = [for (final b in branches[role]!) (b.routes.first as GoRoute).path];
      expect(branchPaths, tabs.map((t) => t.path).toList(), reason: role.id);
      expect(tabs.first.path, role.homePath);
    }
  });

  for (final role in AppRole.values) {
    testWidgets('${role.id}: genis ekranda kendi sekmeleri ve ust cubuk eylemleri', (tester) async {
      await pumpApp(tester, role: role, size: kTabletSize);
      expect(find.text('VocabTV · ${role.label}'), findsOneWidget);
      expect(find.text('Merhaba, ${testUser(role).displayName}'), findsOneWidget);
      for (final tip in ['Bildirimler', 'Profil', 'Ayarlar', 'Çıkış yap']) {
        expect(find.byTooltip(tip), findsOneWidget, reason: tip);
      }
      final tabs = _expectedTabs[role]!;
      if (tabs.length < 2) {
        // Tek sekmeli rol: gezinme cubugu yok.
        expect(find.byType(NavigationRail), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);
        return;
      }
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      for (final t in tabs) {
        expect(find.descendant(of: find.byType(NavigationRail), matching: find.text(t)), findsOneWidget, reason: t);
      }
      // Baska rollerin sekmeleri gorunmez.
      final others = {for (final r in AppRole.values) ..._expectedTabs[r]!}.difference(tabs.toSet());
      for (final t in others) {
        expect(find.text(t), findsNothing, reason: t);
      }
    });

    testWidgets('${role.id}: dar ekranda (360 px) alt cubuk, tasma yok', (tester) async {
      await pumpApp(tester, role: role, size: kPhoneSize);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(NavigationBar), _expectedTabs[role]!.length >= 2 ? findsOneWidget : findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sekmeye dokununca o sekmenin sayfasi acilir, kabuk kalir', (tester) async {
    final app = await pumpApp(tester, role: AppRole.student);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Kütüphane')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kütüphanen boş'), findsOneWidget); // Kutuphane ekrani (prompt 07) bos durumu
    expect(app.router.state.uri.path, StudentPaths.library);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('ogrenci /admin adresine gidemez, kendi ana sayfasina doner', (tester) async {
    final app = await pumpApp(tester, role: AppRole.student);
    await app.go(AdminPaths.users);
    expect(app.router.state.uri.path, StudentPaths.home);
    expect(find.text('VocabTV · Öğrenci'), findsOneWidget);
    await app.go('/teacher/classes/abc');
    expect(app.router.state.uri.path, StudentPaths.home);
  });

  testWidgets('veli bolum ekleme adresine gidemez', (tester) async {
    final observer = await pumpApp(tester, role: AppRole.observer);
    await observer.go('/episodes/new');
    expect(observer.router.state.uri.path, ObserverPaths.home);
  });

  testWidgets('ogretmen ortak bolum sayfasini acar', (tester) async {
    final teacher = await pumpApp(tester, role: AppRole.teacher);
    await teacher.push('/episodes/new');
    expect(find.text('Bölüm ekle'), findsOneWidget);
  });

  testWidgets('Bildirimler ust cubuktan acilir, geri tusu kabuga doner', (tester) async {
    await pumpApp(tester, role: AppRole.teacher);
    await tester.tap(find.byTooltip('Bildirimler'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Bildirimler'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('VocabTV · Öğretmen'), findsOneWidget);
  });

  testWidgets('bilinmeyen adres girisli kullaniciyi ana sayfasina dondurur', (tester) async {
    final app = await pumpApp(tester, role: AppRole.admin);
    await app.go('/boyle-bir-yer-yok');
    expect(app.router.state.uri.path, AdminPaths.home);
  });

  testWidgets('kokte AppServices ve PermissionProvider var; izinler tohum matrisinden', (tester) async {
    await pumpApp(tester, role: AppRole.teacher);
    final ctx = tester.element(find.byType(NavigationBar));
    expect(ctx.read<AppServices>().db, isNotNull);
    final perms = ctx.read<PermissionProvider>();
    expect(perms.can(Collections.classes, Op.create), isTrue);
    expect(perms.can(Collections.roles, Op.update), isFalse);
  });
}
