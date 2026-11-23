import 'package:flutter/material.dart';
import '../models/paper_wallet_model.dart';

/// The two account warnings of PHASE_3 §6.4 and §6.6, shown under the balance
/// card and on the wallet screen:
///
///  * **Risk** (`maintenance_status` warning/critical): losses on margin
///    positions are close to the limit at which the system closes positions
///    automatically. Tapping opens the Positions screen.
///  * **Cash locked** (balance below zero, after gap losses): the account may
///    only close positions.
///
/// Both come straight from the server's wallet; the app decides nothing. With
/// neither condition the widget draws nothing. Text, not colour alone, carries
/// the meaning.
class AccountStatusBanners extends StatelessWidget {
  /// The wallet to read the status from.
  final PaperWallet wallet;

  /// Called when the risk banner's "View positions" is tapped.
  final VoidCallback? onOpenPositions;

  /// Space left and right of each banner (16 above the Market tabs; 0 where
  /// the surrounding list already pads the sides).
  final double sideMargin;

  /// Constructs [AccountStatusBanners].
  const AccountStatusBanners({
    super.key,
    required this.wallet,
    this.onOpenPositions,
    this.sideMargin = 16,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final critical = wallet.maintenanceStatus == 'critical';
    return Column(
      children: [
        if (wallet.isCashLocked)
          _Banner(
            sideMargin: sideMargin,
            icon: Icons.lock_outline_rounded,
            text: 'Your account can only close positions until the balance is '
                'positive.',
            background: scheme.errorContainer,
            foreground: scheme.onErrorContainer,
          ),
        if (wallet.hasRiskWarning)
          _Banner(
            sideMargin: sideMargin,
            icon: critical
                ? Icons.error_outline_rounded
                : Icons.warning_amber_rounded,
            text: critical
                ? 'Critical: your losses are close to the margin limit. '
                    'Positions may be closed automatically at any moment.'
                : 'Warning: your losses on margin positions are rising. '
                    'Positions are closed automatically if they reach the limit.',
            background:
                critical ? scheme.errorContainer : scheme.tertiaryContainer,
            foreground:
                critical ? scheme.onErrorContainer : scheme.onTertiaryContainer,
            actionLabel: onOpenPositions == null ? null : 'View positions',
            onAction: onOpenPositions,
          ),
      ],
    );
  }
}

/// One coloured banner row: icon, message and an optional text button.
class _Banner extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color background;
  final Color foreground;
  final double sideMargin;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _Banner({
    required this.icon,
    required this.text,
    required this.background,
    required this.foreground,
    required this.sideMargin,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(sideMargin, 6, sideMargin, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: foreground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(color: foreground),
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}
