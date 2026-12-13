import 'package:flutter/material.dart';

class ZervGoColors {
  ZervGoColors._();

  static const Color navy = Color(0xFF072048);
  static const Color navy2 = Color(0xFF0E2E66);
  static const Color red = Color(0xFFE8212A);
  static const Color redOnDark = Color(0xFFFF5058);

  static const Color bgLight = Color(0xFFF4F6FB);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color lineLight = Color(0xFFE3E8F2);

  static const Color bgNight = Color(0xFF060B17);
  static const Color bgDark = Color(0xFF0A1224);
  static const Color surfaceDark = Color(0xFF111C33);
  static const Color lineDark = Color(0xFF1E2B47);

  static const Color successLight = Color(0xFF12A150);
  static const Color successDark = Color(0xFF3DDC84);
  static const Color warning = Color(0xFFF5A524);
  static const Color infoLight = Color(0xFF2563EB);
  static const Color infoDark = Color(0xFF60A5FA);

  static const Color textMuted = Color(0xFF7D8CA3);
  static const Color textSecondaryLight = Color(0xFF52627A);
  static const Color textSecondaryDark = Color(0xFFA8B5CB);
}

class ZervGoSpacing {
  ZervGoSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  static const double cardRadius = 18;
  static const double inputRadius = 12;
  static const double chipRadius = 30;
  static const double avatarRadius = 16;
  static const double bottomSheetRadius = 26;
}

class ZervGoTheme {
  ZervGoTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? ZervGoColors.bgDark : ZervGoColors.bgLight;
    final surface = isDark ? ZervGoColors.surfaceDark : ZervGoColors.surfaceLight;
    final line = isDark ? ZervGoColors.lineDark : ZervGoColors.lineLight;
    final textPrimary = isDark ? ZervGoColors.bgLight : ZervGoColors.navy;
    final textSecondary = isDark ? ZervGoColors.textSecondaryDark : ZervGoColors.textSecondaryLight;
    final primaryAccent = isDark ? ZervGoColors.redOnDark : ZervGoColors.red;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: ZervGoColors.red,
        onPrimary: Colors.white,
        secondary: ZervGoColors.navy2,
        onSecondary: Colors.white,
        error: primaryAccent,
        onError: Colors.white,
        surface: surface,
        onSurface: textPrimary,
        outline: line,
      ),
      dividerColor: line,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ZervGoSpacing.cardRadius),
          side: BorderSide(color: line, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZervGoSpacing.inputRadius),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZervGoSpacing.inputRadius),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZervGoSpacing.inputRadius),
          borderSide: const BorderSide(color: ZervGoColors.red, width: 1.5),
        ),
        hintStyle: const TextStyle(color: ZervGoColors.textMuted, fontSize: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ZervGoColors.red,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          elevation: 0,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZervGoSpacing.inputRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: line),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZervGoSpacing.inputRadius),
          ),
        ),
      ),
      textTheme: TextTheme(
        displaySmall: TextStyle(color: textPrimary, fontSize: 28, fontWeight: FontWeight.w800),
        headlineMedium: TextStyle(color: textPrimary, fontSize: 24, fontWeight: FontWeight.w800),
        titleLarge: TextStyle(color: textPrimary, fontSize: 18, fontWeight: FontWeight.w800),
        titleMedium: TextStyle(color: textPrimary, fontSize: 15, fontWeight: FontWeight.w700),
        bodyMedium: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w500),
        bodySmall: TextStyle(color: textSecondary, fontSize: 12.5, fontWeight: FontWeight.w500),
      ),
    );
  }
}
