/// Detailed view screen for a single news article in TFN (Trade For Nation).
///
/// Renders whatever fields the backend actually returned — image, category,
/// and published date are all optional per `NEWS_API_APP_DEVELOPER_GUIDE.md`,
/// so every part of this screen falls back gracefully instead of assuming
/// they're present.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../models/news_model.dart';
import '../providers/news_filter_provider.dart';

/// Detail screen displaying full content for a selected [News] article, with
/// a left/right swipe to move to the next/previous article in the list the
/// user was browsing (whatever [filteredNewsProvider] currently holds — the
/// same search/category-filtered list the feed screen shows).
///
/// Receives the initially-tapped [news] article via the router's `extra`
/// (there is no `GET /news/{id}` endpoint to re-fetch a single article by
/// id) purely to locate its starting position in that list — everything
/// rendered afterward comes from the live provider, not a snapshot.
class NewsDetailScreen extends ConsumerStatefulWidget {
  /// The article that was tapped to open this screen.
  final News news;

  /// Constructs a [NewsDetailScreen] widget.
  const NewsDetailScreen({
    super.key,
    required this.news,
  });

  @override
  ConsumerState<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends ConsumerState<NewsDetailScreen> {
  late final PageController _pageController;

  /// Tracks which article is currently visible, so the top bar's title row
  /// updates as the user swipes — starts at the tapped article's own index.
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    // The starting page is fixed once, at open time — a `PageController`
    // can't retarget its `initialPage` later, and the list isn't expected
    // to change while this screen is open (search/category controls live
    // on the feed screen underneath, not here).
    final articles = ref.read(filteredNewsProvider);
    final startIndex = articles.indexWhere((item) => item.id == widget.news.id);
    _currentIndex = startIndex == -1 ? 0 : startIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final articles = ref.watch(filteredNewsProvider);
    final currentTitle = articles.isEmpty || _currentIndex >= articles.length
        ? widget.news.title
        : articles[_currentIndex].title;

    return Scaffold(
      appBar: TfnAppBar(pageTitle: currentTitle),
      // A near-empty list would only happen if the underlying feed cleared
      // out from under this screen — fall back to just the tapped article
      // rather than showing a blank swipe view.
      body: articles.isEmpty
          ? _NewsDetailBody(news: widget.news)
          : PageView.builder(
              controller: _pageController,
              itemCount: articles.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) =>
                  _NewsDetailBody(news: articles[index]),
            ),
    );
  }
}

/// The scrollable content for one article: image (if present), category
/// badge (if present), title, published date, and full body text.
class _NewsDetailBody extends StatelessWidget {
  final News news;

  const _NewsDetailBody({required this.news});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final primaryColor = colorScheme.primary;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (news.imageUrl != null) _buildImage(context),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (news.category != null) ...[
                  _buildCategoryBadge(context, primaryColor),
                  const SizedBox(height: 8.0),
                ],
                Text(
                  news.title,
                  style: const TextStyle(
                    fontSize: 20.0,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10.0),
                Row(
                  children: [
                    Icon(Icons.access_time,
                        size: 14.0, color: Colors.grey[600]),
                    const SizedBox(width: 4.0),
                    Text(
                      _formatDate(news.publishedAt),
                      style: TextStyle(
                        fontSize: 12.0,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24.0, thickness: 1.0),
                Text(
                  news.content,
                  style: TextStyle(
                    fontSize: 15.0,
                    height: 1.6,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Renders [News.imageUrl] — only called when it's non-null.
  Widget _buildImage(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Image.network(
        news.imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: Colors.grey[300],
          child: const Center(
            child: Icon(Icons.broken_image, size: 48, color: Colors.grey),
          ),
        ),
      ),
    );
  }

  /// Builds a pill badge for [News.category] — only called when non-null.
  Widget _buildCategoryBadge(BuildContext context, Color primaryColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Text(
        news.category!,
        style: TextStyle(
          fontSize: 12.0,
          fontWeight: FontWeight.bold,
          color: primaryColor,
        ),
      ),
    );
  }

  /// Formats [publishedAt] into a readable date/time string, falling back
  /// to "Date unavailable" for the documented `null` edge case rather than
  /// crashing a date parser.
  String _formatDate(DateTime? publishedAt) {
    if (publishedAt == null) return 'Date unavailable';
    return '${publishedAt.day}/${publishedAt.month}/${publishedAt.year} at '
        '${publishedAt.hour.toString().padLeft(2, '0')}:'
        '${publishedAt.minute.toString().padLeft(2, '0')}';
  }
}
