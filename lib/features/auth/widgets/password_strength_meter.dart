import 'package:flutter/material.dart';

/// A four-segment bar plus a label ("Weak" ... "Strong") that gives live
/// feedback on how strong [password] is.
///
/// Purely visual guidance: it never blocks submit. The backend's own password
/// rules (`docs/FLUTTER_APP_API_GUIDE.md`) remain the real check.
class PasswordStrengthMeter extends StatelessWidget {
  /// The password typed so far.
  final String password;

  /// Constructs a [PasswordStrengthMeter].
  const PasswordStrengthMeter({super.key, required this.password});

  /// Scores [password] from 0 to 4: one point each for 8+ characters,
  /// mixed upper/lower case, a digit and a symbol.
  static int score(String password) {
    var points = 0;
    if (password.length >= 8) points++;
    if (RegExp(r'[a-z]').hasMatch(password) &&
        RegExp(r'[A-Z]').hasMatch(password)) {
      points++;
    }
    if (RegExp(r'\d').hasMatch(password)) points++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) points++;
    return points;
  }

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final points = score(password);

    // Weak is a warning color, Fair is the brand's saffron, Good/Strong green.
    final (label, color) = switch (points) {
      <= 1 => ('Weak', colors.error),
      2 => ('Fair', colors.secondary),
      3 => ('Good', colors.primary),
      _ => ('Strong', colors.primary),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < points ? color : colors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            text: 'Strength: ',
            children: [
              TextSpan(
                text: label,
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
              const TextSpan(text: ' · 8+ characters, a number and a symbol'),
            ],
          ),
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
