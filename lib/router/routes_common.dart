import 'package:go_router/go_router.dart';

import '../core/roles.dart';
import '../screens/common/about_screen.dart';
import '../screens/common/notifications_screen.dart';
import '../screens/common/profile_screen.dart';
import '../screens/common/settings_screen.dart';
import '../screens/content/episode_detail_screen.dart';
import '../screens/content/episode_new_screen.dart';
import '../screens/content/word_detail_screen.dart';
import 'paths.dart';

// Birden cok rolun actigi tam sayfalar (kabuk disi, context.push ile). Her adresin HANGI rollere acik oldugu
// asagidaki *PathRoles tablolarinda: app_router.authRedirect bu listeye bakar; listede olmayan, rol alaninda da
// olmayan adres girisli kullaniciyi ana sayfasina dondurur (varsayilan ret). YENI ortak adres eklerken
// tabloya da ekle, yoksa sayfa acilmaz.
// Bu dosyayi iki ajan degistirir: veli/admin/ortak ajani 'HESAP', ogrenci icerik ajani 'ICERIK' blogunu.

const _allRoles = {AppRole.admin, AppRole.teacher, AppRole.student, AppRole.observer};

/// Adres oneki -> izinli roller. Onek eslesmesi AppRole.ownerOfPath ile ayni: '/words' hem '/words'
/// hem '/words/...' adreslerini kapsar, '/wordsx'i kapsamaz.
const Map<String, Set<AppRole>> commonPathRoles = {
  ..._accountPathRoles,
  ..._contentPathRoles,
};

List<RouteBase> commonPages() => [
      ..._accountPages(),
      ..._contentPages(),
    ];

/// Ortak adres degilse null.
Set<AppRole>? commonRolesFor(String path) {
  for (final e in commonPathRoles.entries) {
    if (path == e.key || path.startsWith('${e.key}/')) return e.value;
  }
  return null;
}

// ===================== HESAP: veli/admin/ortak ajani =====================

const Map<String, Set<AppRole>> _accountPathRoles = {
  Routes.notifications: _allRoles,
  Routes.profile: _allRoles,
  Routes.settings: _allRoles,
  Routes.about: _allRoles,
};

List<RouteBase> _accountPages() => [
      GoRoute(path: Routes.notifications, builder: (_, _) => const NotificationsScreen()),
      GoRoute(path: Routes.profile, builder: (_, _) => const ProfileScreen()),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
      GoRoute(path: Routes.about, builder: (_, _) => const AboutScreen()),
    ];

// ===================== ICERIK: ogrenci icerik/tekrar ajani =====================

const Map<String, Set<AppRole>> _contentPathRoles = {
  '/episodes': {AppRole.student, AppRole.teacher},
  // Ogretmen de acar (bolumdeki kelimeye dokununca); kisisel dugmeler yetkiye gore gizli.
  '/words': {AppRole.student, AppRole.teacher},
};

List<RouteBase> _contentPages() => [
      // 'new' sabit yolu ':id'den ONCE: yoksa 'new' bir bolum kimligi sanilir.
      GoRoute(
        path: Routes.episodeNew,
        builder: (_, _) => const EpisodeNewScreen(),
      ),
      GoRoute(
        path: '/episodes/:id',
        builder: (_, state) => EpisodeDetailScreen(episodeId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/words/:lemma',
        // go_router yol parametresini cozer; Routes.word() kodlar
        builder: (_, state) => WordDetailScreen(lemma: state.pathParameters['lemma']!),
      ),
    ];
