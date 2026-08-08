/// News feed screen for TFN (Trade For Nation).
///
/// Displays a scrollable list of financial news items with topic category badges
/// (e.g. "RBI Policy", "Forex") and a small play-icon overlay for video items.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/news_model.dart';
import '../providers/news_filter_provider.dart';

/// Screen displaying the main news feed (Bottom nav tab index 4).
///
/// Provides client-side search by headline/description and dynamic category
/// chip filtering above the feed using [newsFilterProvider] and [filteredNewsProvider].
class NewsScreen extends ConsumerStatefulWidget {
  /// Constructs a [NewsScreen] widget.
  const NewsScreen({super.key});

  @override
  ConsumerState<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends ConsumerState<NewsScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filterState = ref.watch(newsFilterProvider);
    final categories = ref.watch(newsCategoriesProvider);
    final filteredNews = ref.watch(filteredNewsProvider);

    // Keep controller text in sync with provider state if cleared externally
    if (_searchController.text != filterState.searchQuery) {
      _searchController.value = TextEditingValue(
        text: filterState.searchQuery,
        selection:
            TextSelection.collapsed(offset: filterState.searchQuery.length),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchBar(context),
            _buildCategoryChipsRow(
                context, categories, filterState.selectedCategory),
            Expanded(
              child: filteredNews.isEmpty
                  ? const Center(
                      child: Text(
                        'No news items match your search or filter.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12.0),
                      itemCount: filteredNews.length,
                      itemBuilder: (context, index) {
                        final item = filteredNews[index];
                        return NewsCard(
                          news: item,
                          onTap: () {
                            context.push('/news/detail', extra: item);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the search [TextField] input bar.
  ///
  /// Filters news items by matching [title] and [description] as the user types.
  Widget _buildSearchBar(BuildContext context) {
    final filterState = ref.watch(newsFilterProvider);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 6.0),
      child: TextField(
        controller: _searchController,
        style: theme.textTheme.bodyMedium,
        onChanged: (query) {
          ref.read(newsFilterProvider.notifier).setSearchQuery(query);
        },
        decoration: InputDecoration(
          hintText: 'Search news by title or description...',
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: filterState.searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    ref.read(newsFilterProvider.notifier).clearSearch();
                  },
                )
              : null,
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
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
    );
  }

  /// Builds a horizontally scrollable row of dynamic category filter chips.
  ///
  /// Includes an "All" chip plus one chip per distinct category in [categories].
  Widget _buildCategoryChipsRow(
    BuildContext context,
    List<String> categories,
    String? selectedCategory,
  ) {
    return SizedBox(
      height: 34.0,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: _CompactFilterChip(
              label: 'All',
              selected: selectedCategory == null,
              onSelected: () =>
                  ref.read(newsFilterProvider.notifier).selectCategory(null),
            ),
          ),
          for (final category in categories)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: _CompactFilterChip(
                label: category,
                selected: selectedCategory == category,
                onSelected: () => ref
                    .read(newsFilterProvider.notifier)
                    .selectCategory(category),
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact category filter chip — slimmer than the default [FilterChip]
/// chrome (tighter padding, shrink-wrapped tap target) so the filter row
/// takes less vertical space above the news feed.
class _CompactFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _CompactFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: theme.colorScheme.primaryContainer,
      checkmarkColor: theme.colorScheme.primary,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
    );
  }
}

/// A card widget representing a single news article in the feed.
///
/// Displays category topic badges as primary labels, titles, description previews,
/// formatted timestamps, and a small play icon overlay for video format items.
class NewsCard extends StatelessWidget {
  /// The [News] item data to display.
  final News news;

  /// Callback executed when the card is tapped.
  final VoidCallback onTap;

  /// Constructs a [NewsCard] widget.
  const NewsCard({
    super.key,
    required this.news,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (news.type != NewsType.description && news.thumbnailUrl != null)
              _buildThumbnailHeader(context),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCategoryBadge(context),
                  const SizedBox(height: 6.0),
                  Text(
                    news.title,
                    style: const TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    news.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.0,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    _formatDate(news.publishedDate),
                    style: TextStyle(
                      fontSize: 11.0,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the thumbnail container for video and image news types.
  ///
  /// For [NewsType.video], places a small play-icon overlay in the bottom-right corner.
  /// Image and description types receive no format icon indicators.
  Widget _buildThumbnailHeader(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            news.thumbnailUrl!,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: Colors.grey[300],
              child:
                  const Icon(Icons.broken_image, size: 48, color: Colors.grey),
            ),
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                color: Colors.grey[200],
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2.0),
                ),
              );
            },
          ),
          if (news.type == NewsType.video)
            Positioned(
              bottom: 8.0,
              right: 8.0,
              child: Container(
                padding: const EdgeInsets.all(6.0),
                decoration: const BoxDecoration(
                  color: Color(0xB3000000),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 20.0,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Builds a pill badge displaying the news item's topic [news.category].
  Widget _buildCategoryBadge(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Text(
        news.category,
        style: TextStyle(
          fontSize: 11.0,
          fontWeight: FontWeight.bold,
          color: primaryColor,
        ),
      ),
    );
  }

  /// Formats a [DateTime] into a human-readable relative time string.
  String _formatDate(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} mins ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else {
      return '${difference.inDays} days ago';
    }
  }
}
