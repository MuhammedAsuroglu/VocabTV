import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/inbox_item.dart';
import '../providers/auth_provider.dart';
import '../repositories/inbox_repository.dart';
import '../router/paths.dart';
import '../services/app_services.dart';

/// Ust cubuktaki bildirim dugmesi: okunmamis sayisini rozetle gosterir.
/// Akis State'te bir kez kurulur; build'de kurulsaydi kabuk her cizildiginde Firestore'a yeniden abone olurdu.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  late final Stream<List<InboxItem>> _stream;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().user?.uid;
    _stream = uid == null ? const Stream.empty() : InboxRepository(context.read<AppServices>().db).watch(uid);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<InboxItem>>(
      stream: _stream,
      builder: (context, snap) {
        // Hata ya da yukleniyor: rozetsiz dugme. Asil hata mesaji Bildirimler ekraninda gosterilir.
        final unread = snap.data?.where((n) => !n.read).length ?? 0;
        return IconButton(
          tooltip: 'Bildirimler',
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text(unread > 9 ? '9+' : '$unread', semanticsLabel: '$unread okunmamış bildirim'),
            child: const Icon(Icons.notifications_outlined),
          ),
          onPressed: () => context.push(Routes.notifications),
        );
      },
    );
  }
}
