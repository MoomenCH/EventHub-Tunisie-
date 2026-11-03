import 'package:flutter/material.dart';

/// Design tokens extracted from the EventHub Tunisie mockups:
/// deep violet primary on a lavender canvas, 18-22px card radii.
class AppColors {
  const AppColors._();

  static const Color primary = Color(0xFF5A3CC4);
  static const Color primaryDark = Color(0xFF3F2A93);
  static const Color primarySoft = Color(0xFFEEE9FB);
  static const Color primarySofter = Color(0xFFF7F4FD);

  static const Color canvas = Color(0xFFF4F1FA);
  static const Color surface = Colors.white;
  static const Color ink = Color(0xFF1C1733);
  static const Color inkSoft = Color(0xFF6E6A82);
  static const Color inkFaint = Color(0xFF9C98AF);
  static const Color hairline = Color(0xFFE6E2F1);

  static const Color success = Color(0xFF149765);
  static const Color successSoft = Color(0xFFE2F5EC);
  static const Color warning = Color(0xFFC2790B);
  static const Color warningSoft = Color(0xFFFDF1DC);
  static const Color danger = Color(0xFFD2384A);
  static const Color dangerSoft = Color(0xFFFBE7E9);
  static const Color info = Color(0xFF2C6FD1);
  static const Color infoSoft = Color(0xFFE4EEFB);

  static const Color gold = Color(0xFFF5A623);
}

class AppRadius {
  const AppRadius._();
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

class AppShadows {
  const AppShadows._();

  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x143F2A93), blurRadius: 22, offset: Offset(0, 6)),
  ];
  static const List<BoxShadow> floating = [
    BoxShadow(color: Color(0x2E3F2A93), blurRadius: 26, offset: Offset(0, 10)),
  ];
}

/// Category / status accent colours used by badges and hero gradients.
class AppPalette {
  const AppPalette._();

  static const Map<String, List<Color>> heroes = {
    'culturel': [Color(0xFF3B2A7A), Color(0xFF7B4FC9), Color(0xFFD98BC0)],
    'sportif': [Color(0xFF0F5132), Color(0xFF2E8B57), Color(0xFF7FD1A0)],
    'divertissement': [Color(0xFF6B2D5B), Color(0xFFB4457A), Color(0xFFE89A6B)],
    'traditionnel': [Color(0xFF7A4A17), Color(0xFFC08B3E), Color(0xFFEBC98A)],
    'plein air': [Color(0xFF14566B), Color(0xFF2E8FA8), Color(0xFF8FD6E8)],
  };

  static List<Color> heroFor(String key) =>
      heroes[key] ?? heroes['culturel']!;
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    surface: AppColors.surface,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.canvas,
    fontFamily: 'Roboto',
    splashFactory: InkSparkle.splashFactory,
  );

  return base.copyWith(
    textTheme: base.textTheme
        .apply(
          bodyColor: AppColors.ink,
          displayColor: AppColors.ink,
        )
        .copyWith(
          headlineMedium: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.ink,
          ),
          titleLarge: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
            color: AppColors.ink,
          ),
          titleMedium: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          bodyMedium: const TextStyle(fontSize: 13.5, color: AppColors.ink),
          bodySmall: TextStyle(
            fontSize: 12,
            color: AppColors.inkSoft,
            height: 1.45,
          ),
          labelLarge: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
      ),
      iconTheme: IconThemeData(color: AppColors.ink),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.primarySofter,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      hintStyle: const TextStyle(color: AppColors.inkFaint, fontSize: 13.5),
      labelStyle: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
      prefixIconColor: AppColors.inkFaint,
      suffixIconColor: AppColors.inkFaint,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.6),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.primarySofter,
      selectedColor: AppColors.primary,
      side: const BorderSide(color: AppColors.hairline),
      labelStyle: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      secondaryLabelStyle: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.hairline,
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
    ),
  );
}
