import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../live_calls/providers/live_calls_provider.dart';
import '../models/top_bar_config.dart';

/// Top app bar displayed inside the shell navigation scaffold.
///
/// Reuses [TfnAppBar] for the static logo + "TFN" / "Trade For Nation"
/// branding (identical on every tab, per Srijit's ask that the bar read as
/// fixed app branding rather than a per-tab page title) and adds only the
/// action icons that vary by tab, driven by [kTopBarConfigs] keyed on
/// [currentIndex]. Profile is shown on every tab; Wallet (plus a Live Calls
/// quick-access shortcut immediately to its left) only on Market; Support
/// and Notification (Support immediately to Notification's left, per
/// REQUIREMENTS.md §10) on every other tab. The Live Calls shortcut shows a
/// small notification dot whenever `liveCallsProvider`'s `hasUnseenCall` is
/// true, cleared once the user actually opens the Live Calls screen.
class DynamicTopBar extends ConsumerWidget implements PreferredSizeWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final config = kTopBarConfigs[currentIndex];
    final hasUnseenLiveCall = config.showLiveCallsShortcut
        ? ref.watch(liveCallsProvider.select((s) => s.hasUnseenCall))
        : false;

    return TfnAppBar(
      actions: [
        if (config.showLiveCallsShortcut)
          IconButton(
            icon: hasUnseenLiveCall
                ? const Badge(child: Icon(Icons.campaign_outlined))
                : const Icon(Icons.campaign_outlined),
            tooltip: 'Live Calls',
            onPressed: () => context.push('/live-calls'),
          ),
        if (config.showWallet)
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            tooltip: 'Wallet',
            onPressed: () => context.push('/wallet'),
          ),
        if (config.showSupport)
          IconButton(
            icon: const Icon(Icons.support_agent_outlined),
            tooltip: 'Support',
            onPressed: () => context.push('/support'),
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
