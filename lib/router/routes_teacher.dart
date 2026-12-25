import 'package:go_router/go_router.dart';

import '../core/roles.dart';
import '../screens/home/role_home_screen.dart';
import '../widgets/under_construction.dart';

// Ogretmen alani (/teacher/...). Sozlesme routes_student.dart basindaki notla ayni:
// teacherBranches() sirasi role_tabs.dart ile ayni; teacherPages() kabuk disi tam sayfalar (context.push).
// Sahibi: sinif/odev ajani. /teacher/episodes sekmesini (ogrenci ajaninin rolden bagimsiz Kutuphane ekrani)
// lider baglar.

class TeacherPaths {
  TeacherPaths._();
  static const home = '/teacher';
  static const classes = '/teacher/classes';
  static const episodes = '/teacher/episodes';

  /// Yeni sinif; duzenleme icin `?id=<classId>` sorgu parametresi.
  static const classEdit = '/teacher/classes/edit';
  static String classDetail(String id) => '/teacher/classes/$id';
  static String classReport(String id) => '/teacher/classes/$id/report';

  /// Yeni odev; duzenleme icin `?id=<assignmentId>`, sinif onceden secili gelsin diye `?classId=`.
  static const assignmentEdit = '/teacher/assignments/edit';
}

List<StatefulShellBranch> teacherBranches() => [
      StatefulShellBranch(routes: [
        GoRoute(path: TeacherPaths.home, builder: (_, _) => const RoleHomeScreen(role: AppRole.teacher)),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: TeacherPaths.classes, builder: (_, _) => const UnderConstruction(title: 'Sınıflarım')),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: TeacherPaths.episodes, builder: (_, _) => const UnderConstruction(title: 'Bölümler')),
      ]),
    ];

List<RouteBase> teacherPages() => [
      // 'edit' sabit yolu ':id'den ONCE: yoksa 'edit' bir sinif kimligi sanilir.
      GoRoute(
        path: TeacherPaths.classEdit,
        builder: (_, _) => const UnderConstruction(title: 'Sınıf', fullPage: true),
      ),
      GoRoute(
        path: '/teacher/classes/:id',
        builder: (_, _) => const UnderConstruction(title: 'Sınıf detayı', fullPage: true),
        routes: [
          GoRoute(
            path: 'report',
            builder: (_, _) => const UnderConstruction(title: 'Sınıf raporu', fullPage: true),
          ),
        ],
      ),
      GoRoute(
        path: TeacherPaths.assignmentEdit,
        builder: (_, _) => const UnderConstruction(title: 'Ödev', fullPage: true),
      ),
    ];
