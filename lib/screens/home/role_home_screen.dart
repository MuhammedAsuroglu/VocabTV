import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/roles.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/page_body.dart';

/// Rol ana sayfasi YER TUTUCUSU: kabugun 'Ana sayfa' sekmesinde gorunur (ust cubuk ve sekmeler RoleShell'de).
/// Her modul ajani kendi `routes_<rol>.dart` dosyasinda bunu kendi pano ekraniyla degistirir; bu dosyayi
/// degistirmez (dort rol ayni dosyayi paylasiyor).
class RoleHomeScreen extends StatelessWidget {
  const RoleHomeScreen({super.key, required this.role});
  final AppRole role;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final modules = plannedModules[role] ?? const [];
    return PageBody(
      scrollable: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Merhaba, ${user?.displayName ?? ''}', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text('${user?.email ?? ''} · ${role.label}'),
          const SizedBox(height: 24),
          Text('Yakında bu ekranda', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final m in modules)
            Card(
              child: ListTile(
                leading: const Icon(Icons.schedule, color: AppColors.muted),
                title: Text(m),
              ),
            ),
        ],
      ),
    );
  }
}
