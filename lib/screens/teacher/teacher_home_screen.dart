import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../core/theme.dart';
import '../../models/assignment.dart';
import '../../models/school_class.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/assignment_repository.dart';
import '../../repositories/class_repository.dart';
import '../../repositories/class_stream_utils.dart';
import '../../router/routes_teacher.dart';
import '../../services/app_services.dart';
import '../../widgets/state_views.dart';
import '../classes/class_widgets.dart';

/// Ekran 15: Ogretmen ana sayfasi (kabuk sekmesi; Scaffold kabukta). Siniflar ozeti + son odevler.
class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

typedef _Dashboard = ({List<ClassSummary> classes, List<Assignment> assignments});

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  late Stream<_Dashboard> _stream = _build();

  /// Ana sayfada gosterilen son odev sayisi.
  static const _recentCount = 5;

  Stream<_Dashboard> _build() {
    final db = context.read<AppServices>().db;
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    return combineLatest2(
      ClassRepository(db).watchTeacherSummaries(uid),
      AssignmentRepository(db).watchTeacherAssignments(uid),
      (List<ClassSummary> c, List<Assignment> a) => (classes: c, assignments: a),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canCreate = context.watch<PermissionProvider>().can(Collections.classes, Op.create);
    return StreamBuilder<_Dashboard>(
      stream: _stream,
      builder: (context, snap) => AsyncBody<_Dashboard>(
        snapshot: snap,
        onRetry: () => setState(() => _stream = _build()),
        builder: (context, data) {
          final now = DateTime.now();
          final names = {for (final c in data.classes) c.schoolClass.id: c.schoolClass.name};
          final activeByClass = <String, int>{};
          for (final a in data.assignments) {
            if (!a.isOverdue(now)) activeByClass[a.classId] = (activeByClass[a.classId] ?? 0) + 1;
          }
          final recent = data.assignments.take(_recentCount).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Merhaba, ${user?.displayName ?? ''}', style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 4),
                      Text('${data.classes.length} sınıf · ${data.assignments.length} ödev'),
                      const SectionTitle('Sınıflarım'),
                      if (data.classes.isEmpty)
                        InlineEmpty(
                          message: 'Henüz sınıfın yok. Sınıf oluştur, öğrencilerine katılma kodunu ver.',
                          actionLabel: canCreate ? 'Sınıf oluştur' : null,
                          onAction: () => context.push(TeacherPaths.classEdit),
                        )
                      else ...[
                        for (final c in data.classes)
                          Card(
                            child: ListTile(
                              leading: const Icon(Icons.groups_outlined),
                              title: Text(c.schoolClass.name),
                              subtitle: Text(
                                '${c.studentCount} öğrenci · ${activeByClass[c.schoolClass.id] ?? 0} aktif ödev',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => context.push(TeacherPaths.classDetail(c.schoolClass.id)),
                            ),
                          ),
                        if (canCreate) ...[
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => context.push(TeacherPaths.classEdit),
                            icon: const Icon(Icons.add),
                            label: const Text('Sınıf oluştur'),
                          ),
                        ],
                      ],
                      const SectionTitle('Son ödevler'),
                      if (recent.isEmpty)
                        const InlineEmpty(message: 'Henüz ödev vermedin. Sınıf sayfasından "Ödev ver"e dokun.')
                      else
                        for (final a in recent)
                          Card(
                            child: ListTile(
                              leading: const Icon(Icons.assignment_outlined),
                              title: Text(a.title),
                              subtitle: DueLabel(
                                dueAt: a.dueAt,
                                prefix: names[a.classId] ?? '',
                                late: a.isOverdue(now),
                              ),
                              onTap: () => context.push(TeacherPaths.classDetail(a.classId)),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
