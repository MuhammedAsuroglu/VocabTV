// Herkese acik ve ortak adresler. Rol alanlarinin adresleri kendi routes_<rol>.dart dosyalarinda
// (StudentPaths, TeacherPaths...): paralel calisan ajanlar ayni dosyayi degistirmesin diye.

class Routes {
  Routes._();

  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  // Birden cok rolun actigi sayfalar (routes_common.dart).
  static const notifications = '/notifications';
  static const profile = '/profile';
  static const settings = '/settings';
  static const about = '/about';
  static const episodeNew = '/episodes/new';
  static String episode(String id) => '/episodes/$id';
  static String word(String lemma) => '/words/${Uri.encodeComponent(lemma)}';
}

const publicPaths = {Routes.login, Routes.register, Routes.forgotPassword};
