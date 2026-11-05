/// PDF document viewer screen for TFN (Trade For Nation).
///
/// Opens a "PDF"/"Documents" module content item's `document_url`, or a
/// certificate's `file_url` (§9.3 — "a direct link to the rendered PDF",
/// functionally identical to a document content item, so this screen is
/// reused for both rather than adding a separate `url_launcher` dependency).
/// The file is downloaded as bytes first (the URL is not handed to the
/// viewer), and the screen tracks whether the user has reached the
/// document's last page, to gate the module's "mark complete" button/checkbox
/// (see `course_detail_provider.dart`'s `markContentConsumed`).
///
/// Rendered with `pdfrx`, which (unlike the `flutter_pdfview` used before) can
/// read a page's text: that is what makes in-document search with highlighted
/// matches, page thumbnails and text selection possible.
///
/// Reader features: search with highlighted matches and next/previous, a
/// page counter that opens a strip of page thumbnails to jump anywhere,
/// previous/next, a reading progress bar, one-tap bookmarks, night reading
/// mode, remembering the last page read, a faint watermark and
/// screenshot/recording blocking (release builds, Android). Bookmarks, last
/// page and the night setting are stored on the phone only. Not offered yet:
/// saving your own text highlights and notes.
library;

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:pdfrx/pdfrx.dart';
import '../../../core/security/secure_screen.dart';
import '../../../core/storage/study_storage.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/course_content_args.dart';
import '../providers/course_detail_provider.dart';
import '../providers/document_study_provider.dart';
import '../providers/study_activity_provider.dart';
import '../utils/study_time_ticker.dart';
import '../widgets/document_page_strip.dart';
import '../widgets/document_search_bar.dart';
import '../widgets/mark_module_complete_button.dart';
import '../widgets/premium_badge.dart';

/// Color matrix that inverts colors, giving "night reading" (white page ->
/// black page, black text -> white text).
const ColorFilter _kInvertFilter = ColorFilter.matrix(<double>[
  -1, 0, 0, 0, 255, //
  0, -1, 0, 0, 255, //
  0, 0, -1, 0, 255, //
  0, 0, 0, 1, 0, //
]);

/// A color filter that changes nothing (day reading).
const ColorFilter _kNoFilter = ColorFilter.mode(
  Colors.transparent,
  BlendMode.dst,
);

/// Displays [args.title] with a reading toolbar above a [PdfViewer] for
/// [args.url]'s downloaded bytes.
class DocumentViewerScreen extends ConsumerStatefulWidget {
  /// The document to display, and (if this came from a module) which
  /// module to offer marking complete.
  final CourseContentArgs args;

  /// Constructs a [DocumentViewerScreen] for the given [args].
  const DocumentViewerScreen({super.key, required this.args});

  @override
  ConsumerState<DocumentViewerScreen> createState() =>
      _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends ConsumerState<DocumentViewerScreen> {
  Uint8List? _bytes;
  String? _error;

  /// Study storage, read once in [initState]. Kept as a field because using
  /// `ref` while the screen is being torn down throws (see the video screen).
  late final StudyStorage _storage;

  /// Counts the time this document is open toward today's study time (and
  /// so the streak and weekly goal). Only lesson documents count — a
  /// certificate PDF has no content id.
  late final StudyTimeTicker _studyTicker;

  final PdfViewerController _pdf = PdfViewerController();

  /// Finds text in the document and paints the matches on the pages.
  ///
  /// Created only once the viewer reports it is ready: it needs the open
  /// document at construction, and creating it earlier (while the first frame
  /// is built) crashed with "Null check operator used on a null value".
  PdfTextSearcher? _searcher;

  /// The open document, once the viewer is ready (used for thumbnails).
  PdfDocument? _document;

  /// The page being read (0-based) and the document's page count (0 until the
  /// viewer is ready).
  int _page = 0;
  int _total = 0;

  /// The page to open on (the last page read last time).
  int _startPage = 0;

  bool _night = false;

  /// Whether the strip of page thumbnails is showing, and whether it is
  /// limited to bookmarked pages.
  bool _stripOpen = false;
  bool _stripBookmarksOnly = false;

  /// Whether the search bar is showing, and its text.
  bool _searching = false;
  final TextEditingController _searchText = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  /// Latches once the last page has been reached, so
  /// [_markConsumedIfLastPage] only calls `markContentConsumed` once.
  bool _hasFinished = false;

  /// This document's content id, or `null` for a certificate PDF (which has
  /// no study data to remember).
  int? get _contentId => widget.args.contentId;

  @override
  void initState() {
    super.initState();
    SecureScreen.enable();
    _storage = ref.read(studyStorageProvider);
    _studyTicker = StudyTimeTicker(
      activity: ref.read(studyActivityProvider.notifier),
      // "Open" means the document has actually loaded on screen.
      isStudying: () => mounted && _contentId != null && _document != null,
    )..start();
    _begin();
  }

  /// Reads the remembered page and night setting, then downloads the file.
  Future<void> _begin() async {
    final contentId = _contentId;
    if (contentId != null) {
      _startPage = await readLastPage(_storage, contentId) ?? 0;
      _page = _startPage;
    }
    _night = await readNightMode(_storage);
    if (!mounted) return;
    await _download();
  }

  Future<void> _download() async {
    setState(() => _error = null);
    try {
      final response = await http.get(Uri.parse(widget.args.url));
      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}');
      }
      if (!mounted) return;
      setState(() => _bytes = response.bodyBytes);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load this document.');
    }
  }

  @override
  void dispose() {
    _searcher?.removeListener(_onSearchChanged);
    _searcher?.dispose();
    _searchText.dispose();
    _searchFocus.dispose();
    _studyTicker.stop();
    SecureScreen.disable();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // Viewer callbacks
  // ---------------------------------------------------------------------

  /// Called when the viewer has opened the document.
  void _onViewerReady(PdfDocument document, PdfViewerController controller) {
    // Can be called during a build, so update state afterwards.
    Future.microtask(() {
      if (!mounted) return;
      _searcher ??= PdfTextSearcher(controller)..addListener(_onSearchChanged);
      setState(() {
        _document = document;
        _total = document.pages.length;
      });
    });
  }

  /// Called by the viewer whenever the visible page changes ([pageNumber] is
  /// 1-based). Remembers the page and checks for the end of the document.
  void _onPageChanged(int? pageNumber) {
    if (pageNumber == null || !mounted) return;
    final page = pageNumber - 1;
    setState(() => _page = page);
    final contentId = _contentId;
    if (contentId != null) writeLastPage(_storage, contentId, page);
    if (_total > 0) _markConsumedIfLastPage(page, _total);
  }

  /// Paints the search highlights on a page. Safe before the searcher exists
  /// (it is created once the viewer is ready): there is simply nothing to
  /// paint yet.
  void _paintSearchMatches(Canvas canvas, Rect pageRect, PdfPage page) {
    _searcher?.pageTextMatchPaintCallback(canvas, pageRect, page);
  }

  /// Moves to the next or previous search match, then refreshes the "3 of 12"
  /// status. The searcher scrolls to the match but does not announce that the
  /// active match changed, so the screen has to rebuild itself.
  Future<void> _stepMatch({required bool next}) async {
    final searcher = _searcher;
    if (searcher == null) return;
    if (next) {
      await searcher.goToNextMatch();
    } else {
      await searcher.goToPrevMatch();
    }
    if (mounted) setState(() {});
  }

  /// Search results changed (progress, new matches, next/previous match).
  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  // ---------------------------------------------------------------------
  // Reading actions
  // ---------------------------------------------------------------------

  /// Goes to [page] (0-based), clamped to the document.
  void _goTo(int page) {
    if (_total == 0 || !_pdf.isReady) return;
    _pdf.goToPage(pageNumber: page.clamp(0, _total - 1) + 1);
  }

  /// Opens or closes the strip of page thumbnails.
  void _toggleStrip() {
    if (_total == 0) return;
    setState(() => _stripOpen = !_stripOpen);
  }

  /// Closes the page strip and returns to normal reading.
  void _closeStrip() {
    if (_stripOpen) setState(() => _stripOpen = false);
  }

  /// Switches night reading (inverted colors) on or off and remembers it.
  void _toggleNight() {
    setState(() => _night = !_night);
    writeNightMode(_storage, _night);
  }

  /// Opens the search bar (closing the page strip so they don't fight for
  /// the screen).
  void _openSearch() {
    setState(() {
      _searching = true;
      _stripOpen = false;
    });
    _searchFocus.requestFocus();
  }

  /// Closes the search bar and clears the highlighted matches.
  void _closeSearch() {
    _searcher?.resetTextSearch();
    _searchText.clear();
    FocusScope.of(context).unfocus();
    setState(() => _searching = false);
  }

  /// Starts (or restarts) the search for [text]. Matches are highlighted and
  /// the viewer jumps to the first one; a short delay is built in so typing
  /// isn't interrupted.
  void _onSearchTextChanged(String text) {
    final query = text.trim();
    if (query.isEmpty) {
      _searcher?.resetTextSearch();
    } else {
      _searcher?.startTextSearch(query);
    }
    // Refresh the "Type to search / Searching..." status line.
    setState(() {});
  }

  /// Marks this content item consumed the first time the user reaches the
  /// PDF's last page (`page` is 0-based, so the last page is `total - 1`)
  /// — see `module_content_tile.dart`/`course_detail_provider.dart`.
  void _markConsumedIfLastPage(int page, int total) {
    if (_hasFinished) return;
    if (page < total - 1) return;
    _hasFinished = true;

    final courseId = widget.args.courseId;
    final contentId = widget.args.contentId;
    if (courseId != null && contentId != null) {
      ref
          .read(courseDetailProvider(courseId).notifier)
          .markContentConsumed(contentId);
    }
  }

  // ---------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------

  /// A faint "who is reading" label across the page, to deter re-sharing
  /// screenshots. Shows the user's name and the tail of their phone number.
  String? _watermarkText() {
    final user = ref.watch(authProvider).user;
    if (user == null) return null;
    final phone = user.phoneNumber;
    final tail = phone.length > 3 ? phone.substring(phone.length - 3) : phone;
    return '${user.name} · ••••$tail';
  }

  /// The app bar: title + page counter normally, a search field while
  /// searching.
  PreferredSizeWidget _buildAppBar({
    required bool premium,
    required int? contentId,
    required bool isBookmarked,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (_searching) {
      return AppBar(
        leading: IconButton(
          tooltip: 'Close search',
          icon: const Icon(Icons.close_rounded),
          onPressed: _closeSearch,
        ),
        title: TextField(
          controller: _searchText,
          focusNode: _searchFocus,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onSearchTextChanged,
          onSubmitted: (value) {
            final query = value.trim();
            if (query.isNotEmpty) {
              _searcher?.startTextSearch(query, searchImmediately: true);
            }
          },
          decoration: const InputDecoration(
            hintText: 'Search in document',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
        ),
      );
    }

    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.args.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
          if (_total > 0)
            Text('Page ${_page + 1} of $_total',
                style: theme.textTheme.bodySmall),
        ],
      ),
      actions: [
        if (premium)
          const Padding(
            padding: EdgeInsets.only(right: 4),
            child: PremiumBadge(),
          ),
        IconButton(
          tooltip: 'Search in document',
          icon: const Icon(Icons.search_rounded),
          onPressed: _total == 0 ? null : _openSearch,
        ),
        if (contentId != null)
          IconButton(
            tooltip: isBookmarked ? 'Remove bookmark' : 'Bookmark this page',
            icon: Icon(
              isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: isBookmarked ? colors.secondary : null,
            ),
            onPressed: _total == 0
                ? null
                : () => ref
                    .read(documentBookmarksProvider(contentId).notifier)
                    .toggle(_page),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final courseId = widget.args.courseId;
    final moduleId = widget.args.moduleId;
    final contentId = _contentId;

    final premium = courseId != null &&
        (ref.watch(courseDetailProvider(courseId)).course?.isPremium ?? false);
    final bookmarks = contentId == null
        ? const <int>[]
        : ref.watch(documentBookmarksProvider(contentId));

    return Scaffold(
      appBar: _buildAppBar(
        premium: premium,
        contentId: contentId,
        isBookmarked: bookmarks.contains(_page),
      ),
      body: Column(
        children: [
          // Every section has a Key on purpose: the search bar and the page
          // strip are inserted into this Column, and without keys Flutter
          // matches the remaining children by position, which could rebuild
          // the PDF viewer from scratch.
          LinearProgressIndicator(
            key: const ValueKey('doc-progress'),
            minHeight: 3,
            value: _total > 0 ? (_page + 1) / _total : 0,
            color: premium ? colors.tertiary : colors.primary,
            backgroundColor: colors.outlineVariant,
          ),
          if (_searching && _searcher != null)
            DocumentSearchBar(
              key: const ValueKey('doc-search-bar'),
              query: _searchText.text.trim(),
              isSearching: _searcher!.isSearching,
              progress: _searcher!.searchProgress,
              matchCount: _searcher!.matches.length,
              // 1-based position of the active match, for "3 of 12".
              currentMatch: _searcher!.currentIndex == null
                  ? null
                  : _searcher!.currentIndex! + 1,
              matchPage: _searcher!.hasMatches
                  ? _searcher!.matches[_searcher!.currentIndex!].pageNumber
                  : null,
              onPrevious: () => _stepMatch(next: false),
              onNext: () => _stepMatch(next: true),
            ),
          Expanded(key: const ValueKey('doc-viewer'), child: _buildViewer()),
          // Strip of page thumbnails; tap one to jump, tap the page to close.
          if (_stripOpen && _total > 0)
            DocumentPageStrip(
              key: const ValueKey('page-strip'),
              total: _total,
              document: _document,
              current: _page,
              // A certificate PDF has no content id, so no bookmarks.
              bookmarks: bookmarks,
              bookmarksOnly: _stripBookmarksOnly,
              onToggleBookmarksOnly: () =>
                  setState(() => _stripBookmarksOnly = !_stripBookmarksOnly),
              onSelect: _goTo,
            ),
          KeyedSubtree(
            key: const ValueKey('doc-bottom-bar'),
            child: _buildBottomBar(),
          ),
          if (courseId != null && moduleId != null)
            SafeArea(
              key: const ValueKey('doc-mark-complete'),
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: MarkModuleCompleteButton(
                  courseId: courseId,
                  moduleId: moduleId,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildViewer() {
    if (_error != null) {
      return AppInlineMessage(
        message: _error!,
        icon: Icons.error_outline_rounded,
        onRetry: _download,
      );
    }
    final bytes = _bytes;
    if (bytes == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final colors = Theme.of(context).colorScheme;
    final watermark = _watermarkText();

    return Stack(
      children: [
        // Night reading inverts the whole page; the match colors below are
        // chosen so they still read well after inversion.
        ColorFiltered(
          colorFilter: _night ? _kInvertFilter : _kNoFilter,
          child: PdfViewer.data(
            bytes,
            sourceName: widget.args.url,
            controller: _pdf,
            initialPageNumber: _startPage + 1,
            params: PdfViewerParams(
              backgroundColor: _night ? Colors.white : colors.surfaceContainer,
              margin: 8,
              // Highlights from search: gold for every match, saffron for the
              // one currently selected.
              matchTextColor: colors.tertiary.withAlpha(110),
              activeMatchTextColor: colors.secondary.withAlpha(170),
              pagePaintCallbacks: [_paintSearchMatches],
              onViewerReady: _onViewerReady,
              onPageChanged: _onPageChanged,
            ),
          ),
        ),
        // While the page strip is open, a tap anywhere on the page closes it.
        // (The page itself can't be scrolled in this mode.)
        if (_stripOpen)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeStrip,
            ),
          ),
        if (watermark != null)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Transform.rotate(
                  angle: -0.35,
                  child: Text(
                    watermark,
                    style: TextStyle(
                      fontSize: 22,
                      fontFamily: 'JetBrainsMono',
                      color: colors.onSurface.withValues(alpha: 0.10),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Previous / page counter (tap for the page strip) / next / night mode.
  Widget _buildBottomBar() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canMove = _total > 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Row(
        children: [
          _BarButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Previous page',
            onPressed: canMove && _page > 0 ? () => _goTo(_page - 1) : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              label: 'Show all pages',
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: canMove ? _toggleStrip : null,
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _stripOpen
                        ? colors.primaryContainer
                        : colors.surfaceContainerLowest,
                    border: Border.all(
                      color:
                          _stripOpen ? colors.primary : colors.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text.rich(
                    TextSpan(
                      text: 'Page ${_page + 1} ',
                      style: const TextStyle(fontFamily: 'JetBrainsMono'),
                      children: [
                        TextSpan(
                          text: canMove ? 'of $_total' : '',
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                        // Hint that the pill opens the page strip.
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(
                            _stripOpen
                                ? Icons.expand_more_rounded
                                : Icons.expand_less_rounded,
                            size: 18,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _BarButton(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Next page',
            onPressed:
                canMove && _page < _total - 1 ? () => _goTo(_page + 1) : null,
          ),
          const SizedBox(width: 8),
          _BarButton(
            icon: _night ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            tooltip:
                _night ? 'Switch to day reading' : 'Switch to night reading',
            highlighted: _night,
            onPressed: _toggleNight,
          ),
        ],
      ),
    );
  }
}

/// A 44px square outlined icon button used in the reader's bottom bar.
class _BarButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool highlighted;

  const _BarButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: highlighted
              ? colors.primaryContainer
              : colors.surfaceContainerLowest,
          foregroundColor: highlighted ? colors.primary : colors.onSurface,
          side: BorderSide(color: colors.outlineVariant),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: Icon(icon),
      ),
    );
  }
}
