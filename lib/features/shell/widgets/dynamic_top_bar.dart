import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../models/top_bar_config.dart';

/// Top app bar displayed inside the shell navigation scaffold.
///
/// Reuses [TfnAppBar] for the static logo + "TFN" / "trade for nation"
/// branding (identical on every tab, per Srijit's ask that the bar read as
/// fixed app branding rather than a per-tab page title) and adds only the
/// action icons that vary by tab, driven by [kTopBarConfigs] keyed on
/// [currentIndex]. Profile is shown on every tab; Wallet only on Market;
/// Notification on every other tab (per REQUIREMENTS.md's Navigation
/// Structure section).
class DynamicTopBar extends StatelessWidget implements PreferredSizeWidget {
  /// The active bottom nav tab index.
  final int currentIndex;

  /// Constructs a [DynamicTopBar] widget.
  const DynamicTopBar({
    super.key,
    required this.currentIndex,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final config = kTopBarConfigs[currentIndex];

    return TfnAppBar(
      actions: [
        if (config.showWallet)
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            tooltip: 'Wallet',
            onPressed: () => context.push('/wallet'),
          ),
        if (config.showNotification)
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Notifications',
            onPressed: () => context.push('/notifications'),
          ),
        IconButton(
          icon: const Icon(Icons.person_outline),
          tooltip: 'Profile',
          onPressed: () => context.push('/profile'),
        ),
      ],
    );
  }
}
