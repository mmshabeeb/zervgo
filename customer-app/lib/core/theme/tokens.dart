import 'package:flutter/material.dart';

/// Design tokens — mirror of `contracts/tokens.json` (shared with the Admin panel
/// and the Partner app). Never hard-code colours/spacing in widgets; use these.
class ZColors {
  ZColors._();
  // Brand
  static const navy = Color(0xFF072048);
  static const navy2 = Color(0xFF0E2E66);
  static const red = Color(0xFFE8212A);
  static const redOnDark = Color(0xFFFF5058);

  // Light
  static const lightBg = Color(0xFFF4F6FB);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightLine = Color(0xFFE3E8F2);
  static const lightTextPrimary = Color(0xFF072048);
  static const lightTextSecondary = Color(0xFF52627A);
  static const lightTextMuted = Color(0xFF7D8CA3);

  // Dark
  static const bgNight = Color(0xFF060B17);
  static const darkBg = Color(0xFF0A1224);
  static const darkSurface = Color(0xFF111C33);
  static const darkLine = Color(0xFF1E2B47);
  static const darkTextPrimary = Color(0xFFF4F6FB);
  static const darkTextSecondary = Color(0xFFA8B5CB);
  static const darkTextMuted = Color(0xFF7D8CA3);

  // Semantic
  static const successLight = Color(0xFF12A150);
  static const successDark = Color(0xFF3DDC84);
  static const warning = Color(0xFFF5A524);
  static const infoLight = Color(0xFF2563EB);
  static const infoDark = Color(0xFF60A5FA);
}

class ZSpace {
  ZSpace._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double screenPad = 16;
}

class ZRadius {
  ZRadius._();
  static const double card = 18;
  static const double input = 12;
  static const double button = 12;
  static const double chip = 30;
  static const double avatarSm = 14;
  static const double avatarLg = 24;
  static const double sheet = 26;
}

class ZLayout {
  ZLayout._();
  static const double minTouch = 44;
  static const double buttonHeight = 50;
  static const double iconStroke = 1.8;
}

/// Theme-aware colour set, resolved from [BuildContext] via `context.z`.
@immutable
class ZPalette extends ThemeExtension<ZPalette> {
  const ZPalette({
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.line,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.brand,
    required this.accent,
    required this.success,
    required this.info,
    required this.warning,
    required this.danger,
    required this.heroStart,
    required this.heroEnd,
  });

  final bool isDark;
  final Color bg;
  final Color surface;
  final Color line;
  final Color text;
  final Color textSecondary;
  final Color textMuted;
  final Color brand; // navy (light) / white-ish (dark) for brand text
  final Color accent; // red / red-on-dark for text & icons
  final Color success;
  final Color info;
  final Color warning;
  final Color danger;
  final Color heroStart;
  final Color heroEnd;

  static const light = ZPalette(
    isDark: false,
    bg: ZColors.lightBg,
    surface: ZColors.lightSurface,
    line: ZColors.lightLine,
    text: ZColors.lightTextPrimary,
    textSecondary: ZColors.lightTextSecondary,
    textMuted: ZColors.lightTextMuted,
    brand: ZColors.navy,
    accent: ZColors.red,
    success: ZColors.successLight,
    info: ZColors.infoLight,
    warning: ZColors.warning,
    danger: ZColors.red,
    heroStart: ZColors.navy,
    heroEnd: ZColors.navy2,
  );

  static const dark = ZPalette(
    isDark: true,
    bg: ZColors.darkBg,
    surface: ZColors.darkSurface,
    line: ZColors.darkLine,
    text: ZColors.darkTextPrimary,
    textSecondary: ZColors.darkTextSecondary,
    textMuted: ZColors.darkTextMuted,
    brand: ZColors.darkTextPrimary,
    accent: ZColors.redOnDark,
    success: ZColors.successDark,
    info: ZColors.infoDark,
    warning: ZColors.warning,
    danger: ZColors.redOnDark,
    heroStart: ZColors.darkBg,
    heroEnd: ZColors.navy,
  );

  @override
  ZPalette copyWith() => this;

  @override
  ZPalette lerp(ThemeExtension<ZPalette>? other, double t) =>
      t < 0.5 ? this : (other as ZPalette? ?? this);
}

extension ZContext on BuildContext {
  ZPalette get z => Theme.of(this).extension<ZPalette>()!;
}
