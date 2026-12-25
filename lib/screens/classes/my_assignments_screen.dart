import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/class_report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/assignment_repository.dart';
import '../../router/routes_student.dart';
import '../../services/app_services.dart';
import '../../widgets/firestore_list_view.dart';
import 'class_widgets.dart';

/// Ekran 14: Odevlerim (kabuk sekmesi). Uyesi olunan butun siniflarin odevleri, son tarihe gore.
class MyAssignmentsScreen extends StatelessWidget {
  const MyAssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = AssignmentRepository(context.read<AppServices>().db);
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    final canJoin = context.watch<PermissionProvider>().can(Collections.classMembers, Op.create);
    void join() => context.push(StudentPaths.join);
    final now = DateTime.now();
    return FirestoreListView<StudentAssignment>(
      stream: () => repo.watchStudentAssignments(uid),
      header: canJoin
          ? OutlinedButton.icon(
              onPressed: join,
              icon: const Icon(Icons.group_add_outlined),
              label: const Text('Sınıfa katıl'),
            )
          : null,
      emptyMessage: 'Henüz ödevin yok. Öğretmeninin verdiği kodla sınıfa katıl; verilen ödevler burada görünür.',
      emptyIcon: Icons.assignment_outlined,
      itemBuilder: (context, s) {
        final a = s.assignment;
        final late = a.isOverdue(now) && s.percent < 100;
        return Card(
          child: ListTile(
            title: Text(a.title),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DueLabel(dueAt: a.dueAt, prefix: s.className, late: late),
                  const SizedBox(height: 6),
                  PercentBar(percent: s.percent, late: late),
                ],
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(studentAssignmentPath(a.id)),
          ),
        );
      },
    );
  }
}
