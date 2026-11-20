/// Lesson document (PDF) viewer for TFN (Trade For Nation).
///
/// A comfortable reader for a lesson's PDF: smooth continuous scrolling with
/// pinch-to-zoom, search with highlighted matches, bookmarks, text
/// highlighting and notes on selected text, a page strip ("All pages") for
/// jumping around, and a night-reading mode. It resumes on the page where the
/// learner stopped, counts study time while open, draws a faint watermark with
/// the learner's name and masked phone, and blocks screenshots/recording for
/// course content.
///
/// Also used for certificate PDFs (no course content id), where bookmarks,
/// highlights and the screenshot block are switched off.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';
import '../../../core/security/screen_protection.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tfn_premium_badge.dart';
import '../../auth/providers/auth_provider.dart';
import '../../documents/models/doc_highlight.dart';
import '../../documents/providers/doc_marks_provider.dart';
import '../../notes/models/note.dart';
import '../../notes/providers/notes_provider.dart';
import '../../streak/models/study_data.dart';
import '../../streak/providers/study_provider.dart';
import '../../streak/study_session.dart';
import '../lesson_player_logic.dart';
import '../models/course_content_args.dart';
import '../providers/course_detail_provider.dart';
import '../widgets/document/document_pages_panel.dart';
import '../widgets/document/document_sheets.dart';
import '../widgets/mark_module_complete_button.dart';

/// Colour matrix that turns a white page into dark navy and black text into
/// soft light grey, for night reading.
const ColorFilter _nightFilter = ColorFilter.matrix(<double>[
  -0.804, 0, 0, 0, 225, //
  0, -0.8, 0, 0, 230, //
  0, 0, -0.784, 0, 240, //
  0, 0, 0, 1, 0, //
]);

/// Displays the document at `args.url` with the reading tools described in
/// the library comment.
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
  final PdfViewerController _controller = PdfViewerController();
  /// Text search. Created in [_onViewerReady], once the document has loaded:
  /// pdfrx's searcher reads the document the moment it is constructed, so
  /// creating it earlier (in `initState`) crashes. `null` until then.
  PdfTextSearcher? _searcher;
  final TextEditingController _searchField = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  /// Counts study time (for the streak) for as long as this document is open.
  late final StudySession _studySession;

  /// Kept so `dispose` can save the final page without touching `ref`.
  late final StudyNotifier _study;

  /// The stable list of paint callbacks given to the viewer: search matches,
  /// the learner's highlights, then the watermark.
  late final List<PdfViewerPagePaintCallback> _paintCallbacks;

  /// The page to open on (the saved one, or 1).
  late final int _initialPage;

  Timer? _searchDebounce;
  int _page = 1;
  int _pageCount = 0;
  bool _ready = false;
  bool _night = false;
  bool _searching = false;
  bool _panelOpen = false;

  /// Latches once the last page has been reached, so [markContentConsumed]
  /// fires exactly once.
  bool _hasFinished = false;

  int? get _contentId => widget.args.contentId;

  /// Whether this is course content (bookmarks, highlights and notes only make
  /// sense then; a certificate PDF has no content id).
  bool get _isCourseContent =>
      _contentId != null && widget.args.courseId != null;

  @override
  void initState() {
    super.initState();
    if (_isCourseContent) ScreenProtection.setSecure(true);
    _study = ref.read(studyProvider.notifier);
    _studySession = StudySession(_study)..setActive(true);

    final saved = _contentId == null
        ? 0
        : _study.positionFor(StudyData.documentKey(_contentId!));
    _initialPage = saved > 0 ? saved : 1;
    _page = _initialPage;

    _paintCallbacks = [
      _paintSearchMatches,
      _paintHighlights,
      _paintWatermark,
    ];
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searcher?.removeListener(_onSearchChanged);
    _searcher?.dispose();
    _searchField.dispose();
    _searchFocus.dispose();
    _studySession.dispose();
    if (_isCourseContent) ScreenProtection.setSecure(false);

    // State writes are deferred until after teardown: changing provider
    // state while a screen is unmounting makes listening widgets throw, and
    // that must never be able to abort the rest of this `dispose`.
    final contentId = _contentId;
    final page = _page;
    if (contentId != null && _ready) {
      final study = _study;
      scheduleMicrotask(
        () => study.savePosition(StudyData.documentKey(contentId), page),
      );
    }
    super.dispose();
  }

  // ---------------------------------------------------------------- viewer

  void _onViewerReady(PdfDocument document, PdfViewerController controller) {
    if (!mounted) return;
    // The controller only becomes usable now, so this is the earliest the
    // searcher can be made. `??=` keeps one searcher if this fires again.
    _searcher ??= PdfTextSearcher(_controller)..addListener(_onSearchChanged);
    setState(() {
      _ready = true;
      _pageCount = document.pages.length;
      _page = _page.clamp(1, _pageCount);
    });
  }

  /// Tracks the visible page: updates the header, saves the position, and
  /// marks the document consumed when the last page is reached.
  void _onPageChanged(int? page) {
    if (page == null || !mounted) return;
    setState(() => _page = page);

    final contentId = _contentId;
    if (contentId != null) {
      _study.savePosition(StudyData.documentKey(contentId), page);
    }
    if (!_hasFinished && _pageCount > 0 && page >= _pageCount) {
      _hasFinished = true;
      final courseId = widget.args.courseId;
      if (courseId != null && contentId != null) {
        ref
            .read(courseDetailProvider(courseId).notifier)
            .markContentConsumed(contentId);
      }
    }
  }

  Future<void> _goToPage(int page) async {
    if (!_ready || page < 1 || page > _pageCount) return;
    await _controller.goToPage(pageNumber: page);
  }

  // --------------------------------------------------------------- painting

  /// Paints the orange search-match boxes on [page]. Does nothing until the
  /// searcher exists (the document hasn't loaded yet).
  void _paintSearchMatches(Canvas canvas, Rect pageRect, PdfPage page) {
    _searcher?.pageTextMatchPaintCallback(canvas, pageRect, page);
  }

  /// Paints the learner's highlights on [page].
  void _paintHighlights(Canvas canvas, Rect pageRect, PdfPage page) {
    final contentId = _contentId;
    if (contentId == null) return;
    final highlights = ref
        .read(docMarksProvider)
        .marks
        .highlights
        .where((h) => h.contentId == contentId && h.page == page.pageNumber);
    for (final h in highlights) {
      final paint = Paint()..color = h.color.color.withValues(alpha: 0.42);
      for (final r in h.rects) {
        final rect = PdfRect(r.left, r.top, r.right, r.bottom)
            .toRectInDocument(page: page, pageRect: pageRect);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.inflate(1), const Radius.circular(2)),
          paint,
        );
      }
    }
  }

  /// Paints the faint diagonal name/phone watermark across [pageRect].
  void _paintWatermark(Canvas canvas, Rect pageRect, PdfPage page) {
    final user = ref.read(authProvider).user;
    final text = watermarkLabel(user?.name, user?.phoneNumber);
    if (text.isEmpty) return;

    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: const Color(0x22000000),
          fontSize: pageRect.width * 0.05,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    canvas.save();
    canvas.clipRect(pageRect);
    for (final fraction in const [-0.3, 0.0, 0.3]) {
      canvas.save();
      canvas.translate(
        pageRect.center.dx,
        pageRect.center.dy + pageRect.height * fraction,
      );
      canvas.rotate(-0.5);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
    }
    canvas.restore();
  }

  // -------------------------------------------------------------- selection

  /// Adds Highlight and Note to the native Copy / Select all toolbar. Only for
  /// course content: a certificate has nowhere to save them.
  void _customizeMenu(
    PdfViewerContextMenuBuilderParams params,
    List<ContextMenuButtonItem> items,
  ) {
    if (!_isCourseContent || !params.textSelectionDelegate.hasSelectedText) {
      return;
    }
    items.addAll([
      ContextMenuButtonItem(
        label: 'Highlight',
        onPressed: () => _highlightSelection(params),
      ),
      ContextMenuButtonItem(
        label: 'Note',
        onPressed: () => _noteSelection(params),
      ),
    ]);
  }

  /// Saves one highlight per page the selection touches, in a colour the
  /// learner picks.
  Future<void> _highlightSelection(
      PdfViewerContextMenuBuilderParams params) async {
    final delegate = params.textSelectionDelegate;
    final ranges = await delegate.getSelectedTextRanges();
    params.dismissContextMenu();
    if (ranges.isEmpty || !mounted) return;

    final color = await showHighlightColorSheet(context);
    if (color == null || !mounted) return;

    final contentId = _contentId!;
    var counter = 0;
    for (final range in ranges) {
      final chars = range.pageText.charRects.sublist(range.start, range.end);
      final rects = mergeRectsIntoLines([
        for (final c in chars) HighlightRect(c.left, c.top, c.right, c.bottom),
      ]);
      if (rects.isEmpty) continue;
      ref.read(docMarksProvider.notifier).addHighlight(DocHighlight(
            id: '${DateTime.now().microsecondsSinceEpoch}-${counter++}',
            contentId: contentId,
            page: range.pageNumber,
            rects: rects,
            color: color,
            text: range.text.replaceAll(RegExp(r'\s+'), ' ').trim(),
            createdAt: DateTime.now(),
          ));
    }
    await delegate.clearTextSelection();
    _controller.invalidate();
  }

  /// Saves a typed note about the selected passage (it shows up in My Notes).
  Future<void> _noteSelection(PdfViewerContextMenuBuilderParams params) async {
    final delegate = params.textSelectionDelegate;
    final ranges = await delegate.getSelectedTextRanges();
    params.dismissContextMenu();
    if (ranges.isEmpty || !mounted) return;

    final quote = ranges
        .map((r) => r.text)
        .join(' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final note = await showDocumentNoteSheet(context, quote);
    if (note == null || !mounted) return;

    final courseId = widget.args.courseId!;
    final courseTitle =
        ref.read(courseDetailProvider(courseId)).course?.title ?? 'Course';
    final shortQuote =
        quote.length > 140 ? '${quote.substring(0, 140)}…' : quote;
    ref.read(notesProvider.notifier).add(Note(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          kind: NoteKind.document,
          courseId: courseId,
          courseTitle: courseTitle,
          lessonTitle: widget.args.title,
          position: ranges.first.pageNumber,
          text: '“$shortQuote”\n$note',
          createdAt: DateTime.now(),
        ));
    await delegate.clearTextSelection();
  }

  // ----------------------------------------------------------------- search

  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  void _openSearch() {
    setState(() => _searching = true);
    _searchFocus.requestFocus();
  }

  void _closeSearch() {
    _searchDebounce?.cancel();
    _searcher?.resetTextSearch();
    _searchField.clear();
    FocusScope.of(context).unfocus();
    setState(() => _searching = false);
  }

  /// Starts (after a short pause in typing) a case-insensitive search.
  void _onSearchTextChanged(String text) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      final query = text.trim();
      if (query.isEmpty) {
        _searcher?.resetTextSearch();
      } else {
        _searcher?.startTextSearch(query);
      }
    });
  }

  /// "Match 2 of 5 · page 3", "Searching…", or "No matches".
  String get _searchStatus {
    if (_searchField.text.trim().isEmpty) return 'Type to search the document';
    final searcher = _searcher;
    if (searcher == null) return 'Loading…';
    if (searcher.isSearching && searcher.matches.isEmpty) return 'Searching…';
    if (searcher.matches.isEmpty) return 'No matches';
    final index = (searcher.currentIndex ?? 0) + 1;
    final match = searcher.matches[index - 1];
    return 'Match $index of ${searcher.matches.length} · page ${match.pageNumber}';
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final courseId = widget.args.courseId;
    final moduleId = widget.args.moduleId;
    final course = courseId == null
        ? null
        : ref.watch(courseDetailProvider(courseId)).course;
    final marks = ref.watch(docMarksProvider);
    // Repaint highlights whenever they change.
    ref.listen(docMarksProvider, (_, __) {
      if (_ready) _controller.invalidate();
    });
    final bookmarks =
        _contentId == null ? <int>[] : marks.bookmarksFor(_contentId!);
    final highlightCount =
        _contentId == null ? 0 : marks.highlightsFor(_contentId!).length;
    final isBookmarked = bookmarks.contains(_page);
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, course?.isFree == false, isBookmarked),
            // Gold reading-progress line.
            LinearProgressIndicator(
              value: _pageCount == 0 ? 0 : _page / _pageCount,
              minHeight: 3,
              backgroundColor: scheme.outlineVariant,
              color: AppTheme.goldFor(context),
            ),
            Expanded(child: _buildViewer(context)),
            if (_panelOpen && _ready)
              DocumentPagesPanel(
                pageCount: _pageCount,
                currentPage: _page,
                bookmarkedPages: bookmarks,
                highlightCount: highlightCount,
                marksEnabled: _isCourseContent,
                onGoToPage: _goToPage,
                onShowHighlights: () => showHighlightsSheet(
                  context,
                  contentId: _contentId!,
                  onGoToPage: _goToPage,
                ),
                thumbnailBuilder: (page) => PdfPageView(
                  document: _controller.document,
                  pageNumber: page,
                  maximumDpi: 80,
                ),
              ),
            if (!keyboardOpen) _buildBottomBar(context, courseId, moduleId),
          ],
        ),
      ),
    );
  }

  /// Back arrow, title and "Page N of M" with PREMIUM / search / bookmark; in
  /// search mode, the search field with its match counter.
  Widget _buildHeader(BuildContext context, bool premium, bool isBookmarked) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_searching) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Close search',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: _closeSearch,
                ),
                Expanded(
                  child: TextField(
                    controller: _searchField,
                    focusNode: _searchFocus,
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchTextChanged,
                    onSubmitted: (text) {
                      _searchDebounce?.cancel();
                      if (text.trim().isNotEmpty) {
                        _searcher?.startTextSearch(text.trim());
                      }
                    },
                    decoration: const InputDecoration(
                      hintText: 'Search in document',
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 4, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(_searchStatus,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant)),
                  ),
                  IconButton(
                    tooltip: 'Previous match',
                    icon: const Icon(Icons.keyboard_arrow_up_rounded),
                    onPressed:
                        (_searcher?.hasMatches ?? false)
                            ? _searcher!.goToPrevMatch
                            : null,
                  ),
                  IconButton(
                    tooltip: 'Next match',
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    onPressed:
                        (_searcher?.hasMatches ?? false)
                            ? _searcher!.goToNextMatch
                            : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.args.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                Text(
                  _pageCount == 0 ? 'Loading…' : 'Page $_page of $_pageCount',
                  style: theme.textTheme.labelMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (premium) ...[
            const TfnPremiumBadge(compact: true),
            const SizedBox(width: 4),
          ],
          IconButton(
            tooltip: 'Search in document',
            icon: const Icon(Icons.search_rounded),
            onPressed: _ready ? _openSearch : null,
          ),
          if (_isCourseContent)
            IconButton(
              tooltip: isBookmarked ? 'Remove bookmark' : 'Bookmark this page',
              icon: Icon(
                isBookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: isBookmarked ? AppTheme.goldFor(context) : null,
              ),
              onPressed: _ready
                  ? () => ref
                      .read(docMarksProvider.notifier)
                      .toggleBookmark(_contentId!, _page)
                  : null,
            ),
        ],
      ),
    );
  }

  /// The PDF itself, in night colours when night reading is on.
  Widget _buildViewer(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final viewer = PdfViewer.uri(
      Uri.parse(widget.args.url),
      controller: _controller,
      initialPageNumber: _initialPage,
      params: PdfViewerParams(
        margin: 10,
        backgroundColor:
            _night ? const Color(0xFF1B2330) : scheme.surfaceContainerLow,
        pageDropShadow: const BoxShadow(
          color: Color(0x33000000),
          blurRadius: 5,
          offset: Offset(0, 2),
        ),
        onViewerReady: _onViewerReady,
        onPageChanged: _onPageChanged,
        textSelectionParams: const PdfTextSelectionParams(),
        customizeContextMenuItems: _customizeMenu,
        pagePaintCallbacks: _paintCallbacks,
        matchTextColor: const Color(0x66FFB300),
        activeMatchTextColor: const Color(0x99FF6D00),
      ),
    );

    return _night
        ? ColorFiltered(colorFilter: _nightFilter, child: viewer)
        : viewer;
  }

  /// Previous / page pill / next / night toggle, then "Mark module complete".
  Widget _buildBottomBar(BuildContext context, int? courseId, int? moduleId) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _SquareButton(
                tooltip: 'Previous page',
                icon: Icons.chevron_left_rounded,
                onPressed:
                    _ready && _page > 1 ? () => _goToPage(_page - 1) : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _ready
                      ? () => setState(() => _panelOpen = !_panelOpen)
                      : null,
                  child: Container(
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: scheme.primary),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _pageCount == 0
                              ? 'Loading…'
                              : 'Page $_page of $_pageCount',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFamily: 'JetBrainsMono',
                            fontWeight: FontWeight.w500,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          _panelOpen
                              ? Icons.keyboard_arrow_down_rounded
                              : Icons.keyboard_arrow_up_rounded,
                          color: scheme.onPrimaryContainer,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _SquareButton(
                tooltip: 'Next page',
                icon: Icons.chevron_right_rounded,
                onPressed: _ready && _page < _pageCount
                    ? () => _goToPage(_page + 1)
                    : null,
              ),
              const SizedBox(width: 10),
              _SquareButton(
                tooltip: _night
                    ? 'Switch to day reading'
                    : 'Switch to night reading',
                icon: _night
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                highlighted: _night,
                onPressed: () => setState(() => _night = !_night),
              ),
            ],
          ),
          if (courseId != null && moduleId != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: MarkModuleCompleteButton(
                  courseId: courseId, moduleId: moduleId),
            ),
          ],
        ],
      ),
    );
  }
}

/// A 52px rounded square icon button used in the document's bottom bar.
class _SquareButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool highlighted;

  const _SquareButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: highlighted
            ? scheme.primaryContainer
            : scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: highlighted ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(
              icon,
              size: 26,
              color: enabled
                  ? (highlighted ? scheme.primary : scheme.onSurface)
                  : scheme.outline.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}
