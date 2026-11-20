/// Test doubles for document bookmarks and highlights — no real secure
/// storage touched.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tfn/features/documents/doc_marks_storage.dart';
import 'package:tfn/features/documents/models/doc_highlight.dart';

/// In-memory [DocMarksStorage]: starts with [marks] and remembers every write.
class FakeDocMarksStorage implements DocMarksStorage {
  /// The marks currently "on the phone".
  DocMarks marks;

  /// Creates a fake holding [marks] (none by default).
  FakeDocMarksStorage([this.marks = const DocMarks()]);

  @override
  Future<DocMarks> read() async => marks;

  @override
  Future<void> write(DocMarks newMarks) async {
    marks = newMarks;
  }
}

/// Builds a [DocHighlight] with sensible defaults, for tests.
DocHighlight testHighlight({
  String id = 'h1',
  int contentId = 46,
  int page = 2,
  String text = 'Risk comes from not knowing what you are doing',
  HighlightColor color = HighlightColor.yellow,
  DateTime? createdAt,
}) {
  return DocHighlight(
    id: id,
    contentId: contentId,
    page: page,
    rects: const [HighlightRect(10, 700, 200, 688)],
    color: color,
    text: text,
    createdAt: createdAt ?? DateTime(2026, 11, 18, 10, 0),
  );
}

/// Overrides the document marks storage with [storage] (an empty fake by
/// default).
List<Override> docMarksOverrides({FakeDocMarksStorage? storage}) {
  return [
    docMarksStorageProvider.overrideWithValue(storage ?? FakeDocMarksStorage()),
  ];
}
