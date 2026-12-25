import 'package:go_router/go_router.dart';

import '../screens/admin/admin_audit_screen.dart';
import '../screens/admin/admin_home_screen.dart';
import '../screens/admin/admin_lexicon_screen.dart';
import '../screens/admin/admin_roles_screen.dart';
import '../screens/admin/admin_users_screen.dart';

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
        GoRoute(path: AdminPaths.home, builder: (_, _) => const AdminHomeScreen()),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: AdminPaths.users, builder: (_, _) => const AdminUsersScreen()),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: AdminPaths.roles, builder: (_, _) => const AdminRolesScreen()),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: AdminPaths.lexicon, builder: (_, _) => const AdminLexiconScreen()),
      ]),
      StatefulShellBranch(routes: [
        GoRoute(path: AdminPaths.audit, builder: (_, _) => const AdminAuditScreen()),
      ]),
    ];

List<RouteBase> adminPages() => const [];
