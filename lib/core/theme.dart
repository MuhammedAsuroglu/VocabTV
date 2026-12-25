import 'package:flutter/material.dart';

// Tasarim kimligi 'Altyazi' (docs/05): gece mavisi + altyazi sarisi. Degrade, golge, parilti YOK;
// yayindaki VocabTV ile ayni gorunsun diye renkler burada tek yerde.
class AppColors {
  static const night = Color(0xFF13283D);
  static const subtitle = Color(0xFFFFD23F);
  static const paper = Color(0xFFF5F3EE);
  static const darkBg = Color(0xFF0C1A28);
  static const darkSurface = Color(0xFF16304A);
  static const error = Color(0xFFC0392B);
  static const muted = Color(0xFF5C6B7A);
}

// CEFR seviye rozetleri sabit tablodan gelir (rastgele renk yok).
const Map<String, Color> cefrColors = {
  'A1': Color(0xFF2E7D32),
  'A2': Color(0xFF558B2F),
  'B1': Color(0xFF1565C0),
  'B2': Color(0xFF283593),
  'C1': Color(0xFF6A1B9A),
  'C2': Color(0xFF8E2430),
  'UNKNOWN': Color(0xFF5C6B7A),
};

const double kMaxContentWidth = 560;

/// Liste/izgara ekranlarinda genis ekran siniri (PageBody wide: true).
const double kMaxWideContentWidth = 1100;

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: dark ? AppColors.subtitle : AppColors.night,
    onPrimary: dark ? AppColors.night : Colors.white,
    secondary: AppColors.subtitle,
    onSecondary: AppColors.night,
    error: AppColors.error,
    onError: Colors.white,
    surface: dark ? AppColors.darkSurface : Colors.white,
    onSurface: dark ? const Color(0xFFECEFF3) : AppColors.night,
  );
  final inputRadius = BorderRadius.circular(10);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? AppColors.darkBg : AppColors.paper,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.night,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: dark ? const Color(0xFF24435F) : const Color(0xFFE2DED4)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.subtitle,
        foregroundColor: AppColors.night,
        minimumSize: const Size.fromHeight(48),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: inputRadius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: inputRadius),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? AppColors.darkSurface : Colors.white,
      border: OutlineInputBorder(borderRadius: inputRadius),
    ),
    // Secili sekme altyazi sarisi (docs/05); golge yok.
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      backgroundColor: scheme.surface,
      indicatorColor: AppColors.subtitle,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? AppColors.night : scheme.onSurface),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      elevation: 0,
      backgroundColor: scheme.surface,
      indicatorColor: AppColors.subtitle,
      selectedIconTheme: const IconThemeData(color: AppColors.night),
      unselectedIconTheme: IconThemeData(color: scheme.onSurface),
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontSize: 16),
    ),
  );
}
