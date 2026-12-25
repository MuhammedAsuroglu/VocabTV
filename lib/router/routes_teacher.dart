import 'package:go_router/go_router.dart';

import '../screens/teacher/assignment_edit_screen.dart';
import '../screens/teacher/class_detail_screen.dart';
import '../screens/teacher/class_edit_screen.dart';
import '../screens/teacher/class_list_screen.dart';
import '../screens/teacher/class_report_screen.dart';
import '../screens/teacher/teacher_home_screen.dart';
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
        GoRoute(path: TeacherPaths.home, builder: (_, _) => const TeacherHomeScreen()),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: TeacherPaths.classes, builder: (_, _) => const ClassListScreen()),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: TeacherPaths.episodes, builder: (_, _) => const UnderConstruction(title: 'Bölümler')),
      ]),
    ];

List<RouteBase> teacherPages() => [
      // 'edit' sabit yolu ':id'den ONCE: yoksa 'edit' bir sinif kimligi sanilir.
      GoRoute(
        path: TeacherPaths.classEdit,
        builder: (_, state) => ClassEditScreen(classId: state.uri.queryParameters['id']),
      ),
      GoRoute(
        path: '/teacher/classes/:id',
        builder: (_, state) => ClassDetailScreen(classId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'report',
            builder: (_, state) => ClassReportScreen(classId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: TeacherPaths.assignmentEdit,
        builder: (_, state) => AssignmentEditScreen(
          assignmentId: state.uri.queryParameters['id'],
          classId: state.uri.queryParameters['classId'],
        ),
      ),
    ];
