import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/roles.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/user_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/firestore_list_view.dart';

/// Ekran 22: rol bazinda kullanici sayilari.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

/// Sayim satiri: [role] null ise toplam.
typedef _Count = ({AppRole? role, int total, int inactive});

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late final UserRepository _repo = UserRepository(context.read<AppServices>().db);

  static List<_Count> _summarize(List<AppUser> users) {
    if (users.isEmpty) return const [];
    _Count count(AppRole? role) {
      final list = role == null ? users : users.where((u) => u.role == role).toList();
      return (role: role, total: list.length, inactive: list.where((u) => !u.active).length);
    }

    return [count(null), for (final r in AppRole.values) count(r)];
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthProvider>().user?.displayName ?? '';
    return FirestoreListView<_Count>(
      stream: () => _repo.watchAll().map(_summarize),
      emptyMessage: 'Henüz kullanıcı yok.',
      header: Text('Merhaba, $name', style: Theme.of(context).textTheme.headlineSmall),
      itemBuilder: (context, c) => Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          key: Key('count-${c.role?.id ?? 'all'}'),
          title: Text(c.role?.label ?? 'Toplam kullanıcı'),
          subtitle: c.inactive > 0 ? Text('${c.inactive} pasif') : null,
          trailing: Text('${c.total}', style: Theme.of(context).textTheme.headlineSmall),
        ),
      ),
    );
  }
}
