/// Detailed view screen for a single news article in TFN (Trade For Nation).
///
/// Renders whatever fields the backend actually returned — image, category,
/// and published date are all optional per `docs/NEWS_GUIDE.md`,
/// so every part of this screen falls back gracefully instead of assuming
/// they're present.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/app_banner.dart';
import '../models/news_model.dart';
import '../providers/news_filter_provider.dart';
import '../utils/news_format.dart';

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

  /// Tracks which article is currently visible, so the "3 / 12" pager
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

  /// Slides to the page [delta] away (-1 previous, +1 next).
  void _go(int delta) {
    _pageController.animateToPage(
      _currentIndex + delta,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final articles = ref.watch(filteredNewsProvider);

    return Scaffold(
      // A near-empty list would only happen if the underlying feed cleared
      // out from under this screen — fall back to just the tapped article
      // rather than showing a blank swipe view.
      body: articles.isEmpty
          ? _NewsDetailBody(news: widget.news)
          : Stack(
              children: [
                PageView.builder(
                  controller: _pageController,
                  itemCount: articles.length,
                  onPageChanged: (index) =>
                      setState(() => _currentIndex = index),
                  itemBuilder: (context, index) =>
                      _NewsDetailBody(news: articles[index]),
                ),
                if (articles.length > 1)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 24 + MediaQuery.paddingOf(context).bottom,
                    child: Center(
                      child: _PagerPill(
                        position: _currentIndex + 1,
                        total: articles.length,
                        onPrevious: _currentIndex > 0 ? () => _go(-1) : null,
                        onNext: _currentIndex < articles.length - 1
                            ? () => _go(1)
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// The small floating "‹ 3 / 12 ›" control that makes it obvious you can move
/// between stories (swiping still works too).
class _PagerPill extends StatelessWidget {
  final int position;
  final int total;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  const _PagerPill({
    required this.position,
    required this.total,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? colors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Previous story',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '$position / $total',
              style: TextStyle(
                fontFamily: 'JetBrainsMono',
                fontSize: 13,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next story',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

/// The scrollable content for one article: a collapsing picture (or the
/// default TFN banner) with a round back button, then category, headline,
/// date and reading time, and the full text.
class _NewsDetailBody extends StatelessWidget {
  final News news;

  const _NewsDetailBody({required this.news});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final category = news.category;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          automaticallyImplyLeading: false,
          expandedHeight: 260,
          leadingWidth: 64,
          backgroundColor: theme.scaffoldBackgroundColor,
          surfaceTintColor: Colors.transparent,
          leading: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Center(
              child: Tooltip(
                message: 'Back',
                child: Material(
                  color: Colors.black45,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.arrow_back_rounded,
                          color: Colors.white, size: 22),
                    ),
                  ),
                ),
              ),
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(
            collapseMode: CollapseMode.pin,
            background: Stack(
              fit: StackFit.expand,
              children: [
                AppBannerImage(imageUrl: news.imageUrl),
                // Keeps the back button readable on any picture.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.center,
                      colors: [Color(0x66000000), Color(0x00000000)],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            // The bottom gap keeps the last lines clear of the pager pill.
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (category != null) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      category,
                      style: TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 11,
                        color: colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Text(
                  news.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 25,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _MetaItem(
                      icon: Icons.access_time,
                      text: newsFullDate(news.publishedAt),
                    ),
                    _MetaItem(
                      icon: Icons.menu_book_outlined,
                      text: '${readMinutes(news)} min read',
                    ),
                  ],
                ),
                Divider(height: 36, color: colors.outlineVariant),
                Text(
                  news.content,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 16,
                    height: 1.7,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// An icon followed by a short muted line of text (date, reading time).
class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: muted),
        const SizedBox(width: 6),
        Text(text, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
      ],
    );
  }
}
