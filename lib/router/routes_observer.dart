import 'package:go_router/go_router.dart';

import '../screens/observer/observer_home_screen.dart';
import '../screens/observer/observer_link_screen.dart';
import '../screens/observer/observer_student_screen.dart';

// Veli alani (/observer/...). Sozlesme routes_student.dart basindaki notla ayni. Sahibi: veli/admin/ortak ajani.
// Velinin tek sekmesi var: kabuk alt cubugu/yan rayi GOSTERMEZ (NavigationBar en az 2 hedef ister).

class ObserverPaths {
  ObserverPaths._();
  static const home = '/observer';
  static const link = '/observer/link';
  static String student(String id) => '/observer/students/$id';
}

List<StatefulShellBranch> observerBranches() => [
      StatefulShellBranch(routes: [
        GoRoute(path: ObserverPaths.home, builder: (_, _) => const ObserverHomeScreen()),
      ]),
    ];

List<RouteBase> observerPages() => [
      GoRoute(path: ObserverPaths.link, builder: (_, _) => const ObserverLinkScreen()),
      GoRoute(
        path: '/observer/students/:id',
        builder: (_, state) => ObserverStudentScreen(studentId: state.pathParameters['id']!),
      ),
    ];
