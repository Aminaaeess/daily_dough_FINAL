import 'package:flutter/cupertino.dart';

// ============================================================
// COLORS
// ============================================================

class AppColors {
  static const yellow = Color(0xFFFFD84D);
  static const yellowLight = Color(0xFFFFF4BF);

  static const background = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFCF3),
    darkColor: Color(0xFF111111),
  );

  static const text = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF171717),
    darkColor: Color(0xFFF5F5F5),
  );

  static const secondary = Color.fromARGB(255, 35, 17, 17);

  static const white = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF1C1C1E),
  );

  static const gray = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFF3F3F3),
    darkColor: Color(0xFF2C2C2E),
  );

  static const grayDark = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE4E4E4),
    darkColor: Color(0xFF3A3A3C),
  );

  static const red = Color(0xFFFF5C5C);
}
