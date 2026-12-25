import 'package:go_router/go_router.dart';

import '../core/roles.dart';
import '../screens/home/role_home_screen.dart';
import '../widgets/under_construction.dart';

// Admin alani (/admin/...). Sozlesme routes_student.dart basindaki notla ayni. Sahibi: veli/admin/ortak ajani.

class AdminPaths {
  AdminPaths._();
  static const home = '/admin';
  static const users = '/admin/users';
  static const roles = '/admin/roles';
  static const lexicon = '/admin/lexicon';
  static const audit = '/admin/audit';
}

List<StatefulShellBranch> adminBranches() => [
      StatefulShellBranch(routes: [
        GoRoute(path: AdminPaths.home, builder: (_, _) => const RoleHomeScreen(role: AppRole.admin)),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: AdminPaths.users, builder: (_, _) => const UnderConstruction(title: 'Kullanıcılar')),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: AdminPaths.roles, builder: (_, _) => const UnderConstruction(title: 'Roller ve yetkiler')),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: AdminPaths.lexicon, builder: (_, _) => const UnderConstruction(title: 'Sözlük ve çeviriler')),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: AdminPaths.audit, builder: (_, _) => const UnderConstruction(title: 'Denetim kaydı')),
      ]),
    ];

List<RouteBase> adminPages() => const [];
