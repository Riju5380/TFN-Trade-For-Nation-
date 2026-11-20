/// News feed screen for TFN (Trade For Nation).
///
/// Displays a paginated, server-backed list of approved news articles, with
/// category filter chips (always a fresh network fetch) and a search bar
/// that filters only the article(s) already loaded — see
/// `NEWS_API_APP_DEVELOPER_GUIDE.md`, which has no backend search endpoint.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/tfn_empty_state.dart';
import '../../../core/widgets/tfn_search_field.dart';
import '../models/news_model.dart';
import '../providers/news_filter_provider.dart';
import '../providers/news_provider.dart';
import '../widgets/news_category_chips.dart';
import '../widgets/news_list_tile.dart';

/// Screen displaying the main news feed (Bottom nav tab index 3).
class NewsScreen extends ConsumerStatefulWidget {
  /// Constructs a [NewsScreen] widget.
  const NewsScreen({super.key});

  @override
  ConsumerState<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends ConsumerState<NewsScreen> {
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Requests the next page once the user scrolls within 200px of the
  /// bottom. [NewsFeedNotifier.loadMore] is itself a no-op while a fetch is
  /// already in flight or once there's no next page, so this can fire on
  /// every scroll frame near the bottom without extra guarding here.
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(newsFeedProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final feedState = ref.watch(newsFeedProvider);
    final searchQuery = ref.watch(newsSearchProvider);
    final filteredNews = ref.watch(filteredNewsProvider);

    // Keep the controller text in sync with provider state if cleared
    // externally.
    if (_searchController.text != searchQuery) {
      _searchController.value = TextEditingValue(
        text: searchQuery,
        selection: TextSelection.collapsed(offset: searchQuery.length),
      );
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(newsFeedProvider.notifier).refresh(),
        child: CustomScrollView(
          controller: _scrollController,
          // Keeps pull-to-refresh working even when the feed's sliver(s)
          // don't fill the screen (loading/error/empty states).
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  _buildSearchBar(context, searchQuery, feedState.hasNextPage),
                  const NewsCategoryChips(),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            ..._buildFeedSlivers(context, feedState, filteredNews, searchQuery),
          ],
        ),
      ),
    );
  }

  /// Builds the search box, plus a small hint (shown only while a search is
  /// active and more pages exist) clarifying that search only covers
  /// articles already loaded — there is no backend `?q=` endpoint to search
  /// the rest.
  Widget _buildSearchBar(
    BuildContext context,
    String searchQuery,
    bool hasMoreToLoad,
  ) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TfnSearchField(
            controller: _searchController,
            hint: 'Search news',
            onChanged: (query) =>
                ref.read(newsSearchProvider.notifier).setQuery(query),
            onCleared: () => ref.read(newsSearchProvider.notifier).clear(),
          ),
          if (searchQuery.isNotEmpty && hasMoreToLoad)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 6),
              child: Text(
                'Searching articles loaded so far — scroll down to load more.',
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  /// Builds the feed body's sliver(s): a spinner on first load, an inline
  /// error with a retry button if the initial load failed, an empty-state
  /// message, or the article list with an infinite-scroll footer loader —
  /// as slivers so the search bar/chips above scroll away with the feed
  /// instead of staying fixed.
  List<Widget> _buildFeedSlivers(
    BuildContext context,
    NewsFeedState feedState,
    List<News> filteredNews,
    String searchQuery,
  ) {
    if (feedState.isLoading && feedState.articles.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    if (feedState.error != null && feedState.articles.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: TfnEmptyState(
            icon: Icons.cloud_off_rounded,
            title: "Couldn't load news",
            message: feedState.error!,
            actionLabel: 'Retry',
            onAction: () => ref.read(newsFeedProvider.notifier).loadInitial(),
          ),
        ),
      ];
    }

    // A `200 OK` with an empty `data: []` is a valid, expected response (a
    // category with nothing published yet, or a search that matches nothing
    // loaded so far) — not an error.
    if (filteredNews.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: TfnEmptyState(
            icon: Icons.newspaper_rounded,
            title: searchQuery.isNotEmpty ? 'No matches' : 'No news yet',
            message: searchQuery.isNotEmpty
                ? 'No loaded articles match "$searchQuery".'
                : 'No news articles right now.',
          ),
        ),
      ];
    }

    final scheme = Theme.of(context).colorScheme;

    return [
      SliverPadding(
        // Bottom padding keeps the last row clear of the floating nav bar.
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              if (index >= filteredNews.length) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.0),
                  child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2.0)),
                );
              }
              final item = filteredNews[index];
              return Column(
                children: [
                  NewsListTile(
                    news: item,
                    onTap: () => context.push('/news/detail', extra: item),
                  ),
                  if (index < filteredNews.length - 1)
                    Divider(color: scheme.outlineVariant),
                ],
              );
            },
            childCount: filteredNews.length + (feedState.isLoadingMore ? 1 : 0),
          ),
        ),
      ),
    ];
  }
}
