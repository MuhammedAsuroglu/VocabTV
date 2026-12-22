import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/roles.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';

/// Rol ana sayfasi KABUGU: rol korumasi ve cikis calisir; icerik yol haritasindaki modullerle dolacak (docs/07).
class RoleHomeScreen extends StatelessWidget {
  const RoleHomeScreen({super.key, required this.role});
  final AppRole role;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final modules = plannedModules[role] ?? const [];
    return Scaffold(
      appBar: AppBar(
        title: Text('VocabTV · ${role.label}'),
        actions: [
          IconButton(
            tooltip: 'Çıkış yap',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().signOut(),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
          child: ListView(
            padding: const EdgeInsets.all(20),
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
        ),
      ),
    );
  }
}
