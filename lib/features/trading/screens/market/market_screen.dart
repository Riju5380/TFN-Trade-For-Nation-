/// Market tab screen (bottom nav, centre tab).
///
/// Hosts the internal header — a search bar plus pinned "Orders" and
/// "Portfolio" round icon buttons (not part of the swipeable tabs) — and a
/// horizontally swipeable tab selector. Which tabs exist is decided by the
/// backend's `GET /segments` (see `enabledMarketTabsProvider`): Watchlist is
/// always there, and Equity / Futures / Options / Commodity / IPOs appear only
/// when the admin has switched them on (docs/paper-trading/README.md §3).
/// No own AppBar — the shell's DynamicTopBar already renders above this.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/segment_status_model.dart';
import '../../providers/market_search_provider.dart';
import '../../providers/market_tab_provider.dart';
import '../../providers/segments_provider.dart';
import 'commodity_screen.dart';
import 'equity_screen.dart';
import 'futures_screen.dart';
import 'ipo_screen.dart';
import 'options_screen.dart';
import 'watchlist_screen.dart';

/// Shows the Market sub-tabs the server allows.
///
/// A thin outer widget: it only watches the tab list and hands it to
/// [_MarketBody]. The body is keyed by the list, so when the list changes
/// (a segment switched on/off) Flutter builds a brand-new body with a
/// correctly sized `TabController` instead of patching the old one.
class MarketScreen extends ConsumerWidget {
  /// Constructs a [MarketScreen] widget.
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabs = ref.watch(enabledMarketTabsProvider);
    return Scaffold(
      body: _MarketBody(
        key: ValueKey(tabs.map((t) => t.name).join(',')),
        tabs: tabs,
      ),
    );
  }
}

/// The header, banner, tab bar and tab pages for one fixed list of [tabs].
class _MarketBody extends ConsumerStatefulWidget {
  /// The tabs to show, in order.
  final List<MarketTabKey> tabs;

  /// Constructs a [_MarketBody].
  const _MarketBody({super.key, required this.tabs});

  @override
  ConsumerState<_MarketBody> createState() => _MarketBodyState();
}

class _MarketBodyState extends ConsumerState<_MarketBody>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _searchController;
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();

    // A jump request may already be pending BEFORE this screen exists (e.g. a
    // shortcut from Home on the very first visit). `ref.listen` below only
    // fires on a CHANGE, so read it directly here, then clear it once mounted
    // so it is not consumed twice.
    final pendingTab = ref.read(marketTabRequestProvider);
    final pendingIndex =
        pendingTab == null ? -1 : widget.tabs.indexOf(pendingTab);
    _tabController = TabController(
      length: widget.tabs.length,
      vsync: this,
      initialIndex: pendingIndex < 0 ? 0 : pendingIndex,
    );
    if (pendingTab != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(marketTabRequestProvider.notifier).state = null;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  /// The page widget for [tab].
  Widget _pageFor(MarketTabKey tab) {
    switch (tab) {
      case MarketTabKey.watchlist:
        return const WatchlistScreen();
      case MarketTabKey.equity:
        return const EquityScreen();
      case MarketTabKey.futures:
        return const FuturesScreen();
      case MarketTabKey.options:
        return const OptionsScreen();
      case MarketTabKey.commodity:
        return const CommodityScreen();
      case MarketTabKey.ipo:
        return const IpoScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchQuery = ref.watch(marketSearchQueryProvider);
    final segments = ref.watch(segmentsProvider).info;

    // Keep controller text in sync with provider state if cleared externally.
    if (_searchController.text != searchQuery) {
      _searchController.value = TextEditingValue(
        text: searchQuery,
        selection: TextSelection.collapsed(offset: searchQuery.length),
      );
    }

    // Any caller can jump to a sub-tab by setting marketTabRequestProvider.
    // The request is always cleared; it is only followed if that tab is
    // currently shown (a hidden tab simply cannot be opened).
    ref.listen<MarketTabKey?>(marketTabRequestProvider, (previous, requested) {
      if (requested == null) return;
      final index = widget.tabs.indexOf(requested);
      if (index >= 0) _tabController.animateTo(index);
      ref.read(marketTabRequestProvider.notifier).state = null;
    });

    return Column(
      children: [
        _buildInternalHeader(context, searchQuery),
        if (segments?.pricesPaused ?? false) const _PricesPausedBanner(),
        SizedBox(
          height: 44.0,
          child: Material(
            color: Colors.transparent,
            // Pill tabs: the chosen market sits in a soft tinted capsule, the
            // others are plain text. No underline, no divider line.
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              labelPadding: const EdgeInsets.symmetric(horizontal: 14),
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorPadding: const EdgeInsets.symmetric(vertical: 5),
              indicator: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              labelColor: Theme.of(context).colorScheme.onPrimaryContainer,
              unselectedLabelColor:
                  Theme.of(context).colorScheme.onSurfaceVariant,
              labelStyle: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
              unselectedLabelStyle: Theme.of(context).textTheme.bodyMedium,
              tabs: [
                for (final tab in widget.tabs)
                  Tab(
                    child: _MarketTabLabel(
                      tab: tab,
                      status: tab.segmentKey == null
                          ? null
                          : segments?.byKey(tab.segmentKey!),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [for (final tab in widget.tabs) _pageFor(tab)],
          ),
        ),
      ],
    );
  }

  /// Builds the internal header row: search bar plus pinned "Orders" and
  /// "Portfolio" round icon buttons.
  ///
  /// These two buttons stay accessible regardless of which swipeable tab is
  /// active — they are NOT part of the tab selector below (REQUIREMENTS.md
  /// §2b). Whether "Orders" combines Order Book + Position Book into one
  /// screen is still an open question, so both buttons open a placeholder
  /// for now rather than guessing an answer.
  Widget _buildInternalHeader(BuildContext context, String searchQuery) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 6.0),
      child: Row(
        children: [
          Expanded(child: _buildSearchBar(context, theme, searchQuery)),
          const SizedBox(width: 8),
          _buildRoundIconButton(
            context,
            icon: Icons.receipt_long_outlined,
            tooltip: 'Orders',
            onPressed: () => context.push('/orders'),
          ),
          const SizedBox(width: 8),
          _buildRoundIconButton(
            context,
            icon: Icons.pie_chart_outline_rounded,
            tooltip: 'Portfolio',
            onPressed: () => context.push('/portfolio'),
          ),
        ],
      ),
    );
  }

  /// Builds the search [TextField] input bar.
  ///
  /// Filters whichever segment tab is currently visible by matching an
  /// instrument's symbol or name (or an IPO's company name) as the user
  /// types, via [marketSearchQueryProvider].
  Widget _buildSearchBar(
      BuildContext context, ThemeData theme, String searchQuery) {
    return TextField(
      controller: _searchController,
      style: theme.textTheme.bodyMedium,
      onChanged: (query) =>
          ref.read(marketSearchQueryProvider.notifier).state = query,
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Search instruments...',
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  ref.read(marketSearchQueryProvider.notifier).state = '';
                },
              )
            : null,
        filled: true,
        fillColor: theme.colorScheme.surfaceContainerLowest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: theme.colorScheme.primary, width: 1.5),
        ),
      ),
    );
  }

  /// Builds one pinned round icon button ("Orders" or "Portfolio") shown
  /// beside the search bar.
  Widget _buildRoundIconButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerLowest,
      shape: CircleBorder(
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: IconButton(
        icon: Icon(icon, size: 20),
        tooltip: tooltip,
        color: colorScheme.onSurfaceVariant,
        onPressed: onPressed,
      ),
    );
  }
}

/// The text on one sub-tab, plus a small "Closed" tag when the segment's
/// market is not open right now (PHASE_1_Foundation.md §6.4).
class _MarketTabLabel extends StatelessWidget {
  /// Which tab this label is for.
  final MarketTabKey tab;

  /// The server's status for this tab's segment, or `null` for Watchlist.
  final SegmentStatus? status;

  /// Constructs a [_MarketTabLabel].
  const _MarketTabLabel({required this.tab, this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final closed = status != null && !status!.isOpen;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(tab.label),
        if (closed) ...[
          const SizedBox(width: 6),
          Text(
            'Closed',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.outline,
              fontSize: 10,
            ),
          ),
        ],
      ],
    );
  }
}

/// Banner shown across the Market tab while the price feed is paused: prices
/// on screen may be old, so the user is told not to rely on them.
class _PricesPausedBanner extends StatelessWidget {
  /// Constructs a [_PricesPausedBanner].
  const _PricesPausedBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'Prices paused — values shown may be out of date.',
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: scheme.onErrorContainer),
      ),
    );
  }
}
