import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../accessibility/accessibility_settings.dart';
import 'app_tokens.dart';

class AppTheme {
  AppTheme._();

  static ThemeData fromSettings(AccessibilitySettings settings) {
    final palette = settings.highContrast
        ? AppPalette.highContrast
        : AppPalette.normal;

    final baseText = _bodyTextTheme();
    final display = _displayTextTheme();

    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: palette.accent,
      onPrimary: palette.onAccent,
      secondary: palette.focus,
      onSecondary: palette.ink,
      error: const Color(0xFFB00020),
      onError: Colors.white,
      surface: palette.surface,
      onSurface: palette.ink,
    );

    final titleStyle = display.titleLarge?.copyWith(
      color: palette.ink,
      fontWeight: FontWeight.w700,
      fontSize: 20,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.backgroundBottom,
      dividerColor: palette.border,
      disabledColor: palette.disabled,
      focusColor: palette.focus,
      textTheme: baseText.copyWith(
        displayLarge: display.displayLarge?.copyWith(
          color: palette.ink,
          fontWeight: FontWeight.w700,
        ),
        headlineLarge: display.headlineLarge?.copyWith(
          color: palette.ink,
          fontWeight: FontWeight.w700,
          height: 1.15,
          fontSize: 34,
        ),
        headlineMedium: display.headlineMedium?.copyWith(
          color: palette.ink,
          fontWeight: FontWeight.w700,
          fontSize: 28,
        ),
        titleLarge: display.titleLarge?.copyWith(
          color: palette.ink,
          fontWeight: FontWeight.w700,
          fontSize: 22,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          color: palette.ink,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          color: palette.muted,
          fontSize: 18,
          height: 1.45,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          color: palette.muted,
          fontSize: 16,
          height: 1.4,
        ),
        labelLarge: baseText.labelLarge?.copyWith(
          color: palette.ink,
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.surface,
        foregroundColor: palette.ink,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: titleStyle,
        iconTheme: IconThemeData(color: palette.ink, size: 28),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          side: BorderSide(
            color: palette.border,
            width: palette.cardBorderWidth,
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: AppSpacing.minTapTarget,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          backgroundColor: palette.accent,
          foregroundColor: palette.onAccent,
          disabledBackgroundColor: palette.disabled,
          disabledForegroundColor: palette.onAccent,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: AppSpacing.minTapTarget,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          foregroundColor: palette.ink,
          side: BorderSide(
            color: palette.ink,
            width: settings.highContrast ? 3 : 2,
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onAccent;
          }
          return palette.surface;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.accent;
          }
          return palette.surfaceMuted;
        }),
        trackOutlineColor: WidgetStatePropertyAll(palette.border),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.ink,
        contentTextStyle: TextStyle(color: palette.onAccent, fontSize: 16),
        behavior: SnackBarBehavior.floating,
      ),
      extensions: <ThemeExtension<dynamic>>[
        AppThemeExtra(palette: palette),
      ],
    );
  }

  static TextTheme _bodyTextTheme() {
    if (!GoogleFonts.config.allowRuntimeFetching) {
      return Typography.material2021(platform: TargetPlatform.android).black;
    }
    return GoogleFonts.sourceSans3TextTheme();
  }

  static TextTheme _displayTextTheme() {
    if (!GoogleFonts.config.allowRuntimeFetching) {
      return Typography.material2021(platform: TargetPlatform.android).black;
    }
    return GoogleFonts.frauncesTextTheme();
  }
}

/// Extensión para acceder a la paleta desde cualquier widget.
class AppThemeExtra extends ThemeExtension<AppThemeExtra> {
  const AppThemeExtra({required this.palette});

  final AppPalette palette;

  @override
  AppThemeExtra copyWith({AppPalette? palette}) {
    return AppThemeExtra(palette: palette ?? this.palette);
  }

  @override
  AppThemeExtra lerp(ThemeExtension<AppThemeExtra>? other, double t) {
    if (other is! AppThemeExtra) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppThemeContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppThemeExtra>()?.palette ?? AppPalette.normal;
}
