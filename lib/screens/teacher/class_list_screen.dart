import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/collections.dart';
import '../../models/school_class.dart';
import '../../providers/auth_provider.dart';
import '../../providers/permission_provider.dart';
import '../../repositories/class_repository.dart';
import '../../router/routes_teacher.dart';
import '../../services/app_services.dart';
import '../../widgets/firestore_list_view.dart';

/// 'Sınıflar' sekmesi: ogretmenin siniflari (ogrenci sayisiyla). Ekran 16'ya (olustur) ve 17'ye (detay) acilir.
class ClassListScreen extends StatelessWidget {
  const ClassListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = ClassRepository(context.read<AppServices>().db);
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    final canCreate = context.watch<PermissionProvider>().can(Collections.classes, Op.create);
    void create() => context.push(TeacherPaths.classEdit);
    return FirestoreListView<ClassSummary>(
      stream: () => repo.watchTeacherSummaries(uid),
      header: canCreate
          ? FilledButton.icon(onPressed: create, icon: const Icon(Icons.add), label: const Text('Sınıf oluştur'))
          : null,
      emptyMessage: 'Henüz sınıfın yok. Sınıf oluştur, öğrencilerine katılma kodunu ver.',
      emptyIcon: Icons.groups_outlined,
      itemBuilder: (context, c) => Card(
        child: ListTile(
          leading: const Icon(Icons.groups_outlined),
          title: Text(c.schoolClass.name),
          subtitle: Text('${c.studentCount} öğrenci'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(TeacherPaths.classDetail(c.schoolClass.id)),
        ),
      ),
    );
  }
}
