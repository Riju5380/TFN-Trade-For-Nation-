import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

/// A horizontally scrolling strip with one small tile per page of a document,
/// used to jump to any page quickly.
///
/// The tile for the page being read is highlighted in green and bookmarked
/// pages carry a small saffron bookmark. A chip above the tiles switches
/// between all pages and only the bookmarked ones, which is how the reader
/// finds its saved pages.
///
/// When a [document] is given each tile shows a small picture of that page
/// (with its number on it); without one (tests, or while loading) the tiles
/// show just the page number.
class DocumentPageStrip extends StatefulWidget {
  /// How many pages the document has.
  final int total;

  /// The open document, used to draw page thumbnails. `null` = numbers only.
  final PdfDocument? document;

  /// The page being read (0-based).
  final int current;

  /// The bookmarked pages (0-based).
  final List<int> bookmarks;

  /// Whether only bookmarked pages are listed.
  final bool bookmarksOnly;

  /// Called when the "Bookmarked" chip is tapped.
  final VoidCallback onToggleBookmarksOnly;

  /// Called with the 0-based page when a tile is tapped.
  final ValueChanged<int> onSelect;

  /// Constructs a [DocumentPageStrip].
  const DocumentPageStrip({
    super.key,
    required this.total,
    this.document,
    required this.current,
    required this.bookmarks,
    required this.bookmarksOnly,
    required this.onToggleBookmarksOnly,
    required this.onSelect,
  });

  @override
  State<DocumentPageStrip> createState() => _DocumentPageStripState();
}

class _DocumentPageStripState extends State<DocumentPageStrip> {
  static const double _tileWidth = 58;
  static const double _tileGap = 8;
  static const double _padding = 16;

  final ScrollController _scroll = ScrollController();

  /// The pages listed: every page, or just the bookmarked ones.
  List<int> get _pages => widget.bookmarksOnly
      ? widget.bookmarks.where((p) => p < widget.total).toList()
      : List<int>.generate(widget.total, (i) => i);

  @override
  void initState() {
    super.initState();
    // Open with the current page in view.
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
  }

  @override
  void didUpdateWidget(DocumentPageStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current != widget.current ||
        oldWidget.bookmarksOnly != widget.bookmarksOnly) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Scrolls so the current page's tile sits in the middle of the strip.
  void _scrollToCurrent() {
    if (!_scroll.hasClients) return;
    final index = _pages.indexOf(widget.current);
    if (index < 0) return;
    final target = _padding +
        index * (_tileWidth + _tileGap) -
        (_scroll.position.viewportDimension - _tileWidth) / 2;
    _scroll.animateTo(
      target.clamp(0.0, _scroll.position.maxScrollExtent),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pages = _pages;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(_padding, 10, _padding, 6),
          child: Row(
            children: [
              Text(
                widget.bookmarksOnly ? 'Bookmarked pages' : 'All pages',
                style: theme.textTheme.bodySmall,
              ),
              const Spacer(),
              FilterChip(
                label: Text('Bookmarked (${widget.bookmarks.length})'),
                avatar: Icon(
                  Icons.bookmark_rounded,
                  size: 16,
                  color: colors.secondary,
                ),
                showCheckmark: false,
                selected: widget.bookmarksOnly,
                onSelected: (_) => widget.onToggleBookmarksOnly(),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 96,
          child: pages.isEmpty
              ? Center(
                  child: Text(
                    'No bookmarks yet. Tap the bookmark icon to save a page.',
                    style: theme.textTheme.bodySmall,
                  ),
                )
              : ListView.separated(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: _padding),
                  itemCount: pages.length,
                  separatorBuilder: (_, __) => const SizedBox(width: _tileGap),
                  itemBuilder: (context, index) {
                    final page = pages[index];
                    return _PageTile(
                      page: page,
                      width: _tileWidth,
                      document: widget.document,
                      isCurrent: page == widget.current,
                      isBookmarked: widget.bookmarks.contains(page),
                      onTap: () => widget.onSelect(page),
                    );
                  },
                ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// One page tile: a small picture of the page (or a plain box when there is
/// no document yet) with its number.
class _PageTile extends StatelessWidget {
  final int page;
  final double width;
  final PdfDocument? document;
  final bool isCurrent;
  final bool isBookmarked;
  final VoidCallback onTap;

  const _PageTile({
    required this.page,
    required this.width,
    required this.document,
    required this.isCurrent,
    required this.isBookmarked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: isCurrent,
      // The label replaces the tile's visible number, so a screen reader says
      // "Page 2" once instead of "Page 2, 2".
      excludeSemantics: true,
      label: 'Page ${page + 1}${isBookmarked ? ', bookmarked' : ''}',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: width,
          decoration: BoxDecoration(
            color: isCurrent
                ? colors.primaryContainer
                : colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isCurrent ? colors.primary : colors.outlineVariant,
              width: isCurrent ? 2 : 1,
            ),
          ),
          child: Stack(
            children: [
              if (document != null)
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: PdfPageView(
                      document: document,
                      pageNumber: page + 1,
                      maximumDpi: 72,
                      decoration: const BoxDecoration(color: Colors.white),
                    ),
                  ),
                ),
              // The number: centered when there is no picture, otherwise on a
              // small dark chip at the bottom of the thumbnail.
              Align(
                alignment: document == null
                    ? Alignment.center
                    : Alignment.bottomCenter,
                child: Container(
                  margin: EdgeInsets.only(bottom: document == null ? 0 : 3),
                  padding: document == null
                      ? EdgeInsets.zero
                      : const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: document == null
                      ? null
                      : BoxDecoration(
                          color: isCurrent
                              ? colors.primary
                              : const Color(0xB3000000),
                          borderRadius: BorderRadius.circular(6),
                        ),
                  child: Text(
                    '${page + 1}',
                    style: TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 12,
                      fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                      color: document != null
                          ? (isCurrent ? colors.onPrimary : Colors.white)
                          : (isCurrent ? colors.primary : colors.onSurface),
                    ),
                  ),
                ),
              ),
              if (isBookmarked)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Icon(
                    Icons.bookmark_rounded,
                    size: 14,
                    color: colors.secondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
