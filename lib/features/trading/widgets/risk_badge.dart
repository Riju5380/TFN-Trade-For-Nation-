import 'package:flutter/material.dart';
import '../../../core/theme/trading_colors.dart';

/// How the account's risk status (`ok`, `warning`, `critical` or unknown) looks:
/// its label, icon and colour. One place so the position rows, the wallet
/// banner and the tests agree.
///
/// The meaning is in the TEXT and the ICON, never colour alone (PHASE_3 §6.3).
/// An unknown status (`null`: some margin position has no fresh price) is grey
/// "Risk unknown" — it must never be shown as fine.
({String label, IconData icon, Color color}) riskStyle(
  String? risk,
  ColorScheme scheme,
) {
  switch (risk) {
    case 'ok':
      return (
        label: 'Risk OK',
        icon: Icons.check_circle_outline_rounded,
        color: TradingColors.forScheme(scheme).gain,
      );
    case 'warning':
      // Amber is not in the colour scheme, so use the theme's tertiary tone.
      return (
        label: 'Risk: warning',
        icon: Icons.warning_amber_rounded,
        color: scheme.tertiary,
      );
    case 'critical':
      return (
        label: 'Risk: critical',
        icon: Icons.error_outline_rounded,
        color: scheme.error,
      );
    default:
      return (
        label: 'Risk unknown (prices paused)',
        icon: Icons.help_outline_rounded,
        color: scheme.onSurfaceVariant,
      );
  }
}

/// A small pill showing the account risk for one margin position row:
/// icon + text, coloured by [riskStyle].
class RiskBadge extends StatelessWidget {
  /// `ok`, `warning`, `critical`, or `null` for unknown.
  final String? risk;

  /// Constructs a [RiskBadge].
  const RiskBadge({super.key, required this.risk});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = riskStyle(risk, theme.colorScheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 14, color: style.color),
          const SizedBox(width: 4),
          Text(
            style.label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: style.color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
