import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/app_user.dart';
import '../../models/observer_link.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/observer_link_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/show_message.dart';
import 'format.dart';

/// Profildeki veli bolumu (yalniz ogrenci): kod uret/sil, bagli velileri gor ve kaldir.
class ObserverCodeSection extends StatefulWidget {
  const ObserverCodeSection({super.key, required this.student});
  final AppUser student;

  @override
  State<ObserverCodeSection> createState() => _ObserverCodeSectionState();
}

class _ObserverCodeSectionState extends State<ObserverCodeSection> {
  late final ObserverLinkRepository _repo = ObserverLinkRepository(context.read<AppServices>().db);
  late final Stream<List<ObserverInvite>> _invites = _repo.watchInvites(widget.student.uid);
  late final Stream<List<ObserverLink>> _links = _repo.watchForStudent(widget.student.uid);
  bool _busy = false;

  Future<void> _guard(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() => _guard(() async {
        await _repo.createInvite(studentId: widget.student.uid, studentName: widget.student.displayName);
      });

  Future<void> _deleteCode(String code) => _guard(() => _repo.deleteInvite(code));

  Future<void> _unlink(ObserverLink link) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Veli bağlantısı kaldırılsın mı?',
      message: 'Bu veli artık ilerlemeni göremez. Bağlandığı kod da silinir.',
      confirmLabel: 'Kaldır',
    );
    if (ok) await _guard(() => _repo.unlink(link));
  }

  @override
  Widget build(BuildContext context) {
    final perms = context.watch<PermissionProvider>();
    final title = Theme.of(context).textTheme.titleMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Veli kodu', style: title),
        const SizedBox(height: 4),
        const Text('Bu kodu velinle paylaş; ilerlemeni yalnızca görüntüleyebilir.'),
        const SizedBox(height: 8),
        StreamBuilder<List<ObserverInvite>>(
          stream: _invites,
          builder: (context, snap) {
            if (snap.hasError) return const Text('Kodlar yüklenemedi.');
            if (!snap.hasData) return const LinearProgressIndicator();
            if (snap.data!.isEmpty) return const Text('Henüz kodun yok.');
            return Column(
              children: [
                for (final invite in snap.data!)
                  Card(
                    child: ListTile(
                      title: SelectableText(
                        invite.code,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 4),
                      ),
                      trailing: perms.can(Collections.inviteCodes, Op.delete)
                          ? IconButton(
                              tooltip: 'Kodu sil',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: _busy ? null : () => _deleteCode(invite.code),
                            )
                          : null,
                    ),
                  ),
              ],
            );
          },
        ),
        if (perms.can(Collections.inviteCodes, Op.create)) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _create,
            icon: const Icon(Icons.add),
            label: const Text('Veli kodu oluştur'),
          ),
        ],
        const SizedBox(height: 24),
        Text('Bağlı veliler', style: title),
        StreamBuilder<List<ObserverLink>>(
          stream: _links,
          builder: (context, snap) {
            if (snap.hasError) return const Text('Bağlantılar yüklenemedi.');
            if (!snap.hasData) return const LinearProgressIndicator();
            final links = snap.data!;
            if (links.isEmpty) return const Text('Bağlı veli yok.');
            return Column(
              children: [
                for (var i = 0; i < links.length; i++)
                  Card(
                    child: ListTile(
                      // Velinin adi gosterilemez: kural baskasinin users belgesini actirmiyor.
                      title: Text('Veli ${i + 1}'),
                      subtitle: Text(formatDateTime(links[i].createdAt)),
                      trailing: perms.can(Collections.observerLinks, Op.delete)
                          ? IconButton(
                              tooltip: 'Bağlantıyı kaldır',
                              icon: const Icon(Icons.link_off),
                              onPressed: _busy ? null : () => _unlink(links[i]),
                            )
                          : null,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
