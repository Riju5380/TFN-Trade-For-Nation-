import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/top_bar_config.dart';

/// Dynamic top app bar displayed inside the shell navigation scaffold.
///
/// Title and action icons are driven by [kTopBarConfigs], keyed by
/// [currentIndex], rather than a hardcoded per-tab switch — this keeps
/// [DynamicTopBar] a single reusable widget even as tabs are added, removed,
/// or reordered. Profile is shown on every tab; Wallet only on Market;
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
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final config = kTopBarConfigs[currentIndex];

    return AppBar(
      title: Text(config.title),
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
