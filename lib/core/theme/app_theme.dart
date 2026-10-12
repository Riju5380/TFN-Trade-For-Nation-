import 'package:flutter/material.dart';

/// Centralized design tokens and [ThemeData] for the TFN app, sourced from
/// the Stitch "Modern Equity Interface" mockups:
/// - Light = "Emerald Graphite" palette
/// - Dark = "Obsidian Emerald" palette
///
/// Kept as a single file (rather than scattering `Color(0x..)` literals
/// through screens) so every widget that reads `Theme.of(context)` picks up
/// the mockup's colors/type/shape automatically.
class AppTheme {
  AppTheme._();

  // Shape tokens (both palettes use the same radius scale, per their
  // Stitch design "Shapes" specs).
  static const double radiusSm = 2;
  static const double radiusDefault = 4;
  static const double radiusMd = 6;
  static const double radiusLg = 8;
  static const double radiusXl = 12;
  static const double radiusFull = 999;

  static const String _headlineFontLight = 'HankenGrotesk';
  static const String _bodyFontLight = 'Inter';
  static const String _headlineFontDark = 'Geist';
  static const String _bodyFontDark = 'Geist';
  static const String _monoFont = 'JetBrainsMono';

  /// How much of the background tone bleeds into the light theme's card
  /// color — just enough for cards to read as "a hint off-white" rather
  /// than flat pure white, per Srijit's ask.
  static const double _lightCardTintAmount = 0.12;

  /// "Emerald Graphite" — light theme.
  ///
  /// The scaffold background sits one step darker than the card fill
  /// (`surfaceContainerLow` vs a near-white tint of it) rather than sharing
  /// `colorScheme.surface` with cards like the dark theme does — this gives
  /// cards a visible fill-color lift off the background (not just shadow),
  /// which the flat original design didn't have.
  static ThemeData get light => _buildTheme(
        colorScheme: _lightColorScheme,
        headlineFont: _headlineFontLight,
        bodyFont: _bodyFontLight,
        cardElevation: 1,
        cardHasBorder: false,
        scaffoldBackgroundColor: _lightColorScheme.surfaceContainerLow,
        cardColor: Color.lerp(
          _lightColorScheme.surfaceContainerLowest,
          _lightColorScheme.surfaceContainerLow,
          _lightCardTintAmount,
        )!,
        navigationBarBackgroundColor: _lightColorScheme.surface,
      );

  /// "Obsidian Emerald" — dark theme.
  ///
  /// Cards and the bottom nav bar both use `surfaceContainerLow` — a touch
  /// lighter than the plain `surface` background, per Srijit's ask — rather
  /// than sharing the background's exact color the way they did before.
  /// Kept the existing `cardHasBorder: true` outline on top of that; the
  /// two together read more clearly as "raised" than either alone did.
  static ThemeData get dark => _buildTheme(
        colorScheme: _darkColorScheme,
        headlineFont: _headlineFontDark,
        bodyFont: _bodyFontDark,
        cardElevation: 0,
        cardHasBorder: true,
        scaffoldBackgroundColor: _darkColorScheme.surface,
        cardColor: _darkColorScheme.surfaceContainerLow,
        navigationBarBackgroundColor: _darkColorScheme.surfaceContainerLow,
      );

  static const _lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF006948),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF00855D),
    onPrimaryContainer: Color(0xFFF5FFF7),
    secondary: Color(0xFF545F73),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFD5E0F8),
    onSecondaryContainer: Color(0xFF586377),
    tertiary: Color(0xFF595C5E),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFF727577),
    onTertiaryContainer: Color(0xFFFBFDFF),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    surface: Color(0xFFF8F9FF),
    onSurface: Color(0xFF0B1C30),
    onSurfaceVariant: Color(0xFF3D4A42),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFEFF4FF),
    surfaceContainer: Color(0xFFE5EEFF),
    surfaceContainerHigh: Color(0xFFDCE9FF),
    surfaceContainerHighest: Color(0xFFD3E4FE),
    outline: Color(0xFF6D7A72),
    outlineVariant: Color(0xFFBCCAC0),
    inverseSurface: Color(0xFF213145),
    onInverseSurface: Color(0xFFEAF1FF),
    inversePrimary: Color(0xFF68DBA9),
    surfaceTint: Color(0xFF006C4A),
  );

  static const _darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF4EDEA3),
    onPrimary: Color(0xFF003824),
    primaryContainer: Color(0xFF10B981),
    onPrimaryContainer: Color(0xFF00422B),
    secondary: Color(0xFF95D3BA),
    onSecondary: Color(0xFF003829),
    secondaryContainer: Color(0xFF0B513D),
    onSecondaryContainer: Color(0xFF83C2A9),
    tertiary: Color(0xFFFFB3AF),
    onTertiary: Color(0xFF650911),
    tertiaryContainer: Color(0xFFFC7C78),
    onTertiaryContainer: Color(0xFF711419),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF131313),
    onSurface: Color(0xFFE2E2E2),
    onSurfaceVariant: Color(0xFFBBCAAF),
    surfaceContainerLowest: Color(0xFF0E0E0E),
    surfaceContainerLow: Color(0xFF1B1B1B),
    surfaceContainer: Color(0xFF1F1F1F),
    surfaceContainerHigh: Color(0xFF2A2A2A),
    surfaceContainerHighest: Color(0xFF353535),
    outline: Color(0xFF86948A),
    outlineVariant: Color(0xFF3C4A42),
    inverseSurface: Color(0xFFE2E2E2),
    onInverseSurface: Color(0xFF303030),
    inversePrimary: Color(0xFF006C49),
    surfaceTint: Color(0xFF4EDEA3),
  );

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required String headlineFont,
    required String bodyFont,
    required double cardElevation,
    required bool cardHasBorder,
    required Color scaffoldBackgroundColor,
    required Color cardColor,
    required Color navigationBarBackgroundColor,
  }) {
    final textTheme = _buildTextTheme(colorScheme, headlineFont, bodyFont);
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusLg),
      side: cardHasBorder
          ? BorderSide(color: colorScheme.outlineVariant, width: 1)
          : BorderSide.none,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      cardColor: cardColor,
      fontFamily: bodyFont,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        // Same tone as the scaffold background, with no border/elevation,
        // so the bar reads as fully seamless with the body underneath it.
        backgroundColor: scaffoldBackgroundColor,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontFamily: headlineFont,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 60,
        backgroundColor: navigationBarBackgroundColor,
        indicatorColor: colorScheme.primary.withValues(alpha: 0.14),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            fontFamily: bodyFont,
            fontSize: 11,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color:
                selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color:
                selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: cardElevation,
        surfaceTintColor: Colors.transparent,
        shadowColor: colorScheme.onSurface.withValues(alpha: 0.08),
        shape: cardShape,
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusDefault),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusDefault),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusDefault),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        hintStyle:
            textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusDefault),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusDefault),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: colorScheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusDefault),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        selectedColor: colorScheme.primary.withValues(alpha: 0.16),
        disabledColor: colorScheme.surfaceContainer,
        labelStyle: textTheme.labelMedium!,
        secondaryLabelStyle:
            textTheme.labelMedium!.copyWith(color: colorScheme.primary),
        side: BorderSide(color: colorScheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusFull),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.onSurfaceVariant,
        textColor: colorScheme.onSurface,
      ),
    );
  }

  static TextTheme _buildTextTheme(
    ColorScheme colorScheme,
    String headlineFont,
    String bodyFont,
  ) {
    final onSurface = colorScheme.onSurface;
    final onSurfaceVariant = colorScheme.onSurfaceVariant;

    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: headlineFont,
        fontSize: 48,
        height: 56 / 48,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.02 * 48,
        color: onSurface,
      ),
      headlineLarge: TextStyle(
        fontFamily: headlineFont,
        fontSize: 32,
        height: 40 / 32,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.01 * 32,
        color: onSurface,
      ),
      headlineMedium: TextStyle(
        fontFamily: headlineFont,
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      headlineSmall: TextStyle(
        fontFamily: headlineFont,
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      titleLarge: TextStyle(
        fontFamily: headlineFont,
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: headlineFont,
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      titleSmall: TextStyle(
        fontFamily: headlineFont,
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      bodyLarge: TextStyle(
        fontFamily: bodyFont,
        fontSize: 18,
        height: 28 / 18,
        fontWeight: FontWeight.w400,
        color: onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFont,
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: onSurface,
      ),
      bodySmall: TextStyle(
        fontFamily: bodyFont,
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        color: onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontFamily: bodyFont,
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      labelMedium: TextStyle(
        fontFamily: _monoFont,
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.05 * 12,
        color: onSurfaceVariant,
      ),
      labelSmall: TextStyle(
        fontFamily: _monoFont,
        fontSize: 11,
        height: 14 / 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.05 * 11,
        color: onSurfaceVariant,
      ),
    );
  }
}
