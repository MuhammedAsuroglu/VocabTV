import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/observer_link.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/observer_link_repository.dart';
import '../../router/routes_observer.dart';
import '../../services/app_services.dart';
import '../../widgets/firestore_list_view.dart';

/// Ekran 20: velinin bagli ogrencileri.
class ObserverHomeScreen extends StatefulWidget {
  const ObserverHomeScreen({super.key});

  @override
  State<ObserverHomeScreen> createState() => _ObserverHomeScreenState();
}

class _ObserverHomeScreenState extends State<ObserverHomeScreen> {
  late final ObserverLinkRepository _repo = ObserverLinkRepository(context.read<AppServices>().db);

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canLink = context.watch<PermissionProvider>().can(Collections.observerLinks, Op.create);
    if (user == null) return const SizedBox();
    return FirestoreListView<ObserverLink>(
      stream: () => _repo.watchForObserver(user.uid),
      emptyMessage: 'Henüz bağlı öğrencin yok. Öğrencinin profilinden alacağı veli koduyla bağlan.',
      emptyIcon: Icons.family_restroom,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Merhaba, ${user.displayName}', style: Theme.of(context).textTheme.headlineSmall),
          if (canLink) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => context.push(ObserverPaths.link),
              icon: const Icon(Icons.add_link),
              label: const Text('Öğrenci bağla'),
            ),
          ],
        ],
      ),
      itemBuilder: (context, link) => Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.school_outlined),
          title: Text(link.studentName),
          subtitle: const Text('İlerlemeyi gör'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(ObserverPaths.student(link.studentId)),
        ),
      ),
    );
  }
}
