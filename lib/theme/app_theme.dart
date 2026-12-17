import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Light / dark glass theme built on top of [AppColors].
///
/// Colors are getters that follow [AppTheme.dark]; the app rebuilds when the
/// mode changes (see DailyDoughApp in main.dart).
class AppTheme {
  static bool dark = false;

  // Always the same in both modes.
  static const yellow = AppColors.yellow;
  static const red = AppColors.red;

  /// Text and icons placed ON yellow: always near-black.
  static const onAccent = Color(0xFF171717);

  static Color get ink => dark ? const Color(0xFFF5F5F5) : const Color(0xFF171717);
  static Color get cream => dark ? const Color(0xFF111111) : const Color(0xFFFFFCF3);
  static Color get surface => dark ? const Color(0xFF1C1C1E) : Colors.white;
  static Color get muted => dark ? const Color(0xFFA1A1A6) : const Color(0xFF6B6B6B);
  static Color get soft => dark ? const Color(0xFFC7C7CC) : const Color(0xFF3A3A3A);
  static Color get grayLight => dark ? const Color(0xFF2C2C2E) : const Color(0xFFF3F3F3);
  static Color get grayDark => dark ? const Color(0xFF3A3A3C) : const Color(0xFFE4E4E4);
  static Color get yellowLight => dark ? const Color(0xFF3A331C) : AppColors.yellowLight;
  static Color get pinkLight => dark ? const Color(0xFF3D2426) : const Color(0xFFFFE1E1);

  /// Dark blocks (black cards/buttons): stay dark in both modes.
  static Color get contrastBg => dark ? const Color(0xFF2C2C2E) : const Color(0xFF171717);
  static const contrastFg = Color(0xFFF5F5F5);

  static Color get glassFill => dark ? Colors.white.withValues(alpha: .07) : Colors.white.withValues(alpha: .62);
  static Color get glassBorder => dark ? Colors.white.withValues(alpha: .12) : Colors.white.withValues(alpha: .95);
  static Color get shadow => dark ? Colors.black.withValues(alpha: .35) : const Color(0xFF171717).withValues(alpha: .07);
  static double get glow => dark ? .28 : .5;

  static ThemeData data() {
    final base = ThemeData(useMaterial3: true, brightness: dark ? Brightness.dark : Brightness.light);
    return base.copyWith(
      scaffoldBackgroundColor: cream,
      colorScheme: base.colorScheme.copyWith(
        primary: ink,
        onPrimary: cream,
        secondary: yellow,
        onSecondary: onAccent,
        surface: cream,
        onSurface: ink,
      ),
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      iconTheme: IconThemeData(color: ink),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFF2C2C2E) : const Color(0xFF171717),
        contentTextStyle: const TextStyle(color: Color(0xFFF5F5F5), fontWeight: FontWeight.w600),
      ),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: cream, showDragHandle: true),
      dialogTheme: DialogThemeData(backgroundColor: dark ? const Color(0xFF1C1C1E) : cream),
      popupMenuTheme: PopupMenuThemeData(color: dark ? const Color(0xFF2C2C2E) : cream),
    );
  }
}

/// The type scale used on every screen.
class Txt {
  static TextStyle get h1 => TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.5, height: 1.2, color: AppTheme.ink);
  static TextStyle get h1Detail => TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6, height: 1.15, color: AppTheme.ink);
  static TextStyle get navTitle => TextStyle(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.2, color: AppTheme.ink);
  static TextStyle get h2 => TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: AppTheme.ink);
  static TextStyle get cardTitle => TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.ink);
  static TextStyle get item => TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.ink);
  static TextStyle get body => TextStyle(fontSize: 15, fontWeight: FontWeight.w500, height: 1.5, color: AppTheme.ink);
  static TextStyle get sub => TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.muted);
  static TextStyle get label => TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.ink);
  static TextStyle get num => TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: AppTheme.ink);
  static TextStyle get big => TextStyle(fontSize: 44, fontWeight: FontWeight.w700, letterSpacing: -1, height: 1.1, color: AppTheme.ink);
}
