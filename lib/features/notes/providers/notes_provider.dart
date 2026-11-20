/// Riverpod state for the user's saved lesson notes.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/note.dart';
import '../notes_storage.dart';

/// The notes held in memory, plus whether they have finished loading from the
/// phone yet.
class NotesState {
  /// All saved notes, in the order they were written.
  final List<Note> notes;

  /// Whether the saved notes have been read from storage.
  final bool isLoaded;

  /// Constructs a [NotesState].
  const NotesState({this.notes = const [], this.isLoaded = false});
}

/// Adds, deletes and persists lesson notes.
///
/// Storage failures never crash the app: at worst a note simply isn't
/// remembered after a restart.
class NotesNotifier extends StateNotifier<NotesState> {
  final NotesStorage _storage;

  /// Constructs a [NotesNotifier] and starts loading the saved notes.
  NotesNotifier(this._storage) : super(const NotesState()) {
    _load();
  }

  /// Reads saved notes, keeping any added while the read was in flight.
  Future<void> _load() async {
    List<Note> stored;
    try {
      stored = await _storage.read();
    } catch (_) {
      stored = const [];
    }
    if (!mounted) return;
    final knownIds = {for (final n in state.notes) n.id};
    state = NotesState(
      isLoaded: true,
      notes: [
        for (final n in stored)
          if (!knownIds.contains(n.id)) n,
        ...state.notes,
      ],
    );
  }

  /// Saves a new note and persists the list.
  void add(Note note) {
    if (!mounted) return;
    _update([...state.notes, note]);
  }

  /// Deletes the note with [id] and persists the list.
  void delete(String id) {
    if (!mounted) return;
    _update([
      for (final n in state.notes)
        if (n.id != id) n,
    ]);
  }

  /// Applies [notes] to the state and saves them (without waiting).
  void _update(List<Note> notes) {
    state = NotesState(notes: notes, isLoaded: state.isLoaded);
    _storage.write(notes).catchError((_) {});
  }
}

/// Provider exposing the notes state and its notifier.
final notesProvider = StateNotifierProvider<NotesNotifier, NotesState>((ref) {
  return NotesNotifier(ref.watch(notesStorageProvider));
});

/// How many notes the user has saved (shown on the Profile page).
final notesCountProvider =
    Provider<int>((ref) => ref.watch(notesProvider).notes.length);

/// One course's worth of notes on the My Notes screen: the course, then each
/// lesson that has notes under it.
class NotesCourseGroup {
  /// The course id.
  final int courseId;

  /// The course title.
  final String courseTitle;

  /// Lesson title -> that lesson's notes, ordered by position.
  final Map<String, List<Note>> lessons;

  /// Constructs a [NotesCourseGroup].
  const NotesCourseGroup({
    required this.courseId,
    required this.courseTitle,
    required this.lessons,
  });
}

/// Groups [notes] by course, then by lesson, keeping only notes that match
/// [query] (a case-insensitive search over the note text and the lesson and
/// course titles). Courses with the most recent note come first; notes inside
/// a lesson are ordered by position in the lesson.
List<NotesCourseGroup> groupNotes(List<Note> notes, String query) {
  final needle = query.trim().toLowerCase();
  final matching = notes.where((n) {
    if (needle.isEmpty) return true;
    return n.text.toLowerCase().contains(needle) ||
        n.lessonTitle.toLowerCase().contains(needle) ||
        n.courseTitle.toLowerCase().contains(needle);
  }).toList();

  final byCourse = <int, List<Note>>{};
  for (final n in matching) {
    byCourse.putIfAbsent(n.courseId, () => []).add(n);
  }

  DateTime latest(List<Note> list) =>
      list.map((n) => n.createdAt).reduce((a, b) => a.isAfter(b) ? a : b);

  final courseIds = byCourse.keys.toList()
    ..sort((a, b) => latest(byCourse[b]!).compareTo(latest(byCourse[a]!)));

  return [
    for (final id in courseIds)
      NotesCourseGroup(
        courseId: id,
        courseTitle: byCourse[id]!.first.courseTitle,
        lessons: {
          for (final title in {for (final n in byCourse[id]!) n.lessonTitle})
            title: byCourse[id]!.where((n) => n.lessonTitle == title).toList()
              ..sort((a, b) => a.position.compareTo(b.position)),
        },
      ),
  ];
}
