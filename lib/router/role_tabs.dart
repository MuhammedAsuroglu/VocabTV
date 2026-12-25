import 'package:flutter/material.dart';

import '../core/roles.dart';
import 'routes_admin.dart';
import 'routes_observer.dart';
import 'routes_student.dart';
import 'routes_teacher.dart';

/// Kabuktaki bir sekme. [path] o sekmenin dalindaki ilk GoRoute'un yolu olmali (test/shell_test.dart denetler).
class RoleTab {
  const RoleTab(this.label, this.path, this.icon, this.selectedIcon);
  final String label;
  final String path;
  final IconData icon;
  final IconData selectedIcon;
}

/// Rol -> sekmeler. Sira `routes_<rol>.dart` icindeki `<rol>Branches()` sirasiyla AYNI: kabuk sekme indeksini dal
/// indeksine cevirir, sira kayarsa 'Tekrar'a basinca 'Kelimelerim' acilirdi.
const Map<AppRole, List<RoleTab>> roleTabs = {
  AppRole.student: [
    RoleTab('Ana sayfa', StudentPaths.home, Icons.home_outlined, Icons.home),
    RoleTab('Kütüphane', StudentPaths.library, Icons.video_library_outlined, Icons.video_library),
    RoleTab('Tekrar', StudentPaths.review, Icons.style_outlined, Icons.style),
    RoleTab('Kelimelerim', StudentPaths.words, Icons.bookmarks_outlined, Icons.bookmarks),
    RoleTab('Ödevlerim', StudentPaths.assignments, Icons.assignment_outlined, Icons.assignment),
  ],
  AppRole.teacher: [
    RoleTab('Ana sayfa', TeacherPaths.home, Icons.home_outlined, Icons.home),
    RoleTab('Sınıflar', TeacherPaths.classes, Icons.groups_outlined, Icons.groups),
    RoleTab('Bölümler', TeacherPaths.episodes, Icons.video_library_outlined, Icons.video_library),
  ],
  AppRole.observer: [
    RoleTab('Ana sayfa', ObserverPaths.home, Icons.home_outlined, Icons.home),
  ],
  AppRole.admin: [
    RoleTab('Ana sayfa', AdminPaths.home, Icons.home_outlined, Icons.home),
    RoleTab('Kullanıcılar', AdminPaths.users, Icons.people_outline, Icons.people),
    RoleTab('Roller', AdminPaths.roles, Icons.admin_panel_settings_outlined, Icons.admin_panel_settings),
    RoleTab('Sözlük', AdminPaths.lexicon, Icons.translate_outlined, Icons.translate),
    RoleTab('Denetim', AdminPaths.audit, Icons.fact_check_outlined, Icons.fact_check),
  ],
};
