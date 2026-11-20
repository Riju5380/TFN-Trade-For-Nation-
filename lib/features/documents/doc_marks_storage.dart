/// On-device storage for document bookmarks and highlights.
library;

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'models/doc_highlight.dart';

/// Everything the learner marked on documents: bookmarked pages per lesson,
/// and highlights.
class DocMarks {
  /// Bookmarked page numbers, keyed by lesson (module content) id.
  final Map<int, List<int>> bookmarks;

  /// Every highlight, across all lessons.
  final List<DocHighlight> highlights;

  /// Constructs a [DocMarks].
  const DocMarks({this.bookmarks = const {}, this.highlights = const []});

  /// Encodes this data as a JSON string for storage.
  String encode() => jsonEncode({
        'bookmarks': {
          for (final e in bookmarks.entries) '${e.key}': e.value,
        },
        'highlights': [for (final h in highlights) h.toJson()],
      });

  /// Decodes stored JSON. Anything missing or malformed is skipped rather
  /// than throwing, so a corrupted save can never crash a lesson.
  static DocMarks decode(String? raw) {
    if (raw == null || raw.isEmpty) return const DocMarks();
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return const DocMarks();

      final bookmarks = <int, List<int>>{};
      final rawBookmarks = json['bookmarks'];
      if (rawBookmarks is Map) {
        rawBookmarks.forEach((key, value) {
          final id = int.tryParse('$key');
          if (id == null || value is! List) return;
          final pages = [
            for (final p in value)
              if (p is int && p > 0) p,
          ];
          if (pages.isNotEmpty) bookmarks[id] = pages;
        });
      }

      final highlights = <DocHighlight>[];
      final rawHighlights = json['highlights'];
      if (rawHighlights is List) {
        for (final entry in rawHighlights) {
          final highlight = DocHighlight.fromJson(entry);
          if (highlight != null) highlights.add(highlight);
        }
      }
      return DocMarks(bookmarks: bookmarks, highlights: highlights);
    } catch (_) {
      return const DocMarks();
    }
  }
}

/// Persists [DocMarks] so bookmarks and highlights survive an app restart.
///
/// An interface so widget tests can override [docMarksStorageProvider] with an
/// in-memory fake instead of the real secure-storage platform channel. Marks
/// are kept on this phone only; nothing goes to the backend.
abstract class DocMarksStorage {
  /// Reads the saved marks (empty when nothing was ever saved).
  Future<DocMarks> read();

  /// Saves [marks], replacing what was there.
  Future<void> write(DocMarks marks);
}

/// Real [DocMarksStorage] backed by [FlutterSecureStorage].
class SecureDocMarksStorage implements DocMarksStorage {
  static const _key = 'document_marks';

  final FlutterSecureStorage _storage;

  /// Constructs a [SecureDocMarksStorage], optionally with a custom
  /// [FlutterSecureStorage].
  SecureDocMarksStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<DocMarks> read() async =>
      DocMarks.decode(await _storage.read(key: _key));

  @override
  Future<void> write(DocMarks marks) =>
      _storage.write(key: _key, value: marks.encode());
}

/// Provider exposing the [DocMarksStorage] the app should use.
///
/// Overridden with an in-memory fake in widget tests.
final docMarksStorageProvider =
    Provider<DocMarksStorage>((ref) => SecureDocMarksStorage());
