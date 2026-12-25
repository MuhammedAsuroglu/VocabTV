import 'package:go_router/go_router.dart';

import '../core/roles.dart';
import '../screens/home/role_home_screen.dart';
import '../widgets/under_construction.dart';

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
        GoRoute(path: ObserverPaths.home, builder: (_, _) => const RoleHomeScreen(role: AppRole.observer)),
      ]),
    ];

List<RouteBase> observerPages() => [
      GoRoute(
        path: ObserverPaths.link,
        builder: (_, _) => const UnderConstruction(title: 'Öğrenci bağla', fullPage: true),
      ),
      GoRoute(
        path: '/observer/students/:id',
        builder: (_, _) => const UnderConstruction(title: 'Öğrenci ilerlemesi', fullPage: true),
      ),
    ];
