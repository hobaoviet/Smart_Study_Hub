import 'package:flutter/material.dart';

/// Design tokens extracted from Picture/04_home_dashboard & Picture/08_learning_flow.
/// Uses system Unicode-capable sans-serif font (offline-first, no runtime CDN download).
class LingoKitColors {
  const LingoKitColors._();

  static const Color primary = Color(0xFF004AC6);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFF2563EB);
  static const Color onPrimaryContainer = Color(0xFFEEEFFF);

  static const Color secondary = Color(0xFF006A61);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFF86F2E4);
  static const Color onSecondaryContainer = Color(0xFF006F66);

  static const Color tertiary = Color(0xFF784B00);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color tertiaryContainer = Color(0xFFFFEEDE);
  static const Color onTertiaryContainer = Color(0xFF653E00);

  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);

  static const Color surface = Color(0xFFF7FAFD);
  static const Color mapSky = Color(0xFFF0F7FF);
  static const Color mapGround = Color(0xFFF8FAFC);
  static const Color surfaceLowest = Color(0xFFFFFFFF);
  static const Color surfaceLow = Color(0xFFF1F4F7);
  static const Color surfaceContainer = Color(0xFFEBEEF1);
  static const Color surfaceHigh = Color(0xFFE5E8EB);
  static const Color surfaceHighest = Color(0xFFE0E3E6);
  static const Color surfaceVariant = Color(0xFFDFE1F4);
  static const Color onSurface = Color(0xFF181C1E);
  static const Color onSurfaceVariant = Color(0xFF434655);
  static const Color outline = Color(0xFF737686);
  static const Color outlineVariant = Color(0xFFC3C6D7);

  static const Color accent = Color(0xFFF59E0B);
  static const Color success = Color(0xFF16A34A);
  static const Color nodeEmerald = Color(0xFF10B981);
  static const Color nodeNavyLip = Color(0xFF00328F);
  static const Color pathLocked = Color(0xFFE2E8F0);
  static const Color goldSurface = Color(0xFFFFFBEB);
  static const Color goldBorder = Color(0xFFFDE68A);
  static const Color tftDark = Color(0xFF0F172A);
  static const Color tftBlue = Color(0xFF1E3A8A);
  static const Color heatmap4 = Color(0xFF0E7C4D);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[primary, primaryContainer],
  );

  static const LinearGradient pageGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[mapSky, mapGround],
  );
}

class LingoKitTheme {
  const LingoKitTheme._();

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: LingoKitColors.primary,
      onPrimary: LingoKitColors.onPrimary,
      primaryContainer: LingoKitColors.surfaceVariant,
      onPrimaryContainer: LingoKitColors.primary,
      secondary: LingoKitColors.secondary,
      onSecondary: LingoKitColors.onSecondary,
      secondaryContainer: LingoKitColors.secondaryContainer,
      onSecondaryContainer: LingoKitColors.onSecondaryContainer,
      tertiary: LingoKitColors.tertiary,
      onTertiary: LingoKitColors.onTertiary,
      tertiaryContainer: LingoKitColors.tertiaryContainer,
      onTertiaryContainer: LingoKitColors.onTertiaryContainer,
      error: LingoKitColors.error,
      onError: LingoKitColors.onError,
      errorContainer: LingoKitColors.errorContainer,
      onErrorContainer: LingoKitColors.onErrorContainer,
      surface: LingoKitColors.surface,
      onSurface: LingoKitColors.onSurface,
      surfaceContainerLowest: LingoKitColors.surfaceLowest,
      surfaceContainerLow: LingoKitColors.surfaceLow,
      surfaceContainer: LingoKitColors.surfaceContainer,
      surfaceContainerHigh: LingoKitColors.surfaceHigh,
      surfaceContainerHighest: LingoKitColors.surfaceHighest,
      onSurfaceVariant: LingoKitColors.onSurfaceVariant,
      outline: LingoKitColors.outline,
      outlineVariant: LingoKitColors.outlineVariant,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: LingoKitColors.surface,
      appBarTheme: const AppBarTheme(
        backgroundColor: LingoKitColors.surfaceLowest,
        foregroundColor: LingoKitColors.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardTheme(
        color: LingoKitColors.surfaceLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: LingoKitColors.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: LingoKitColors.primary,
          foregroundColor: LingoKitColors.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LingoKitColors.primary,
          side: const BorderSide(color: LingoKitColors.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: const BorderSide(color: LingoKitColors.outlineVariant),
      ),
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontSize: 28,
          height: 1.2,
          letterSpacing: -0.25,
          fontWeight: FontWeight.w700,
          color: LingoKitColors.onSurface,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          height: 1.25,
          letterSpacing: -0.2,
          fontWeight: FontWeight.w700,
          color: LingoKitColors.onSurface,
        ),
        headlineSmall: TextStyle(
          fontSize: 20,
          height: 1.3,
          letterSpacing: -0.1,
          fontWeight: FontWeight.w600,
          color: LingoKitColors.onSurface,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          height: 1.35,
          fontWeight: FontWeight.w600,
          color: LingoKitColors.onSurface,
        ),
        titleSmall: TextStyle(
          fontSize: 14,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: LingoKitColors.onSurface,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          height: 1.5,
          color: LingoKitColors.onSurface,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.45,
          color: LingoKitColors.onSurface,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          height: 1.35,
          color: LingoKitColors.onSurfaceVariant,
        ),
        labelLarge: TextStyle(
          fontSize: 13,
          height: 1.35,
          fontWeight: FontWeight.w600,
          color: LingoKitColors.onSurface,
        ),
        labelSmall: TextStyle(
          fontSize: 12,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: LingoKitColors.onSurfaceVariant,
        ),
      ),
    );
  }
}
