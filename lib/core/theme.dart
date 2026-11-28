import 'package:flutter/material.dart';

const kGreen = Color(0xFF0E9F6E);
const kGreenDark = Color(0xFF0B7A56);
const kSplashTop = Color(0xFF0B6B53);
const kSplashBottom = Color(0xFF084C3C);
const kRed = Color(0xFFE5484D);
const kFont = 'NotoSansArabic';

class AppColors extends ThemeExtension<AppColors> {
  final Color bg;
  final Color card;
  final Color border;
  final Color muted;
  final Color softGreen;
  final Color field;

  const AppColors({
    required this.bg,
    required this.card,
    required this.border,
    required this.muted,
    required this.softGreen,
    required this.field,
  });

  static const light = AppColors(
    bg: Color(0xFFF4F7F6),
    card: Colors.white,
    border: Color(0xFFE6ECEA),
    muted: Color(0xFF7B8794),
    softGreen: Color(0xFFE3F5EE),
    field: Colors.white,
  );

  static const dark = AppColors(
    bg: Color(0xFF0E1512),
    card: Color(0xFF17211D),
    border: Color(0xFF263530),
    muted: Color(0xFF93A19B),
    softGreen: Color(0xFF16342B),
    field: Color(0xFF1B2823),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) => this;
}

extension AppColorsX on BuildContext {
  AppColors get ac => Theme.of(this).extension<AppColors>()!;
  Color get textColor => Theme.of(this).colorScheme.onSurface;
}

ThemeData buildTheme(Brightness b) {
  final isDark = b == Brightness.dark;
  final ac = isDark ? AppColors.dark : AppColors.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: kGreen,
    brightness: b,
  ).copyWith(
    primary: kGreen,
    onPrimary: Colors.white,
    surface: ac.card,
    onSurface: isDark ? const Color(0xFFEAF2EE) : const Color(0xFF14201B),
    error: kRed,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    fontFamily: kFont,
    fontFamilyFallback: const ['NotoSans'],
    colorScheme: scheme,
    scaffoldBackgroundColor: ac.bg,
    extensions: [ac],
    appBarTheme: AppBarTheme(
      backgroundColor: ac.bg,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: kFont,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ac.field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: TextStyle(color: ac.muted.withValues(alpha: 0.7)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: ac.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: ac.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kGreen, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kRed, width: 1.5),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kGreen,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(50),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
            fontFamily: kFont, fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    dividerColor: ac.border,
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
