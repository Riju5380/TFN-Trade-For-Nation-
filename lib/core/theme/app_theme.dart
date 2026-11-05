import 'package:flutter/material.dart';

/// Centralized design tokens and [ThemeData] for the TFN app, derived from
/// the Trade For Nation logo (bull green, saffron, gold, cream) and the
/// approved Claude Design redesign:
/// - Dark (default) = green-black surfaces, bull green primary
/// - Light = warm cream ground, deeper green so white button text passes
///   contrast, saffron darkened to `#A85A00` when it is used as text
///
/// Green/red for gains and losses stay separate from the brand green — use
/// `colorScheme.error` for losses, never the brand primary.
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
  static const double radiusXxl = 16;
  static const double radiusFull = 999;

  static const String _headlineFont = 'HankenGrotesk';
  static const String _bodyFont = 'Inter';
  static const String _monoFont = 'JetBrainsMono';

  /// Light theme — warm cream ground with near-white bordered cards.
  static ThemeData get light => _buildTheme(
        colorScheme: _lightColorScheme,
        cardColor: _lightColorScheme.surfaceContainerLowest,
        navigationBarBackgroundColor: _lightColorScheme.surfaceContainerLowest,
      );

  /// Dark theme — green-black ground; cards and the bottom nav bar sit one
  /// step lighter (`surfaceContainerLow`) with a hairline border so they
  /// read as raised.
  static ThemeData get dark => _buildTheme(
        colorScheme: _darkColorScheme,
        cardColor: _darkColorScheme.surfaceContainerLow,
        navigationBarBackgroundColor: _darkColorScheme.surfaceContainerLow,
      );

  static const _lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF2A7F35),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDDF0DF),
    onPrimaryContainer: Color(0xFF123D18),
    secondary: Color(0xFFA85A00),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFCE9CF),
    onSecondaryContainer: Color(0xFF5C3100),
    tertiary: Color(0xFFA67A00),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFF6E7B8),
    onTertiaryContainer: Color(0xFF4A3600),
    error: Color(0xFFB3361F),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFBDDD6),
    onErrorContainer: Color(0xFF5A1308),
    surface: Color(0xFFF6F1E4),
    onSurface: Color(0xFF1B2A20),
    onSurfaceVariant: Color(0xFF5E6B62),
    surfaceContainerLowest: Color(0xFFFFFDF7),
    surfaceContainerLow: Color(0xFFFBF7EC),
    surfaceContainer: Color(0xFFF1EBDA),
    surfaceContainerHigh: Color(0xFFE8E0CC),
    surfaceContainerHighest: Color(0xFFE0D7C0),
    outline: Color(0xFF7A857C),
    outlineVariant: Color(0xFFE3DAC4),
    inverseSurface: Color(0xFF1B2A20),
    onInverseSurface: Color(0xFFF6F1E4),
    inversePrimary: Color(0xFF3FAE49),
    surfaceTint: Color(0xFF2A7F35),
  );

  static const _darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF3FAE49),
    onPrimary: Color(0xFF07140A),
    primaryContainer: Color(0xFF16301D),
    onPrimaryContainer: Color(0xFF8EDB96),
    secondary: Color(0xFFF5A54A),
    onSecondary: Color(0xFF1B1000),
    secondaryContainer: Color(0xFF2A1E0E),
    onSecondaryContainer: Color(0xFFF5A54A),
    tertiary: Color(0xFFE8B84A),
    onTertiary: Color(0xFF1F1700),
    tertiaryContainer: Color(0xFF2B2410),
    onTertiaryContainer: Color(0xFFE8B84A),
    error: Color(0xFFF0705E),
    onError: Color(0xFF2D0A05),
    errorContainer: Color(0xFF4A1A14),
    onErrorContainer: Color(0xFFFFDAD4),
    surface: Color(0xFF0C120E),
    onSurface: Color(0xFFEAF0EA),
    onSurfaceVariant: Color(0xFF9AA89F),
    surfaceContainerLowest: Color(0xFF090E0B),
    surfaceContainerLow: Color(0xFF131B16),
    surfaceContainer: Color(0xFF1A241E),
    surfaceContainerHigh: Color(0xFF202C25),
    surfaceContainerHighest: Color(0xFF28352D),
    outline: Color(0xFF6B7D72),
    outlineVariant: Color(0xFF243029),
    inverseSurface: Color(0xFFEAF0EA),
    onInverseSurface: Color(0xFF1B2A20),
    inversePrimary: Color(0xFF2A7F35),
    surfaceTint: Color(0xFF3FAE49),
  );

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color cardColor,
    required Color navigationBarBackgroundColor,
  }) {
    const headlineFont = _headlineFont;
    const bodyFont = _bodyFont;
    final scaffoldBackgroundColor = colorScheme.surface;
    final textTheme = _buildTextTheme(colorScheme, headlineFont, bodyFont);
    // Every card gets a hairline border in both modes (flat, no elevation),
    // matching the approved redesign.
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusXxl),
      side: BorderSide(color: colorScheme.outlineVariant, width: 1),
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
        height: 68,
        backgroundColor: navigationBarBackgroundColor,
        indicatorColor: colorScheme.primaryContainer,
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
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: colorScheme.onSurface.withValues(alpha: 0.08),
        shape: cardShape,
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        // Fields sit slightly deeper than cards in dark mode and match the
        // card tone in light mode — both are `surfaceContainerLowest`.
        fillColor: colorScheme.surfaceContainerLowest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusXl),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusXl),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusXl),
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
            borderRadius: BorderRadius.circular(radiusXl),
          ),
          minimumSize: const Size(0, 48),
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
            borderRadius: BorderRadius.circular(radiusXl),
          ),
          minimumSize: const Size(0, 48),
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
            borderRadius: BorderRadius.circular(radiusXl),
          ),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      // Filled green rounded checkbox, as in the redesign.
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: colorScheme.outline, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? colorScheme.primary
              : Colors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(colorScheme.onPrimary),
      ),
      // Green "pill in a tray" toggle (Email / Phone) instead of Material's
      // default secondary-container tint.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.standard,
          minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerLow;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant;
          }),
          side: WidgetStatePropertyAll(
              BorderSide(color: colorScheme.outlineVariant)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusXl))),
          textStyle: WidgetStatePropertyAll(
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.primary,
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        selectedColor: colorScheme.primary.withValues(alpha: 0.16),
        disabledColor: colorScheme.surfaceContainer,
        // Chips use the body font (Inter), not the spaced-out monospace
        // label style, so they read like the rest of the UI.
        labelStyle: textTheme.labelLarge!.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurfaceVariant,
        ),
        secondaryLabelStyle: textTheme.labelLarge!.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: colorScheme.primary,
        ),
        checkmarkColor: colorScheme.primary,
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
