/// Configuration describing one bottom-nav tab's top bar title and action icons.
///
/// Each tab shows the Profile icon, plus exactly one of Wallet (Market only)
/// or Notification (every other tab) — see REQUIREMENTS.md's Navigation
/// Structure section for the per-tab icon table this mirrors.
class TopBarConfig {
  /// Title shown in the [DynamicTopBar] for this tab.
  final String title;

  /// Whether the Wallet icon is shown (Market tab only).
  final bool showWallet;

  /// Whether the Notification icon is shown (every tab except Market).
  final bool showNotification;

  /// Constructs a [TopBarConfig].
  const TopBarConfig({
    required this.title,
    this.showWallet = false,
    this.showNotification = false,
  });
}

/// Per-tab top bar configuration, indexed to match [BottomNavBar]'s tab order:
/// Home, Community Chat, Market, Courses, News.
///
/// [DynamicTopBar] reads this list by [StatefulNavigationShell.currentIndex]
/// instead of hardcoding a title/icon switch per tab, so adding or reordering
/// tabs only requires updating this one list.
const List<TopBarConfig> kTopBarConfigs = [
  TopBarConfig(title: 'Home', showNotification: true),
  TopBarConfig(title: 'Community Chat', showNotification: true),
  TopBarConfig(title: 'Market', showWallet: true),
  TopBarConfig(title: 'Courses', showNotification: true),
  TopBarConfig(title: 'News', showNotification: true),
];
