import 'package:go_router/go_router.dart';

import '../screens/classes/assignment_detail_screen.dart';
import '../screens/classes/join_class_screen.dart';
import '../screens/classes/my_assignments_screen.dart';
import '../screens/content/library_screen.dart';
import '../screens/student/my_words_screen.dart';
import '../screens/student/review_screen.dart';
import '../screens/student/stats_screen.dart';
import '../screens/student/student_home_screen.dart';

// Ogrenci alani (/student/...). SOZLESME (docs/03 'Modul sozlesmesi'):
// - studentBranches(): kabuktaki sekmeler; SIRA lib/router/role_tabs.dart ile ayni (test denetler).
//   Sekme sayfasi Scaffold/AppBar KURMAZ (kabukta var); govdeyi PageBody / FirestoreListView ile yazar.
//   Sekmenin alt sayfasi alt cubuk gorunur kalsin isteniyorsa o GoRoute'un routes: listesine eklenir.
// - studentPages(): kabugun DISINDA tam sayfa acilanlar (kendi Scaffold + AppBar'i), context.push ile acilir.
// Bu dosyayi iki ajan degistirir: icerik/tekrar ajani 'ICERIK' bloklarini, sinif/odev ajani 'SINIF' bloklarini.
// Bloklar birbirinden ayri tutuldu ki birlestirmede cakisma cikmasin.

class StudentPaths {
  StudentPaths._();
  static const home = '/student';
  static const library = '/student/library';
  static const review = '/student/review';
  static const words = '/student/words';
  static const assignments = '/student/assignments';
  static const stats = '/student/stats';
  static const join = '/student/join';
}

List<StatefulShellBranch> studentBranches() => [
      _homeBranch(),
      _libraryBranch(),
      _reviewBranch(),
      _wordsBranch(),
      _assignmentsBranch(),
    ];

List<RouteBase> studentPages() => [
      ..._contentPages(),
      ..._classPages(),
    ];

// ===================== ICERIK: ogrenci icerik/tekrar ajani =====================

StatefulShellBranch _homeBranch() => StatefulShellBranch(routes: [
      GoRoute(path: StudentPaths.home, builder: (_, _) => const StudentHomeScreen()),
    ]);

StatefulShellBranch _libraryBranch() => StatefulShellBranch(routes: [
      GoRoute(path: StudentPaths.library, builder: (_, _) => const LibraryScreen()),
    ]);

StatefulShellBranch _reviewBranch() => StatefulShellBranch(routes: [
      GoRoute(path: StudentPaths.review, builder: (_, _) => const ReviewScreen()),
    ]);

StatefulShellBranch _wordsBranch() => StatefulShellBranch(routes: [
      GoRoute(path: StudentPaths.words, builder: (_, _) => const MyWordsScreen()),
    ]);

List<RouteBase> _contentPages() => [
      GoRoute(
        path: StudentPaths.stats,
        builder: (_, _) => const StatsScreen(),
      ),
    ];

// ===================== SINIF: sinif/odev ajani =====================

/// Ogrencinin odev detayi (tam sayfa). StudentPaths'e eklenmedi: o sinifi iki ajan birden degistirirdi.
String studentAssignmentPath(String id) => '${StudentPaths.assignments}/$id';

StatefulShellBranch _assignmentsBranch() => StatefulShellBranch(routes: [
      GoRoute(path: StudentPaths.assignments, builder: (_, _) => const MyAssignmentsScreen()),
    ]);

List<RouteBase> _classPages() => [
      GoRoute(
        path: StudentPaths.join,
        builder: (_, _) => const JoinClassScreen(),
      ),
      GoRoute(
        path: '${StudentPaths.assignments}/:id',
        builder: (_, state) => AssignmentDetailScreen(assignmentId: state.pathParameters['id']!),
      ),
    ];
