/// Riverpod state for document bookmarks and highlights.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../doc_marks_storage.dart';
import '../models/doc_highlight.dart';

/// The marks held in memory, plus whether they have finished loading from the
/// phone yet.
class DocMarksState {
  /// The bookmarks and highlights.
  final DocMarks marks;

  /// Whether the saved marks have been read from storage.
  final bool isLoaded;

  /// Constructs a [DocMarksState].
  const DocMarksState({this.marks = const DocMarks(), this.isLoaded = false});

  /// Bookmarked pages of lesson [contentId], in page order.
  List<int> bookmarksFor(int contentId) =>
      [...?marks.bookmarks[contentId]]..sort();

  /// Highlights of lesson [contentId], in page order then creation order.
  List<DocHighlight> highlightsFor(int contentId) => [
        for (final h in marks.highlights)
          if (h.contentId == contentId) h,
      ]..sort((a, b) {
          final byPage = a.page.compareTo(b.page);
          return byPage != 0 ? byPage : a.createdAt.compareTo(b.createdAt);
        });
}

/// Adds, removes and persists bookmarks and highlights.
///
/// Storage failures never crash the app: at worst a mark simply isn't
/// remembered after a restart.
class DocMarksNotifier extends StateNotifier<DocMarksState> {
  final DocMarksStorage _storage;

  /// Constructs a [DocMarksNotifier] and starts loading the saved marks.
  DocMarksNotifier(this._storage) : super(const DocMarksState()) {
    _load();
  }

  /// Reads saved marks, keeping anything added while the read was in flight.
  Future<void> _load() async {
    DocMarks stored;
    try {
      stored = await _storage.read();
    } catch (_) {
      stored = const DocMarks();
    }
    if (!mounted) return;

    final bookmarks = <int, List<int>>{...stored.bookmarks};
    state.marks.bookmarks.forEach((id, pages) {
      bookmarks[id] = {...?bookmarks[id], ...pages}.toList();
    });
    final knownIds = {for (final h in state.marks.highlights) h.id};
    state = DocMarksState(
      isLoaded: true,
      marks: DocMarks(
        bookmarks: bookmarks,
        highlights: [
          for (final h in stored.highlights)
            if (!knownIds.contains(h.id)) h,
          ...state.marks.highlights,
        ],
      ),
    );
  }

  /// Bookmarks [page] of lesson [contentId], or removes the bookmark if it is
  /// already there. Returns `true` when the page is now bookmarked.
  bool toggleBookmark(int contentId, int page) {
    final pages = [...?state.marks.bookmarks[contentId]];
    final nowBookmarked = !pages.contains(page);
    if (nowBookmarked) {
      pages.add(page);
    } else {
      pages.remove(page);
    }
    final bookmarks = {...state.marks.bookmarks};
    if (pages.isEmpty) {
      bookmarks.remove(contentId);
    } else {
      bookmarks[contentId] = pages;
    }
    _update(DocMarks(
      bookmarks: bookmarks,
      highlights: state.marks.highlights,
    ));
    return nowBookmarked;
  }

  /// Saves a new highlight.
  void addHighlight(DocHighlight highlight) {
    _update(DocMarks(
      bookmarks: state.marks.bookmarks,
      highlights: [...state.marks.highlights, highlight],
    ));
  }

  /// Deletes the highlight with [id].
  void deleteHighlight(String id) {
    _update(DocMarks(
      bookmarks: state.marks.bookmarks,
      highlights: [
        for (final h in state.marks.highlights)
          if (h.id != id) h,
      ],
    ));
  }

  /// Applies [marks] to the state and saves them (without waiting).
  void _update(DocMarks marks) {
    if (!mounted) return;
    state = DocMarksState(marks: marks, isLoaded: state.isLoaded);
    _storage.write(marks).catchError((_) {});
  }
}

/// Provider exposing the marks state and its notifier.
final docMarksProvider =
    StateNotifierProvider<DocMarksNotifier, DocMarksState>((ref) {
  return DocMarksNotifier(ref.watch(docMarksStorageProvider));
});
