import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  // Use system default font stack; Inter will be picked up if available on the
  // device, otherwise a clean sans-serif fallback is used.
  static const String _fontFamily = 'Roboto'; // Material default, always available

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: _fontFamily,
      colorScheme: ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.primaryContainer,
        onPrimaryContainer: AppColors.onPrimaryContainer,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onSecondary,
        secondaryContainer: AppColors.secondaryContainer,
        onSecondaryContainer: AppColors.onSecondaryContainer,
        tertiary: AppColors.tertiary,
        onTertiary: AppColors.onTertiary,
        tertiaryContainer: AppColors.tertiaryContainer,
        onTertiaryContainer: AppColors.onTertiaryContainer,
        error: AppColors.error,
        onError: AppColors.onError,
        errorContainer: AppColors.errorContainer,
        onErrorContainer: AppColors.onErrorContainer,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        surfaceContainerHighest: AppColors.surfaceContainerHighest,
        outline: AppColors.outline,
        outlineVariant: AppColors.outlineVariant,
        inverseSurface: AppColors.inverseSurface,
        onInverseSurface: AppColors.inverseOnSurface,
        inversePrimary: AppColors.inversePrimary,
      ),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 48,
          height: 1.1,
          letterSpacing: -0.02 * 48,
          fontWeight: FontWeight.w800,
          color: AppColors.onSurface,
        ),
        headlineLarge: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 32,
          height: 1.2,
          letterSpacing: -0.01 * 32,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
        headlineMedium: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 24,
          height: 1.3,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
        bodyLarge: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 18,
          height: 1.6,
          fontWeight: FontWeight.w400,
          color: AppColors.onSurface,
        ),
        bodyMedium: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 16,
          height: 1.5,
          fontWeight: FontWeight.w400,
          color: AppColors.onSurface,
        ),
        labelLarge: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 14,
          height: 1.2,
          letterSpacing: 0.01 * 14,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
        labelSmall: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 12,
          height: 1.0,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
    );
  }

  // Custom typography helpers matching Tailwind names
  static TextStyle displayLg(BuildContext context) => Theme.of(context).textTheme.displayLarge!;
  static TextStyle headlineLg(BuildContext context) => Theme.of(context).textTheme.headlineLarge!;
  static TextStyle headlineMd(BuildContext context) => Theme.of(context).textTheme.headlineMedium!;
  static TextStyle bodyLg(BuildContext context) => Theme.of(context).textTheme.bodyLarge!;
  static TextStyle bodyMd(BuildContext context) => Theme.of(context).textTheme.bodyMedium!;
  static TextStyle labelMd(BuildContext context) => Theme.of(context).textTheme.labelLarge!;
  static TextStyle labelSm(BuildContext context) => Theme.of(context).textTheme.labelSmall!;
  
  static TextStyle headlineLgMobile(BuildContext context) => TextStyle(
    fontFamily: _fontFamily,
    fontSize: 28,
    height: 1.2,
    fontWeight: FontWeight.w700,
    color: Theme.of(context).colorScheme.onSurface,
  );
}
