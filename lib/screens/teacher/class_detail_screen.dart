import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../core/theme.dart';
import '../../models/assignment.dart';
import '../../models/class_member.dart';
import '../../models/class_model_utils.dart';
import '../../models/invite_code.dart';
import '../../models/school_class.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/assignment_repository.dart';
import '../../repositories/class_repository.dart';
import '../../router/routes_teacher.dart';
import '../../services/app_services.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/firestore_list_view.dart';
import '../../widgets/page_body.dart';
import '../../widgets/show_message.dart';
import '../../widgets/state_views.dart';
import '../classes/class_widgets.dart';

/// Ekran 17: Sinif detayi. Sekmeler: Ogrenciler (cikar), Odevler (ver/duzenle), Katilma kodu (olustur/yenile/kapat).
class ClassDetailScreen extends StatefulWidget {
  const ClassDetailScreen({super.key, required this.classId});
  final String classId;

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  late final ClassRepository _repo = ClassRepository(context.read<AppServices>().db);

  // Kayit icinde: silinen sinif (null) 'yukleniyor' degil 'bulunamadi' gorunsun.
  late Stream<({SchoolClass? value})> _stream = _watch();

  Stream<({SchoolClass? value})> _watch() => _repo.watch(widget.classId).map((c) => (value: c));

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<({SchoolClass? value})>(
      stream: _stream,
      builder: (context, snap) {
        final c = snap.data?.value;
        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(c?.name ?? 'Sınıf'),
              actions: c == null
                  ? null
                  : [
                      IconButton(
                        tooltip: 'Sınıf raporu',
                        icon: const Icon(Icons.bar_chart),
                        onPressed: () => context.push(TeacherPaths.classReport(c.id)),
                      ),
                      if (context.watch<PermissionProvider>().can(Collections.classes, Op.update))
                        IconButton(
                          tooltip: 'Sınıfı düzenle',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => context.push('${TeacherPaths.classEdit}?id=${c.id}'),
                        ),
                    ],
              bottom: c == null
                  ? null
                  : const TabBar(
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.white70,
                      indicatorColor: AppColors.subtitle,
                      tabs: [
                        Tab(text: 'Öğrenciler'),
                        Tab(text: 'Ödevler'),
                        Tab(text: 'Kod'),
                      ],
                    ),
            ),
            body: AsyncBody<({SchoolClass? value})>(
              snapshot: snap,
              onRetry: () => setState(() => _stream = _watch()),
              isEmpty: (r) => r.value == null,
              emptyMessage: 'Sınıf bulunamadı. Silinmiş olabilir.',
              emptyIcon: Icons.search_off,
              builder: (context, r) => TabBarView(
                children: [
                  _MembersTab(schoolClass: r.value!, repo: _repo),
                  _AssignmentsTab(schoolClass: r.value!),
                  _CodeTab(schoolClass: r.value!, repo: _repo),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MembersTab extends StatelessWidget {
  const _MembersTab({required this.schoolClass, required this.repo});
  final SchoolClass schoolClass;
  final ClassRepository repo;

  Future<void> _remove(BuildContext context, ClassMember m) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Öğrenciyi çıkar',
      message: '${m.studentName} bu sınıftan çıkarılacak. '
          'Kodu bildiği için yeniden katılabilir; istemiyorsan "Kod" sekmesinden kodu yenile.',
      confirmLabel: 'Çıkar',
    );
    if (!ok || !context.mounted) return;
    try {
      await repo.removeMember(classId: schoolClass.id, studentId: m.studentId);
      if (context.mounted) showMessage(context, '${m.studentName} sınıftan çıkarıldı.');
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canRemove = context.watch<PermissionProvider>().can(Collections.classMembers, Op.delete);
    return FirestoreListView<ClassMember>(
      stream: () => repo.watchMembers(schoolClass.id),
      emptyMessage: 'Sınıfta henüz öğrenci yok. "Kod" sekmesindeki katılma kodunu öğrencilerine ver.',
      emptyIcon: Icons.person_add_alt,
      itemBuilder: (context, m) => Card(
        child: ListTile(
          leading: const Icon(Icons.person_outline),
          title: Text(m.studentName.isEmpty ? 'Adsız öğrenci' : m.studentName),
          subtitle: m.joinedAt == null ? null : Text('Katılma: ${formatDay(m.joinedAt!)}'),
          trailing: canRemove
              ? IconButton(
                  tooltip: 'Sınıftan çıkar',
                  icon: const Icon(Icons.person_remove_outlined),
                  onPressed: () => _remove(context, m),
                )
              : null,
        ),
      ),
    );
  }
}

class _AssignmentsTab extends StatelessWidget {
  const _AssignmentsTab({required this.schoolClass});
  final SchoolClass schoolClass;

  @override
  Widget build(BuildContext context) {
    final repo = AssignmentRepository(context.read<AppServices>().db);
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    final perms = context.watch<PermissionProvider>();
    final canCreate = perms.can(Collections.assignments, Op.create);
    final canEdit = perms.can(Collections.assignments, Op.update);
    void create() => context.push('${TeacherPaths.assignmentEdit}?classId=${schoolClass.id}');
    final now = DateTime.now();
    return FirestoreListView<Assignment>(
      stream: () => repo.watchClassAssignments(classId: schoolClass.id, teacherId: uid),
      header: canCreate
          ? FilledButton.icon(onPressed: create, icon: const Icon(Icons.add), label: const Text('Ödev ver'))
          : null,
      emptyMessage: 'Bu sınıfa henüz ödev vermedin.',
      emptyIcon: Icons.assignment_outlined,
      itemBuilder: (context, a) => Card(
        child: ListTile(
          leading: const Icon(Icons.assignment_outlined),
          title: Text(a.title),
          subtitle: DueLabel(dueAt: a.dueAt, late: a.isOverdue(now)),
          trailing: canEdit ? const Icon(Icons.edit_outlined) : null,
          onTap: canEdit ? () => context.push('${TeacherPaths.assignmentEdit}?id=${a.id}') : null,
        ),
      ),
    );
  }
}

class _CodeTab extends StatefulWidget {
  const _CodeTab({required this.schoolClass, required this.repo});
  final SchoolClass schoolClass;
  final ClassRepository repo;

  @override
  State<_CodeTab> createState() => _CodeTabState();
}

class _CodeTabState extends State<_CodeTab> {
  late final String _uid = context.read<AuthProvider>().user?.uid ?? '';
  late Stream<List<InviteCode>> _stream = _watch();
  bool _busy = false;

  Stream<List<InviteCode>> _watch() => widget.repo.codes.watchClassCodes(ownerId: _uid, classId: widget.schoolClass.id);

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showMessage(context, done);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _create() => _run(
    () => widget.repo.codes.createClassCode(
      classId: widget.schoolClass.id,
      ownerId: _uid,
      label: widget.schoolClass.name,
    ),
    'Katılma kodu oluşturuldu.',
  );

  Future<void> _renew() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Kodu yenile',
      message: 'Eski kod çalışmaz hale gelir; sınıftaki öğrenciler kalır.',
      confirmLabel: 'Yenile',
      destructive: false,
    );
    if (!ok || !mounted) return;
    await _run(
      () => widget.repo.codes.renewClassCode(
        classId: widget.schoolClass.id,
        ownerId: _uid,
        label: widget.schoolClass.name,
      ),
      'Yeni kod oluşturuldu.',
    );
  }

  Future<void> _close() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Katılımı kapat',
      message: 'Kod silinir, yeni öğrenci katılamaz. Sınıftaki öğrenciler kalır.',
      confirmLabel: 'Kapat',
    );
    if (!ok || !mounted) return;
    await _run(
      () => widget.repo.codes.closeClassCodes(classId: widget.schoolClass.id, ownerId: _uid),
      'Katılım kapatıldı.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final perms = context.watch<PermissionProvider>();
    final canCreate = perms.can(Collections.inviteCodes, Op.create);
    final canDelete = perms.can(Collections.inviteCodes, Op.delete);
    return StreamBuilder<List<InviteCode>>(
      stream: _stream,
      builder: (context, snap) => AsyncBody<List<InviteCode>>(
        snapshot: snap,
        onRetry: () => setState(() => _stream = _watch()),
        isEmpty: (codes) => codes.isEmpty,
        emptyMessage: 'Katılma kodu kapalı. Öğrenci almak için kod oluştur.',
        emptyIcon: Icons.key_off_outlined,
        emptyActionLabel: canCreate ? 'Kod oluştur' : null,
        onEmptyAction: _busy ? null : _create,
        builder: (context, codes) {
          final code = codes.first.code;
          return PageBody(
            scrollable: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Öğrencilerin "Ödevlerim > Sınıfa katıl" ekranına bu kodu yazar:'),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SelectableText(
                        code,
                        key: const Key('invite-code'),
                        style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: 6),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    if (context.mounted) showMessage(context, 'Kod kopyalandı.');
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Kodu kopyala'),
                ),
                if (canCreate && canDelete) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _renew,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Kodu yenile'),
                  ),
                ],
                if (canDelete) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _close,
                    style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                    icon: const Icon(Icons.block),
                    label: const Text('Katılımı kapat'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
