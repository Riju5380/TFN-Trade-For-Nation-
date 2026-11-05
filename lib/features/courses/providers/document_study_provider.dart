/// Local reading data for document (PDF) lessons: bookmarks, the last page
/// read, and the night-reading preference.
library;

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/study_storage.dart';

/// Storage key for the bookmarked pages of document [contentId].
String documentBookmarksKey(int contentId) => 'study_v1_doc_marks_$contentId';

/// Storage key for the last page read of document [contentId].
String documentPageKey(int contentId) => 'study_v1_doc_page_$contentId';

/// Storage key for the night-reading preference (shared by all documents).
const String documentNightKey = 'study_v1_doc_night';

/// Holds the bookmarked pages of one document and keeps them saved.
///
/// Pages are 0-based, as the PDF viewer reports them, and kept sorted. Stored
/// on the device only (the backend has no bookmarks API).
class DocumentBookmarksNotifier extends StateNotifier<List<int>> {
  final StudyStorage _storage;
  final int _contentId;

  /// Constructs the notifier for [contentId] and loads any saved bookmarks.
  DocumentBookmarksNotifier(this._storage, this._contentId) : super(const []) {
    _load();
  }

  Future<void> _load() async {
    final raw = await _storage.read(documentBookmarksKey(_contentId));
    if (raw == null) return;
    try {
      final pages = (jsonDecode(raw) as List<dynamic>).cast<int>().toList()
        ..sort();
      state = pages;
    } catch (_) {
      // Corrupt data: start with no bookmarks rather than crash the reader.
    }
  }

  /// Whether [page] is bookmarked.
  bool isBookmarked(int page) => state.contains(page);

  /// Bookmarks [page] if it is not bookmarked, otherwise removes it.
  Future<void> toggle(int page) async {
    final pages = state.contains(page)
        ? state.where((p) => p != page).toList()
        : ([...state, page]..sort());
    state = pages;
    await _storage.write(documentBookmarksKey(_contentId), jsonEncode(pages));
  }
}

/// The bookmarked pages for one document, keyed by content id.
final documentBookmarksProvider =
    StateNotifierProvider.family<DocumentBookmarksNotifier, List<int>, int>(
  (ref, contentId) =>
      DocumentBookmarksNotifier(ref.watch(studyStorageProvider), contentId),
);

/// Reads the last page read of [contentId] (0-based), or `null` if none.
Future<int?> readLastPage(StudyStorage storage, int contentId) async {
  final raw = await storage.read(documentPageKey(contentId));
  final page = raw == null ? null : int.tryParse(raw);
  return (page == null || page < 0) ? null : page;
}

/// Saves the last page read of [contentId] (0-based).
Future<void> writeLastPage(StudyStorage storage, int contentId, int page) {
  return storage.write(documentPageKey(contentId), page.toString());
}

/// Reads whether night reading is on (defaults to off).
Future<bool> readNightMode(StudyStorage storage) async {
  return await storage.read(documentNightKey) == 'true';
}

/// Saves the night-reading preference.
Future<void> writeNightMode(StudyStorage storage, bool on) {
  return storage.write(documentNightKey, on.toString());
}
