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
  static const double radiusCard = 16;

  /// Corner radius of buttons and text fields.
  static const double radiusControl = 12;

  /// One typeface for the whole app. Inter is the usual choice of
  /// professional fintech/productivity apps: neutral, very legible at small
  /// sizes, and it has tabular (equal-width) digits for prices. Mixing three
  /// families (headline + body + monospace) made the old UI look uneven.
  static const String _font = 'Inter';

  /// Gives digits equal width so prices and percentages line up in columns.
  /// Use as `fontFeatures: AppTheme.tabularFigures` instead of a mono font.
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  /// Standard height of buttons and text fields: 48 is the common
  /// professional-app size, comfortably above the 44px touch minimum.
  static const double controlHeight = 48;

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
      fontFamily: _font,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        // Same tone as the page so the bar reads as part of it.
        backgroundColor: scaffoldBackgroundColor,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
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
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(64, controlHeight),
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(64, controlHeight),
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          side: BorderSide(color: colorScheme.outline),
          shape: controlShape,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(64, controlHeight),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
    );
  }

  /// Builds the shared [TextTheme]: Inter everywhere, on a compact,
  /// professional scale (14px body, 16px card titles, 20px screen titles).
  /// Small labels are plain Inter too (no monospace, no wide tracking), which
  /// is what reads as polished in apps like Zerodha, Groww or Coursera.
  static TextTheme _buildTextTheme(ColorScheme colorScheme) {
    final onSurface = colorScheme.onSurface;
    final onSurfaceVariant = colorScheme.onSurfaceVariant;

    /// Small helper so each style below is one readable line.
    TextStyle style(
      double size,
      FontWeight weight, {
      double height = 1.4,
      double letterSpacing = 0,
      Color? color,
    }) {
      return TextStyle(
        fontFamily: _font,
        fontSize: size,
        height: height,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        color: color ?? onSurface,
      );
    }

    return TextTheme(
      displayLarge:
          style(32, FontWeight.w700, height: 1.2, letterSpacing: -0.6),
      headlineLarge:
          style(26, FontWeight.w700, height: 1.25, letterSpacing: -0.4),
      headlineMedium:
          style(22, FontWeight.w700, height: 1.3, letterSpacing: -0.3),
      headlineSmall:
          style(18, FontWeight.w600, height: 1.3, letterSpacing: -0.2),
      titleLarge: style(20, FontWeight.w600, height: 1.3, letterSpacing: -0.2),
      titleMedium:
          style(16, FontWeight.w600, height: 1.35, letterSpacing: -0.1),
      titleSmall: style(14, FontWeight.w600),
      bodyLarge: style(16, FontWeight.w400, height: 1.5),
      bodyMedium: style(14, FontWeight.w400, height: 1.45),
      bodySmall: style(12, FontWeight.w400, color: onSurfaceVariant),
      labelLarge: style(14, FontWeight.w600, height: 1.3),
      labelMedium: style(12, FontWeight.w500, color: onSurfaceVariant),
      labelSmall: style(11, FontWeight.w500,
          height: 1.3, letterSpacing: 0.2, color: onSurfaceVariant),
    );
  }
}
