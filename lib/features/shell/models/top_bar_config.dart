/// Configuration describing one bottom-nav tab's top bar action icons.
///
/// The bar's title is static branding (logo + "TFN" / "Trade For Nation")
/// shown identically on every tab — only the action icons differ per tab —
/// so this config no longer carries a per-tab title.
class TopBarConfig {
  /// Whether the Live Calls quick-access icon is shown, immediately to the
  /// left of Wallet (Market tab only).
  final bool showLiveCallsShortcut;

  /// Whether the Wallet icon is shown (Market tab only).
  final bool showWallet;

  /// Whether the Support icon is shown, immediately to the left of
  /// Notification (every tab except Market) — see REQUIREMENTS.md §10.
  final bool showSupport;

  /// Whether the Notification icon is shown (every tab except Market).
  final bool showNotification;

  /// Constructs a [TopBarConfig].
  const TopBarConfig({
    this.showLiveCallsShortcut = false,
    this.showWallet = false,
    this.showSupport = false,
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
  TopBarConfig(showSupport: true, showNotification: true),
  TopBarConfig(showSupport: true, showNotification: true),
  TopBarConfig(showLiveCallsShortcut: true, showWallet: true),
  TopBarConfig(showSupport: true, showNotification: true),
  TopBarConfig(showSupport: true, showNotification: true),
];
