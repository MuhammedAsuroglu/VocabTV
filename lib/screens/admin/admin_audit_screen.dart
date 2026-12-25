import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/audit_entry.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/user_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/firestore_list_view.dart';
import '../common/format.dart';

/// Ekran 26: denetim kaydi, en yeniden eskiye. SALT OKUNUR (kural da guncelleme/silmeyi kapatir).
class AdminAuditScreen extends StatefulWidget {
  const AdminAuditScreen({super.key});

  @override
  State<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

class _AdminAuditScreenState extends State<AdminAuditScreen> {
  late final AdminRepository _repo = AdminRepository(context.read<AppServices>().db);

  /// uid -> ad; yuklenemezse kayit uid ile gosterilir.
  Map<String, String> _names = const {};
  String? _action;

  @override
  void initState() {
    super.initState();
    _loadNames();
  }

  Future<void> _loadNames() async {
    try {
      final users = await UserRepository(context.read<AppServices>().db).watchAll().first;
      if (mounted) setState(() => _names = {for (final u in users) u.uid: u.displayName});
    } catch (_) {
      // Ad gosterilemezse liste yine calisir.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FirestoreListView<AuditEntry>(
      stream: _repo.watchAudit,
      filter: (e) => _action == null || e.action == _action,
      emptyMessage: 'Henüz denetim kaydı yok.',
      emptyIcon: Icons.fact_check_outlined,
      header: DropdownButtonFormField<String?>(
        key: const Key('audit-filter'),
        initialValue: _action,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'İşlem türü'),
        items: [
          const DropdownMenuItem(value: null, child: Text('Hepsi')),
          for (final e in AuditEntry.actionLabels.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
        ],
        onChanged: (v) => setState(() => _action = v),
      ),
      itemBuilder: (context, e) => Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          title: Text(AuditEntry.actionLabels[e.action] ?? e.action),
          subtitle: Text([
            e.targetPath,
            e.details,
            [_names[e.actorId] ?? e.actorId, formatDateTime(e.at)].where((s) => s.isNotEmpty).join(' · '),
          ].where((s) => s.isNotEmpty).join('\n')),
        ),
      ),
    );
  }
}
