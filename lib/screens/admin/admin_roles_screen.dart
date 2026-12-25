import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../core/roles.dart';
import '../../models/role_perms.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/admin_repository.dart';
import '../../repositories/role_repository.dart';
import '../../services/app_services.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/show_message.dart';
import '../../widgets/state_views.dart';

/// Genislik bu kadarsa dort rol yan yana tablo; darsa rol secip koleksiyon kartlari.
const double _kTableWidth = 740;

const _ops = [Op.create, Op.read, Op.update, Op.delete];

/// Admin rolunden kaldirilirsa yonetim ekranlari kilitlenen satirlar: kullanici yonetimi, bu matris ve denetim
/// kaydi (rol degisikligi onunla ayni toplu yazmada).
const _adminLocked = {Collections.users, Collections.roles, Collections.auditLogs};

/// Ekran 24: rol-yetki matrisi. Degisiklikler once taslakta birikir, onayla kaydedilir.
class AdminRolesScreen extends StatefulWidget {
  const AdminRolesScreen({super.key});

  @override
  State<AdminRolesScreen> createState() => _AdminRolesScreenState();
}

class _AdminRolesScreenState extends State<AdminRolesScreen> {
  late final RoleRepository _repo = RoleRepository(context.read<AppServices>().db);
  late final AdminRepository _admin = AdminRepository(context.read<AppServices>().db);
  late Stream<List<RolePerms>> _stream = _repo.watchAll();

  /// rol -> degistirilmis matris (yalniz dokunulan roller).
  final Map<String, Map<String, Set<String>>> _draft = {};
  String _selected = AppRole.teacher.id;
  bool _busy = false;

  Set<String> _opsOf(RolePerms role, String coll) => (_draft[role.id] ?? role.perms)[coll] ?? const {};

  void _toggle(RolePerms role, String coll, String op, bool on) => setState(() {
        final perms = _draft[role.id] ??= {for (final e in role.perms.entries) e.key: {...e.value}};
        final set = perms[coll] ??= {};
        on ? set.add(op) : set.remove(op);
      });

  List<({RolePerms before, RolePerms after})> _changes(List<RolePerms> roles) => [
        for (final r in roles)
          if (_draft[r.id] case final perms?)
            if (Collections.all.any((c) => !_same(r.perms[c], perms[c])))
              (before: r, after: RolePerms(id: r.id, name: r.name, perms: perms)),
      ];

  static bool _same(Set<String>? a, Set<String>? b) =>
      (a?.length ?? 0) == (b?.length ?? 0) && (a ?? const {}).containsAll(b ?? const {});

  Future<void> _save(List<({RolePerms before, RolePerms after})> changes) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Yetkiler kaydedilsin mi?',
      message: '${changes.map((c) => c.after.name).join(', ')} için yeni yetkiler hemen geçerli olur.',
      confirmLabel: 'Kaydet',
      destructive: false,
    );
    if (!ok || !mounted) return;
    final actor = context.read<AuthProvider>().user!.uid;
    final perms = context.read<PermissionProvider>();
    setState(() => _busy = true);
    try {
      await _admin.saveRoles(actorId: actor, changes: changes);
      if (!mounted) return;
      setState(_draft.clear);
      showMessage(context, 'Yetkiler kaydedildi.');
      await perms.reload();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = context.watch<PermissionProvider>().can(Collections.roles, Op.update);
    return StreamBuilder<List<RolePerms>>(
      stream: _stream,
      builder: (context, snap) => AsyncBody<List<RolePerms>>(
        snapshot: snap,
        onRetry: () => setState(() => _stream = _repo.watchAll()),
        isEmpty: (r) => r.isEmpty,
        emptyMessage: 'Rol tanımı bulunamadı. Tohum veriyi yükle.',
        builder: (context, data) {
          final order = [for (final r in AppRole.values) r.id];
          final roles = [...data]..sort((a, b) => order.indexOf(a.id).compareTo(order.indexOf(b.id)));
          final changes = _changes(roles);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: box.maxWidth >= _kTableWidth ? _table(roles, canEdit) : _cards(roles, canEdit),
                  ),
                ),
              ),
              if (canEdit)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton(
                    onPressed: _busy || changes.isEmpty ? null : () => _save(changes),
                    child: const Text('Kaydet'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _box(RolePerms role, String coll, String op, bool canEdit) {
    // Kayitli matriste olan kilitli yetki kaldirilamaz; eksikse geri eklenebilir.
    final locked =
        role.id == AppRole.admin.id && _adminLocked.contains(coll) && (role.perms[coll]?.contains(op) ?? false);
    return Checkbox(
      key: Key('perm-${role.id}-$coll-$op'),
      semanticLabel: '${role.name} $coll $op',
      visualDensity: VisualDensity.compact,
      // Tabloda 16 kutu yan yana: dokunma payi kucuk olmazsa 1000 px ekranda (yan ray dusunce) sigmiyor.
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      value: _opsOf(role, coll).contains(op),
      onChanged: canEdit && !locked && !_busy ? (v) => _toggle(role, coll, op, v ?? false) : null,
    );
  }

  static const _opLabels = {Op.create: 'Ekle', Op.read: 'Oku', Op.update: 'Değiştir', Op.delete: 'Sil'};

  Widget _collName(String coll) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text(collectionLabels[coll] ?? coll, style: t.titleSmall), Text(coll, style: t.bodySmall)],
    );
  }

  Widget _table(List<RolePerms> roles, bool canEdit) {
    const labelWidth = 168.0;
    final bold = Theme.of(context).textTheme.titleSmall;
    Widget row(Widget label, List<Widget> cells) => Row(
          children: [
            SizedBox(width: labelWidth, child: label),
            for (final c in cells) Expanded(child: c),
          ],
        );
    return Column(
      children: [
        row(const SizedBox(), [for (final r in roles) Center(child: Text(r.name, style: bold))]),
        row(const Text('c ekle, r oku, u değiştir, d sil'), [
          for (var i = 0; i < roles.length; i++)
            Row(children: [for (final o in _ops) Expanded(child: Center(child: Text(o, style: bold)))]),
        ]),
        const Divider(),
        for (final coll in Collections.all)
          row(_collName(coll), [
            for (final r in roles)
              Row(children: [for (final o in _ops) Expanded(child: Center(child: _box(r, coll, o, canEdit)))]),
          ]),
      ],
    );
  }

  Widget _cards(List<RolePerms> roles, bool canEdit) {
    final role = roles.firstWhere((r) => r.id == _selected, orElse: () => roles.first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          children: [
            for (final r in roles)
              ChoiceChip(
                key: Key('role-tab-${r.id}'),
                label: Text(r.name),
                selected: r.id == role.id,
                onSelected: (_) => setState(() => _selected = r.id),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (final coll in Collections.all)
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _collName(coll),
                  Wrap(
                    spacing: 12,
                    children: [
                      for (final o in _ops)
                        Row(mainAxisSize: MainAxisSize.min, children: [_box(role, coll, o, canEdit), Text(_opLabels[o]!)]),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
