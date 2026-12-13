import 'package:flutter/material.dart';

import 'tokens.dart';

class AppTheme {
  AppTheme._();

  /// Bundled Plus Jakarta Sans (assets/fonts) so the app is correct offline.
  static const fontFamily = 'PlusJakartaSans';

  static ThemeData light() => _build(ZPalette.light, Brightness.light);
  static ThemeData dark() => _build(ZPalette.dark, Brightness.dark);

  static ThemeData _build(ZPalette p, Brightness b) {
    final base = ThemeData(brightness: b, useMaterial3: true);
    final text = base.textTheme.apply(
      fontFamily: fontFamily,
      bodyColor: p.text,
      displayColor: p.text,
    );
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZRadius.input),
          borderSide: BorderSide(color: c, width: w),
        );
    return base.copyWith(
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      textTheme: text,
      primaryTextTheme: text,
      extensions: [p],
      colorScheme: ColorScheme(
        brightness: b,
        primary: ZColors.red,
        onPrimary: Colors.white,
        secondary: p.accent,
        onSecondary: Colors.white,
        error: p.danger,
        onError: Colors.white,
        surface: p.surface,
        onSurface: p.text,
        outline: p.line,
        outlineVariant: p.line,
        surfaceContainerHighest: p.bg,
      ),
      dividerColor: p.line,
      dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: p.text),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ZRadius.card),
          side: BorderSide(color: p.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: TextStyle(color: p.textMuted, fontWeight: FontWeight.w500),
        border: border(p.line),
        enabledBorder: border(p.line),
        focusedBorder: border(ZColors.red, 1.5),
        errorBorder: border(p.danger),
        focusedErrorBorder: border(p.danger, 1.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ZColors.red,
          foregroundColor: Colors.white,
          disabledBackgroundColor: ZColors.red.withValues(alpha: .35),
          disabledForegroundColor: Colors.white70,
          minimumSize: const Size.fromHeight(ZLayout.buttonHeight),
          elevation: 0,
          textStyle:
              const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(ZRadius.button)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          minimumSize: const Size.fromHeight(ZLayout.buttonHeight),
          side: BorderSide(color: p.line),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(ZRadius.button)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          minimumSize: const Size(ZLayout.minTouch, ZLayout.minTouch),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBackgroundColor: p.surface,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(ZRadius.sheet)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZRadius.card)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ZColors.navy2,
        contentTextStyle: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZRadius.input)),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? ZColors.red : Colors.transparent),
        side: BorderSide(color: p.textMuted, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? ZColors.red : p.line),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: ZColors.red),
    );
  }
}
