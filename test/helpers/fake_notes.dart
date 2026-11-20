/// Test doubles for the lesson notes feature — no real secure storage touched.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tfn/features/notes/models/note.dart';
import 'package:tfn/features/notes/notes_storage.dart';

/// In-memory [NotesStorage]: starts with [notes] and remembers every write.
class FakeNotesStorage implements NotesStorage {
  /// The notes currently "on the phone".
  List<Note> notes;

  /// Creates a fake holding [notes] (none by default).
  FakeNotesStorage([this.notes = const []]);

  @override
  Future<List<Note>> read() async => notes;

  @override
  Future<void> write(List<Note> newNotes) async {
    notes = newNotes;
  }
}

/// Builds a [Note] with sensible defaults, for tests.
Note testNote({
  String id = 'n1',
  int courseId = 1,
  String courseTitle = 'Equity Trading Fundamentals',
  String lessonTitle = 'Welcome video',
  int position = 3,
  String text = 'Remember the risk rule',
  NoteKind kind = NoteKind.video,
  DateTime? createdAt,
}) {
  return Note(
    id: id,
    kind: kind,
    courseId: courseId,
    courseTitle: courseTitle,
    lessonTitle: lessonTitle,
    position: position,
    text: text,
    createdAt: createdAt ?? DateTime(2026, 11, 18, 10, 0),
  );
}

/// Overrides the notes storage with [storage] (an empty fake by default).
List<Override> notesOverrides({FakeNotesStorage? storage}) {
  return [
    notesStorageProvider.overrideWithValue(storage ?? FakeNotesStorage())
  ];
}
