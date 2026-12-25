import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/roles.dart';
import '../providers/auth_provider.dart';
import '../providers/permission_provider.dart';
import '../router/paths.dart';
import '../router/role_tabs.dart';
import 'notification_bell.dart';

/// Dar/genis ekran siniri: telefonda alt cubuk, tablet/yatayda yan ray (Material onerisi 600 dp).
const double kNavRailBreakpoint = 600;

/// Her rolun ortak kabugu: ust cubuk (Bildirimler, Profil, Ayarlar, Cikis) + sekmeler.
/// Sekmeler roleTabs'tan gelir; dal degisimini go_router'in StatefulNavigationShell'i yapar, boylece
/// her sekme kendi gecmisini ve kaydirma yerini korur (Kutuphane'den Tekrar'a gecip donunce liste ayni yerde).
class RoleShell extends StatelessWidget {
  const RoleShell({super.key, required this.role, required this.navigationShell});

  final AppRole role;
  final StatefulNavigationShell navigationShell;

  void _select(int index) {
    // Secili sekmeye tekrar basmak o sekmenin kok sayfasina doner (alisilmis davranis).
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final tabs = roleTabs[role] ?? const <RoleTab>[];
    final wide = MediaQuery.sizeOf(context).width >= kNavRailBreakpoint;
    // NavigationBar/Rail en az iki hedef ister; tek sekmeli rolde (veli) gezinme cubugu yok.
    final showNav = tabs.length >= 2;
    final index = navigationShell.currentIndex.clamp(0, tabs.isEmpty ? 0 : tabs.length - 1);

    return Scaffold(
      appBar: AppBar(title: Text('VocabTV · ${role.label}'), actions: const [_ShellActions()]),
      body: Column(
        children: [
          const _PermissionBanner(),
          Expanded(
            child: showNav && wide
                ? Row(
                    children: [
                      NavigationRail(
                        selectedIndex: index,
                        onDestinationSelected: _select,
                        labelType: NavigationRailLabelType.all,
                        destinations: [
                          for (final t in tabs)
                            NavigationRailDestination(
                              icon: Icon(t.icon),
                              selectedIcon: Icon(t.selectedIcon),
                              label: Text(t.label),
                            ),
                        ],
                      ),
                      const VerticalDivider(width: 1, thickness: 1),
                      Expanded(child: navigationShell),
                    ],
                  )
                : navigationShell,
          ),
        ],
      ),
      bottomNavigationBar: showNav && !wide
          ? NavigationBar(
              selectedIndex: index,
              onDestinationSelected: _select,
              destinations: [
                for (final t in tabs)
                  NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selectedIcon), label: t.label),
              ],
            )
          : null,
    );
  }
}

/// Rol yetkileri okunamadiysa dugmeler gizli kalir (varsayilan ret); neden gizli oldugu ve cikis yolu gorunsun.
class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner();

  @override
  Widget build(BuildContext context) {
    final perms = context.watch<PermissionProvider>();
    if (!perms.failed) return const SizedBox.shrink();
    return MaterialBanner(
      content: const Text('Yetkilerin yüklenemedi, bazı düğmeler gizli. İnternet bağlantını kontrol et.'),
      actions: [TextButton(onPressed: perms.reload, child: const Text('Tekrar dene'))],
    );
  }
}

/// Ust cubuk eylemleri. Ortak sayfalar push ile acilir: geri tusu kabuga (ayni sekmeye) doner.
class _ShellActions extends StatelessWidget {
  const _ShellActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const NotificationBell(),
        IconButton(
          tooltip: 'Profil',
          icon: const Icon(Icons.person_outline),
          onPressed: () => context.push(Routes.profile),
        ),
        IconButton(
          tooltip: 'Ayarlar',
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => context.push(Routes.settings),
        ),
        IconButton(
          tooltip: 'Çıkış yap',
          icon: const Icon(Icons.logout),
          onPressed: () => context.read<AuthProvider>().signOut(),
        ),
      ],
    );
  }
}
