import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/icons/tfn_icons.dart';
import '../../../core/widgets/tfn_action_button.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../auth/providers/auth_provider.dart';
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
/// (REQUIREMENTS.md §10) on every other tab. The Live Calls shortcut shows a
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

    final colors = Theme.of(context).colorScheme;
    final user = ref.watch(authProvider.select((s) => s.user));

    return TfnAppBar(
      actions: [
        if (config.showLiveCallsShortcut)
          TfnActionButton(
            tooltip: 'Live Calls',
            onPressed: () => context.push('/live-calls'),
            child: hasUnseenLiveCall
                ? const Badge(child: Icon(Icons.campaign_outlined))
                : const Icon(Icons.campaign_outlined),
          ),
        if (config.showWallet)
          TfnActionButton(
            tooltip: 'Wallet',
            onPressed: () => context.push('/wallet'),
            child: const Icon(Icons.account_balance_wallet_outlined),
          ),
        if (config.showSupport)
          TfnActionButton(
            tooltip: 'Support',
            onPressed: () => context.push('/support'),
            child: const TfnIcon(TfnIcons.support),
          ),
        TfnActionButton(
          tooltip: 'Profile',
          filled: true,
          onPressed: () => context.push('/profile'),
          // The user's initials, e.g. "SS" for "Srijit Santra".
          child: Text(
            initialsOf(user?.name),
            style: TextStyle(
              fontFamily: 'HankenGrotesk',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: colors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Up to two capital letters from [name]'s first and last words
/// ("Srijit Santra" → "SS"; "madonna" → "M"); "U" when there is no name.
String initialsOf(String? name) {
  final words = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return 'U';
  final first = words.first[0];
  final last = words.length > 1 ? words.last[0] : '';
  return (first + last).toUpperCase();
}
