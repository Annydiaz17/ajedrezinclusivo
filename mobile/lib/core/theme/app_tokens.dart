import 'package:flutter/material.dart';

/// Paleta de colores centralizada (tema normal y alto contraste).
class AppPalette {
  const AppPalette({
    required this.ink,
    required this.muted,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.accent,
    required this.onAccent,
    required this.focus,
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.selectedBorder,
    required this.disabled,
    required this.cardBorderWidth,
  });

  final Color ink;
  final Color muted;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color accent;
  final Color onAccent;
  final Color focus;
  final Color backgroundTop;
  final Color backgroundBottom;
  final Color selectedBorder;
  final Color disabled;
  final double cardBorderWidth;

  /// Tema normal. El acento de identidad es azul marino `#2F2C79`.
  static const AppPalette normal = AppPalette(
    ink: Color(0xFF10241A),
    muted: Color(0xFF3A5246),
    surface: Color(0xFFF4FAF5),
    surfaceMuted: Color(0xFFD7E6DB),
    border: Color(0xFF9BB5A4),
    accent: Color(0xFF2F2C79),
    onAccent: Color(0xFFFFFFFF),
    focus: Color(0xFFC9A227),
    backgroundTop: Color(0xFFEEF5F0),
    backgroundBottom: Color(0xFFE8F0EA),
    selectedBorder: Color(0xFF2F2C79),
    disabled: Color(0xFF8A9A90),
    cardBorderWidth: 1.5,
  );

  /// Alto contraste: fondo claro puro, texto casi negro, acento muy marcado.
  static const AppPalette highContrast = AppPalette(
    ink: Color(0xFF000000),
    muted: Color(0xFF1A1A1A),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF0F0F0),
    border: Color(0xFF000000),
    accent: Color(0xFF000000),
    onAccent: Color(0xFFFFFFFF),
    focus: Color(0xFF000000),
    backgroundTop: Color(0xFFFFFFFF),
    backgroundBottom: Color(0xFFFFFFFF),
    selectedBorder: Color(0xFF000000),
    disabled: Color(0xFF666666),
    cardBorderWidth: 3,
  );
}

/// Espaciados y radios reutilizables.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const double pageHorizontal = 20;
  static const double pageVertical = 24;
  static const double maxContentWidth = 720;

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;

  static const Size minTapTarget = Size(48, 52);
}
