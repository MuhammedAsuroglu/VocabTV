import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../core/roles.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/user_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/firestore_list_view.dart';
import '../../widgets/show_message.dart';
import 'search_text.dart';

/// Ekran 23: liste, arama, rol degistirme, aktif/pasif. Kendi satirinda dugme kapali (kilitlenme onlemi).
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late final UserRepository _users = UserRepository(context.read<AppServices>().db);
  late final AdminRepository _admin = AdminRepository(context.read<AppServices>().db);
  String _query = '';
  AppRole? _roleFilter;

  bool _matches(AppUser u) {
    if (_roleFilter != null && u.role != _roleFilter) return false;
    final q = foldForSearch(_query.trim());
    return q.isEmpty || foldForSearch(u.displayName).contains(q) || foldForSearch(u.email).contains(q);
  }

  Future<void> _edit(AppUser target) async {
    final actor = context.read<AuthProvider>().user!.uid;
    final notify = context.read<PermissionProvider>().can(Collections.notifications, Op.create);
    final result = await showDialog<({AppRole role, bool active})>(
      context: context,
      builder: (_) => _UserDialog(user: target),
    );
    if (result == null) return;
    try {
      await _admin.changeUser(
          actorId: actor, target: target, role: result.role, active: result.active, notify: notify);
      if (mounted) showMessage(context, 'Kaydedildi.');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selfId = context.watch<AuthProvider>().user?.uid;
    final canUpdate = context.watch<PermissionProvider>().can(Collections.users, Op.update);
    return FirestoreListView<AppUser>(
      stream: _users.watchAll,
      filter: _matches,
      emptyMessage: 'Henüz kullanıcı yok.',
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('user-search'),
            decoration: const InputDecoration(labelText: 'Ad ya da e-posta ara', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final r in [null, ...AppRole.values])
                ChoiceChip(
                  key: Key('role-filter-${r?.id ?? 'all'}'),
                  label: Text(r?.label ?? 'Hepsi'),
                  selected: _roleFilter == r,
                  onSelected: (_) => setState(() => _roleFilter = r),
                ),
            ],
          ),
        ],
      ),
      itemBuilder: (context, u) {
        final self = u.uid == selfId;
        return Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: Icon(u.active ? Icons.person_outline : Icons.person_off_outlined),
            title: Text(u.displayName),
            subtitle: Text('${u.email}\n${u.role.label} · ${u.active ? 'Aktif' : 'Pasif'}'),
            isThreeLine: true,
            trailing: canUpdate
                ? IconButton(
                    key: Key('edit-user-${u.uid}'),
                    tooltip: self ? 'Kendi hesabını değiştiremezsin' : 'Rol ve durum',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: self ? null : () => _edit(u),
                  )
                : null,
          ),
        );
      },
    );
  }
}

class _UserDialog extends StatefulWidget {
  const _UserDialog({required this.user});
  final AppUser user;

  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  late AppRole _role = widget.user.role;
  late bool _active = widget.user.active;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.user.displayName),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<AppRole>(
              key: const Key('user-role'),
              initialValue: _role,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Rol'),
              items: [for (final r in AppRole.values) DropdownMenuItem(value: r, child: Text(r.label))],
              onChanged: (v) => _role = v ?? _role,
            ),
            SwitchListTile(
              key: const Key('user-active'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Hesap aktif'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        TextButton(onPressed: () => Navigator.pop(context, (role: _role, active: _active)), child: const Text('Kaydet')),
      ],
    );
  }
}
