import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// The "All pages" panel above the document's bottom bar: a horizontal strip
/// of numbered page thumbnails (the current page has a green border and badge),
/// plus a "Bookmarked" chip that narrows the strip to bookmarked pages and a
/// "Highlights" chip that opens the highlights list.
///
/// The panel draws the layout only: the thumbnails themselves come from
/// [thumbnailBuilder], so it can be tested without a PDF engine.
class DocumentPagesPanel extends StatefulWidget {
  /// Total number of pages in the document.
  final int pageCount;

  /// The page currently on screen (1-based).
  final int currentPage;

  /// Page numbers the learner bookmarked.
  final List<int> bookmarkedPages;

  /// How many highlights the learner has made in this document.
  final int highlightCount;

  /// Whether bookmarks and highlights are available (they are not for
  /// documents outside a course, such as a certificate).
  final bool marksEnabled;

  /// Called with a page number when its thumbnail is tapped.
  final ValueChanged<int> onGoToPage;

  /// Called when the "Highlights" chip is tapped.
  final VoidCallback onShowHighlights;

  /// Builds the thumbnail picture for a page number.
  final Widget Function(int page) thumbnailBuilder;

  /// Constructs a [DocumentPagesPanel].
  const DocumentPagesPanel({
    super.key,
    required this.pageCount,
    required this.currentPage,
    required this.bookmarkedPages,
    required this.highlightCount,
    required this.marksEnabled,
    required this.onGoToPage,
    required this.onShowHighlights,
    required this.thumbnailBuilder,
  });

  @override
  State<DocumentPagesPanel> createState() => _DocumentPagesPanelState();
}

class _DocumentPagesPanelState extends State<DocumentPagesPanel> {
  /// Width of one thumbnail plus the gap after it.
  static const double _slot = 108;

  late final ScrollController _scroll;

  /// When `true`, only bookmarked pages are listed.
  bool _onlyBookmarked = false;

  @override
  void initState() {
    super.initState();
    // Start with the current page near the left edge.
    _scroll = ScrollController(
      initialScrollOffset: ((widget.currentPage - 1) * _slot - _slot)
          .clamp(0.0, double.infinity),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// The page numbers currently listed, honouring the Bookmarked filter.
  List<int> get _pages => _onlyBookmarked
      ? ([...widget.bookmarkedPages]..sort())
      : List<int>.generate(widget.pageCount, (i) => i + 1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pages = _pages;

    return Container(
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 8),
      color: scheme.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text('All pages', style: theme.textTheme.titleMedium),
                const Spacer(),
                if (widget.marksEnabled) ...[
                  _MarkChip(
                    icon: Icons.bookmark_rounded,
                    label: 'Bookmarked (${widget.bookmarkedPages.length})',
                    selected: _onlyBookmarked,
                    onTap: () =>
                        setState(() => _onlyBookmarked = !_onlyBookmarked),
                  ),
                  const SizedBox(width: 8),
                  _MarkChip(
                    icon: Icons.format_color_fill_rounded,
                    label: 'Highlights (${widget.highlightCount})',
                    selected: false,
                    onTap: widget.onShowHighlights,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 150,
            child: pages.isEmpty
                ? Center(
                    child: Text(
                      'No bookmarked pages yet. Tap the bookmark icon at the '
                      'top to save the page you are on.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: pages.length,
                    itemBuilder: (context, index) {
                      final page = pages[index];
                      return _Thumbnail(
                        page: page,
                        selected: page == widget.currentPage,
                        bookmarked: widget.bookmarkedPages.contains(page),
                        onTap: () => widget.onGoToPage(page),
                        child: widget.thumbnailBuilder(page),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// One thumbnail with its number badge.
class _Thumbnail extends StatelessWidget {
  final int page;
  final bool selected;
  final bool bookmarked;
  final VoidCallback onTap;
  final Widget child;

  const _Thumbnail({
    required this.page,
    required this.selected,
    required this.bookmarked,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Semantics(
        button: true,
        label: 'Page $page',
        child: GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: 96,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color:
                            selected ? scheme.primary : scheme.outlineVariant,
                        width: selected ? 2.5 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: child,
                    ),
                  ),
                ),
                if (bookmarked)
                  Positioned(
                    top: -2,
                    right: 6,
                    child: Icon(Icons.bookmark_rounded,
                        size: 22, color: AppTheme.goldFor(context)),
                  ),
                Positioned(
                  bottom: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color:
                            selected ? scheme.primary : const Color(0xFF4A524D),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        '$page',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small pill button (icon + label) in the panel header.
class _MarkChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MarkChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primaryContainer
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 18,
                color: selected
                    ? scheme.onPrimaryContainer
                    : AppTheme.goldFor(context)),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: selected
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
