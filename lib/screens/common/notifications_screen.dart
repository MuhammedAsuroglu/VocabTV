import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/inbox_item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/inbox_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/firestore_list_view.dart';
import '../../widgets/show_message.dart';
import 'format.dart';

/// Ekran 27: kendi bildirimlerim. Okunmamis kalin; dokununca okundu, kaydirarak ya da cop kutusuyla sil.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final InboxRepository _repo = InboxRepository(context.read<AppServices>().db);

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _delete(InboxItem item) async {
    final ok = await showConfirmDialog(context, title: 'Bildirim silinsin mi?', message: item.title);
    if (ok) await _guard(() => _repo.delete(item.id));
  }

  Future<void> _markAll(String uid) => _guard(() async {
        final count = await _repo.markAllRead(uid);
        if (mounted) showMessage(context, count == 0 ? 'Okunmamış bildirim yok.' : '$count bildirim okundu.');
      });

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().user?.uid;
    final perms = context.watch<PermissionProvider>();
    final canUpdate = perms.can(Collections.notifications, Op.update);
    final canDelete = perms.can(Collections.notifications, Op.delete);
    return Scaffold(
      appBar: AppBar(title: const Text('Bildirimler')),
      body: uid == null
          ? const SizedBox()
          : FirestoreListView<InboxItem>(
              stream: () => _repo.watch(uid),
              emptyMessage: 'Henüz bildirimin yok.',
              emptyIcon: Icons.notifications_none,
              header: canUpdate
                  ? Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _markAll(uid),
                        icon: const Icon(Icons.done_all),
                        label: const Text('Tümünü okundu yap'),
                      ),
                    )
                  : null,
              itemBuilder: (context, item) => _tile(item, canUpdate, canDelete),
            ),
    );
  }

  Widget _tile(InboxItem item, bool canUpdate, bool canDelete) {
    final weight = item.read ? FontWeight.w400 : FontWeight.w700;
    final card = Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(item.read ? Icons.mail_outline : Icons.mark_email_unread_outlined),
        title: Text(item.title, style: TextStyle(fontWeight: weight)),
        subtitle: Text([item.body, formatDateTime(item.createdAt)].where((s) => s.isNotEmpty).join('\n')),
        trailing: canDelete
            ? IconButton(tooltip: 'Sil', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(item))
            : null,
        onTap: canUpdate && !item.read ? () => _guard(() => _repo.markRead(item.id)) : null,
      ),
    );
    if (!canDelete) return card;
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
      ),
      // Satiri akis kaldirir; Dismissible kendi basina kaldirirsa silme basarisiz olunca agac tutarsiz kalirdi.
      confirmDismiss: (_) async {
        await _delete(item);
        return false;
      },
      child: card,
    );
  }
}
