/// Market tab screen (Bottom nav tab index 2).
///
/// Hosts the internal header — a search bar plus pinned "Orders" and
/// "Portfolio" round icon buttons (not part of the swipeable tabs) — and a
/// horizontally swipeable tab selector switching between 5 sections:
/// Watchlist, Futures, Options, IPOs, Commodity. See REQUIREMENTS.md §2b for
/// the confirmed layout this implements. No own AppBar — the shell's
/// DynamicTopBar (Wallet + Profile) already renders above this.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/market_search_provider.dart';
import '../../providers/market_tab_provider.dart';
import 'commodity_screen.dart';
import 'futures_screen.dart';
import 'ipo_screen.dart';
import 'options_screen.dart';
import 'watchlist_screen.dart';

/// Hosts the search bar, pinned Orders/Portfolio buttons, and the
/// Watchlist/Futures/Options/IPOs/Commodity sub-tabs.
class MarketScreen extends ConsumerStatefulWidget {
  /// Constructs a [MarketScreen] widget.
  const MarketScreen({super.key});

  @override
  ConsumerState<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends ConsumerState<MarketScreen>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _searchController;
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();

    // If a jump request was already pending BEFORE this screen ever
    // existed (e.g. Home's "IPOs" quick action, on the very first visit to
    // Market this session), ref.listen below won't catch it — listen only
    // fires on a CHANGE after it's registered, not the value already set.
    // Read it directly here so the very first mount still opens the right
    // tab, then clear it once mounted so it doesn't get consumed twice.
    final pendingTab = ref.read(marketTabRequestProvider);
    _tabController =
        TabController(length: 5, vsync: this, initialIndex: pendingTab ?? 0);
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

  @override
  Widget build(BuildContext context) {
    final searchQuery = ref.watch(marketSearchQueryProvider);

    // Keep controller text in sync with provider state if cleared externally.
    if (_searchController.text != searchQuery) {
      _searchController.value = TextEditingValue(
        text: searchQuery,
        selection: TextSelection.collapsed(offset: searchQuery.length),
      );
    }

    // Home's "IPOs" quick action (or any other external caller) can jump
    // straight to a specific sub-tab by setting marketTabRequestProvider —
    // this listener animates to it and clears the request so it doesn't
    // fire again on its own. Using ref.listen (not watch) means this only
    // runs on an actual new request, not every rebuild.
    ref.listen<int?>(marketTabRequestProvider, (previous, requestedTab) {
      if (requestedTab != null) {
        _tabController.animateTo(requestedTab);
        ref.read(marketTabRequestProvider.notifier).state = null;
      }
    });

    return Scaffold(
      body: Column(
        children: [
          _buildInternalHeader(context, searchQuery),
          SizedBox(
            height: 36.0,
            child: Material(
              color: Colors.transparent,
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                labelStyle: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(fontWeight: FontWeight.w600),
                unselectedLabelStyle: Theme.of(context).textTheme.bodySmall,
                indicatorWeight: 2.0,
                tabs: const [
                  Tab(text: 'Watchlist'),
                  Tab(text: 'Futures'),
                  Tab(text: 'Options'),
                  Tab(text: 'IPOs'),
                  Tab(text: 'Commodity'),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                WatchlistScreen(),
                FuturesScreen(),
                OptionsScreen(),
                IpoScreen(),
                CommodityScreen(),
              ],
            ),
          ),
        ],
      ),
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
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14.0, vertical: 4.0),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24.0),
          borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24.0),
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
      color: colorScheme.surfaceContainerHigh,
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, size: 20),
        tooltip: tooltip,
        color: colorScheme.onSurfaceVariant,
        onPressed: onPressed,
      ),
    );
  }
}
