import 'package:flutter/material.dart';

/// Centralized design tokens and [ThemeData] for the TFN app.
///
/// The look is the "warm cream + deep green" redesign restored from the
/// latest shipped build (see `design_reference/README.md`):
/// - Light = cream background, near-white cards with a hairline border,
///   deep-green primary, gold accent (PREMIUM badge, prices), and
///   monospace small-caps style labels.
/// - Dark = the same roles on a deep green-charcoal base. The latest build's
///   dark theme was never captured, so this palette is derived from the
///   light tokens (same hues, inverted lightness).
///
/// Kept as a single file (rather than scattering `Color(0x..)` literals
/// through screens) so every widget that reads `Theme.of(context)` picks up
/// the colors/type/shape automatically.
class AppTheme {
  AppTheme._();

  // Shape tokens. The three small ones are kept so older code that might
  // reference them still compiles; the new design mostly uses the larger
  // ones (cards, buttons, inputs).
  static const double radiusSm = 4;
  static const double radiusDefault = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double radiusFull = 999;

  /// Corner radius of cards and sheets.
  static const double radiusCard = 20;

  /// Corner radius of buttons and text fields.
  static const double radiusControl = 16;

  static const String _headlineFont = 'HankenGrotesk';
  static const String _bodyFont = 'Inter';
  static const String _monoFont = 'JetBrainsMono';

  /// The gold accent used for PREMIUM badges, prices and the "your
  /// progress" label. Exposed as a constant (not a [ColorScheme] role)
  /// because Material has no "gold" slot; it is the same in both themes
  /// except for [goldOnDark].
  static const Color gold = Color(0xFFA07B2C);

  /// Lighter gold used for text/borders on the dark theme, where [gold]
  /// would be too dim against the charcoal background.
  static const Color goldOnDark = Color(0xFFD9B35A);

  /// Soft cream-gold fill behind gold chips such as "Lifetime access".
  static const Color goldContainer = Color(0xFFF3E8C4);

  /// Returns the gold that reads best on the current theme's brightness.
  static Color goldFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? goldOnDark : gold;

  /// Light theme — cream background, white-ish cards.
  static ThemeData get light => _buildTheme(
        colorScheme: _lightColorScheme,
        scaffoldBackgroundColor: _lightColorScheme.surface,
        cardColor: _lightColorScheme.surfaceContainerLowest,
        cardElevation: 0,
      );

  /// Dark theme — deep green-charcoal, same roles as light.
  static ThemeData get dark => _buildTheme(
        colorScheme: _darkColorScheme,
        scaffoldBackgroundColor: _darkColorScheme.surface,
        cardColor: _darkColorScheme.surfaceContainerLow,
        cardElevation: 0,
      );

  static const _lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF3F803F),
    onPrimary: Color(0xFFFFFFFF),
    // Light-green tint: selected chips, selected nav pill, icon tiles.
    primaryContainer: Color(0xFFE1EDDF),
    onPrimaryContainer: Color(0xFF2D6A2D),
    secondary: Color(0xFF9A5A1F),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFF6E7D2),
    onSecondaryContainer: Color(0xFF5E3410),
    tertiary: gold,
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: goldContainer,
    onTertiaryContainer: Color(0xFF5C4410),
    error: Color(0xFFA83A25),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF8DDD6),
    onErrorContainer: Color(0xFF5E1A0D),
    // Page background (cream).
    surface: Color(0xFFF5F1E6),
    onSurface: Color(0xFF1E2A20),
    onSurfaceVariant: Color(0xFF5E6B60),
    // Cards sit on the lightest tone so they lift off the cream page.
    surfaceContainerLowest: Color(0xFFFDFCF7),
    surfaceContainerLow: Color(0xFFF0EBDC),
    surfaceContainer: Color(0xFFEAE4D2),
    surfaceContainerHigh: Color(0xFFE3DCC7),
    surfaceContainerHighest: Color(0xFFDCD5BF),
    outline: Color(0xFF8E9A8F),
    outlineVariant: Color(0xFFE3DDC9),
    inverseSurface: Color(0xFF26332A),
    onInverseSurface: Color(0xFFF5F1E6),
    inversePrimary: Color(0xFF8FCB8C),
    surfaceTint: Color(0xFF3F803F),
  );

  static const _darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF8FCB8C),
    onPrimary: Color(0xFF10310F),
    primaryContainer: Color(0xFF244A25),
    onPrimaryContainer: Color(0xFFCDE8CB),
    secondary: Color(0xFFE2A870),
    onSecondary: Color(0xFF3F2208),
    secondaryContainer: Color(0xFF5A3714),
    onSecondaryContainer: Color(0xFFF6E7D2),
    tertiary: goldOnDark,
    onTertiary: Color(0xFF3A2C06),
    tertiaryContainer: Color(0xFF4F3E12),
    onTertiaryContainer: Color(0xFFF3E8C4),
    error: Color(0xFFF2A593),
    onError: Color(0xFF4F1408),
    errorContainer: Color(0xFF7A2B19),
    onErrorContainer: Color(0xFFF8DDD6),
    surface: Color(0xFF111612),
    onSurface: Color(0xFFE6EBE4),
    onSurfaceVariant: Color(0xFFA9B5AB),
    surfaceContainerLowest: Color(0xFF0C100D),
    surfaceContainerLow: Color(0xFF181F1A),
    surfaceContainer: Color(0xFF1D251F),
    surfaceContainerHigh: Color(0xFF273029),
    surfaceContainerHighest: Color(0xFF323C34),
    outline: Color(0xFF7F8C82),
    outlineVariant: Color(0xFF2F3A32),
    inverseSurface: Color(0xFFE6EBE4),
    onInverseSurface: Color(0xFF26332A),
    inversePrimary: Color(0xFF3F803F),
    surfaceTint: Color(0xFF8FCB8C),
  );

  /// Builds a full [ThemeData] from one palette. Both themes share every
  /// shape/typography decision so they can never drift apart.
  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackgroundColor,
    required Color cardColor,
    required double cardElevation,
  }) {
    final textTheme = _buildTextTheme(colorScheme);
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusControl),
    );
    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackgroundColor,
      cardColor: cardColor,
      fontFamily: _bodyFont,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        // Same tone as the page so the bar reads as part of it.
        backgroundColor: scaffoldBackgroundColor,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        indicatorColor: colorScheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: cardElevation,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: inputBorder(colorScheme.outlineVariant),
        enabledBorder: inputBorder(colorScheme.outlineVariant),
        focusedBorder: inputBorder(colorScheme.primary, 1.5),
        errorBorder: inputBorder(colorScheme.error),
        focusedErrorBorder: inputBorder(colorScheme.error, 1.5),
        hintStyle:
            textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: controlShape,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          elevation: 0,
          shape: controlShape,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: colorScheme.outline),
          shape: controlShape,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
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
        backgroundColor: colorScheme.surfaceContainerLowest,
        // Selected = light-green tint with green text, as in the screenshots.
        selectedColor: colorScheme.primaryContainer,
        disabledColor: colorScheme.surfaceContainer,
        labelStyle: textTheme.bodyMedium!.copyWith(
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurfaceVariant,
        ),
        secondaryLabelStyle: textTheme.bodyMedium!.copyWith(
          fontWeight: FontWeight.w600,
          color: colorScheme.onPrimaryContainer,
        ),
        side: BorderSide(color: colorScheme.outlineVariant),
        shape: const StadiumBorder(),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.onSurfaceVariant,
        textColor: colorScheme.onSurface,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }

  /// Builds the shared [TextTheme]: Hanken Grotesk for headings, Inter for
  /// body copy, JetBrains Mono for the small uppercase-style labels.
  static TextTheme _buildTextTheme(ColorScheme colorScheme) {
    final onSurface = colorScheme.onSurface;
    final onSurfaceVariant = colorScheme.onSurfaceVariant;

    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: _headlineFont,
        fontSize: 48,
        height: 56 / 48,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.02 * 48,
        color: onSurface,
      ),
      headlineLarge: TextStyle(
        fontFamily: _headlineFont,
        fontSize: 32,
        height: 40 / 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.01 * 32,
        color: onSurface,
      ),
      headlineMedium: TextStyle(
        fontFamily: _headlineFont,
        fontSize: 26,
        height: 34 / 26,
        fontWeight: FontWeight.w700,
        color: onSurface,
      ),
      headlineSmall: TextStyle(
        fontFamily: _headlineFont,
        fontSize: 22,
        height: 30 / 22,
        fontWeight: FontWeight.w700,
        color: onSurface,
      ),
      titleLarge: TextStyle(
        fontFamily: _headlineFont,
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w700,
        color: onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: _headlineFont,
        fontSize: 18,
        height: 26 / 18,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      titleSmall: TextStyle(
        fontFamily: _headlineFont,
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      bodyLarge: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 17,
        height: 26 / 17,
        fontWeight: FontWeight.w400,
        color: onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
        color: onSurface,
      ),
      bodySmall: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w400,
        color: onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontFamily: _bodyFont,
        fontSize: 16,
        height: 22 / 16,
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
