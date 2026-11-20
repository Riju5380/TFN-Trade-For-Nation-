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
import '../models/news_model.dart';
import '../providers/news_filter_provider.dart';
import '../providers/news_provider.dart';
import '../widgets/news_card.dart';
import '../widgets/news_category_chips.dart';

/// Screen displaying the main news feed (Bottom nav tab index 4).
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
    // externally (e.g. the clear button below).
    if (_searchController.text != searchQuery) {
      _searchController.value = TextEditingValue(
        text: searchQuery,
        selection: TextSelection.collapsed(offset: searchQuery.length),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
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
                    const SizedBox(height: 6.0),
                  ],
                ),
              ),
              ..._buildFeedSlivers(context, feedState, filteredNews, searchQuery),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the search [TextField] input bar, plus a small hint (shown only
  /// while more pages exist) clarifying that search only covers articles
  /// already loaded — there is no backend `?q=` endpoint to search the rest.
  Widget _buildSearchBar(
    BuildContext context,
    String searchQuery,
    bool hasMoreToLoad,
  ) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            style: theme.textTheme.bodyMedium,
            onChanged: (query) =>
                ref.read(newsSearchProvider.notifier).setQuery(query),
            decoration: InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14.0, vertical: 4.0),
              hintText: 'Search loaded articles by title or content...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        ref.read(newsSearchProvider.notifier).clear();
                      },
                    )
                  : null,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24.0),
                borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24.0),
                borderSide:
                    BorderSide(color: theme.colorScheme.primary, width: 1.5),
              ),
            ),
          ),
          if (searchQuery.isNotEmpty && hasMoreToLoad)
            Padding(
              padding: const EdgeInsets.only(top: 4.0, left: 4.0),
              child: Text(
                'Searching articles loaded so far — scroll down to load more.',
                style: TextStyle(fontSize: 11.0, color: Colors.grey[600]),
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
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  feedState.error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 12.0),
                OutlinedButton(
                  onPressed: () =>
                      ref.read(newsFeedProvider.notifier).loadInitial(),
                  child: const Text('Retry'),
                ),
              ],
            ),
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
          child: Center(
            child: Text(
              searchQuery.isNotEmpty
                  ? 'No loaded articles match "$searchQuery".'
                  : 'No news articles right now.',
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.all(12.0),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              if (index >= filteredNews.length) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.0),
                  child:
                      Center(child: CircularProgressIndicator(strokeWidth: 2.0)),
                );
              }
              final item = filteredNews[index];
              return NewsCard(
                news: item,
                onTap: () => context.push('/news/detail', extra: item),
              );
            },
            childCount: filteredNews.length + (feedState.isLoadingMore ? 1 : 0),
          ),
        ),
      ),
    ];
  }
}
