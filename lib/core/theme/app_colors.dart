import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color backgroundDeep = Color(0xFF0B0B12);
  static const Color backgroundSurface = Color(0xFF12121E);
  static const Color glassFill = Color(0x1AFFFFFF);
  static const Color glassBorder = Color(0x33FFFFFF);
  static const Color glassHighlight = Color(0x0DFFFFFF);

  static const Color neonPurple = Color(0xFF9D4EDD);
  static const Color neonCyan = Color(0xFF00F5D4);
  static const Color neonMagenta = Color(0xFFFF006E);

  static const Color textPrimary = Color(0xFFF5F5FA);
  static const Color textSecondary = Color(0xB3F5F5FA);
  static const Color textMuted = Color(0x66F5F5FA);

  static const LinearGradient neonAccent = LinearGradient(
    colors: [neonPurple, neonCyan, neonMagenta],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient placeholderGradient = LinearGradient(
    colors: [neonPurple, neonMagenta],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
