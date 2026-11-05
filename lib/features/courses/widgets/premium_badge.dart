import 'package:flutter/material.dart';

/// A small gold "PREMIUM" pill with a crown-style icon, shown on premium
/// courses (priced above `Course.premiumPriceThreshold`).
///
/// Gold comes from the theme's tertiary color (the logo's gold), so it adapts
/// to light and dark mode.
class PremiumBadge extends StatelessWidget {
  /// Constructs a [PremiumBadge].
  const PremiumBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      label: 'Premium course',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colors.tertiary,
              Color.lerp(colors.tertiary, Colors.white, 0.28)!,
            ],
          ),
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.workspace_premium_rounded,
                size: 14, color: colors.onTertiary),
            const SizedBox(width: 5),
            Text(
              'PREMIUM',
              style: TextStyle(
                color: colors.onTertiary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
