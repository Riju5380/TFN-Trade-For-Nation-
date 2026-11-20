import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../../core/widgets/tfn_round_icon_button.dart';
import 'top_bar_avatar.dart';

/// Top app bar displayed inside the shell navigation scaffold.
///
/// Reuses [TfnAppBar] for the logo tile + "TFN" / "Trade For Nation"
/// branding (identical on every tab) and adds the two actions the latest
/// design shows on every tab: a round Support (headset) button and the
/// [TopBarAvatar] that opens Profile. The old per-tab icons (Wallet, Live
/// Calls shortcut, Notifications) are gone — Live Calls is now reached from
/// Home and Profile.
class DynamicTopBar extends StatelessWidget implements PreferredSizeWidget {
  /// Constructs a [DynamicTopBar] widget.
  const DynamicTopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(76);

  @override
  Widget build(BuildContext context) {
    return TfnAppBar(
      actions: [
        TfnRoundIconButton(
          icon: Icons.headset_mic_outlined,
          tooltip: 'Support',
          size: 52,
          onPressed: () => context.push('/support'),
        ),
        const TopBarAvatar(),
      ],
    );
  }
}
