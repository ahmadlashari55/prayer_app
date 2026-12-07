import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF0B6E4F);
  static const dark = Color(0xFF053B2A);
  static const gold = Color(0xFFC9A227);
  static const bg = Color(0xFFF3F6F4);
  static const ink = Color(0xFF12211B);
  static const muted = Color(0xFF6B7A73);
  
  // Dark mode specific colors
  static const darkBg = Color(0xFF121614);
  static const darkCard = Color(0xFF1E2622);
}

BoxDecoration cardDecoration(BuildContext context, {Color? color, Color? border}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    color: color ?? (isDark ? AppColors.darkCard : Colors.white),
    borderRadius: BorderRadius.circular(18),
    border: border == null ? null : Border.all(color: border, width: 1.5),
    boxShadow: [
      BoxShadow(
        color: isDark ? Colors.black26 : const Color(0x0F000000), 
        blurRadius: 12, 
        offset: const Offset(0, 4)
      ),
    ],
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary)
      .copyWith(primary: AppColors.primary, secondary: AppColors.gold);
  return _baseTheme(scheme, AppColors.bg);
}

ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary, 
    brightness: Brightness.dark
  ).copyWith(primary: AppColors.primary, secondary: AppColors.gold);
  return _baseTheme(scheme, AppColors.darkBg);
}

ThemeData _baseTheme(ColorScheme scheme, Color bgColor) {
  final isDark = scheme.brightness == Brightness.dark;
  OutlineInputBorder border([Color c = Colors.transparent, double w = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );
      
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: bgColor,
    cardColor: isDark ? AppColors.darkCard : Colors.white,
    appBarTheme: AppBarTheme(
      backgroundColor: bgColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: isDark ? Colors.white : AppColors.ink,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isDark ? AppColors.darkCard : Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.primary.withAlpha(40),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? AppColors.darkCard : const Color(0xFFF1F5F3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(),
      enabledBorder: border(),
      focusedBorder: border(AppColors.primary, 1.5),
      errorBorder: border(Colors.red.shade300),
      focusedErrorBorder: border(Colors.red.shade400, 1.5),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
  );
}