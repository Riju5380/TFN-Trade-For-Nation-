/// Configuration describing one bottom-nav tab's top bar action icons.
///
/// The bar's title is static branding (logo + "TFN" / "trade for nation")
/// shown identically on every tab — only the action icons differ per tab —
/// so this config no longer carries a per-tab title.
class TopBarConfig {
  /// Whether the Wallet icon is shown (Market tab only).
  final bool showWallet;

  /// Whether the Notification icon is shown (every tab except Market).
  final bool showNotification;

  /// Constructs a [TopBarConfig].
  const TopBarConfig({
    this.showWallet = false,
    this.showNotification = false,
  });
}

/// Per-tab top bar configuration, indexed to match [BottomNavBar]'s tab order:
/// Home, Community Chat, Market, Courses, News.
///
/// [DynamicTopBar] reads this list by [StatefulNavigationShell.currentIndex]
/// instead of hardcoding an icon switch per tab, so adding or reordering tabs
/// only requires updating this one list.
const List<TopBarConfig> kTopBarConfigs = [
  TopBarConfig(showNotification: true),
  TopBarConfig(showNotification: true),
  TopBarConfig(showWallet: true),
  TopBarConfig(showNotification: true),
  TopBarConfig(showNotification: true),
];
