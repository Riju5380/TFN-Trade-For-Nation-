/// Local study data for lesson videos: notes and the resume point.
library;

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/study_storage.dart';
import '../models/lesson_note_model.dart';
import 'my_notes_provider.dart';

/// Storage key for the notes of content item [contentId].
String lessonNotesKey(int contentId) => 'study_v1_notes_$contentId';

/// Storage key for the resume position of content item [contentId].
String lessonResumeKey(int contentId) => 'study_v1_resume_$contentId';

/// Holds the timestamped notes for one lesson video and keeps them saved.
///
/// Notes are kept sorted by video position so they read in lesson order.
class LessonNotesNotifier extends StateNotifier<List<LessonNote>> {
  final StudyStorage _storage;
  final int _contentId;

  /// Called after a note is added or deleted, so the My Notes screen (which
  /// reads all lessons' notes) can refresh.
  final void Function()? onChanged;

  /// Constructs the notifier for [contentId] and loads any saved notes.
  LessonNotesNotifier(this._storage, this._contentId, {this.onChanged})
      : super(const []) {
    _load();
  }

  Future<void> _load() async {
    final raw = await _storage.read(lessonNotesKey(_contentId));
    if (raw == null) return;
    try {
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => LessonNote.fromJson(e as Map<String, dynamic>))
          .toList();
      state = _sorted(list);
    } catch (_) {
      // Corrupt data: start with no notes rather than crash the player.
    }
  }

  List<LessonNote> _sorted(List<LessonNote> notes) =>
      [...notes]..sort((a, b) => a.positionMs.compareTo(b.positionMs));

  Future<void> _save() => _storage.write(
        lessonNotesKey(_contentId),
        jsonEncode(state.map((n) => n.toJson()).toList()),
      );

  /// Adds a note with [text] at [position], ignoring blank text.
  Future<void> add(Duration position, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final note = LessonNote(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      positionMs: position.inMilliseconds,
      text: trimmed,
    );
    state = _sorted([...state, note]);
    await _save();
    onChanged?.call();
  }

  /// Deletes the note with [id].
  Future<void> remove(String id) async {
    state = state.where((n) => n.id != id).toList();
    await _save();
    onChanged?.call();
  }
}

/// The notes for one lesson video, keyed by content id.
final lessonNotesProvider =
    StateNotifierProvider.family<LessonNotesNotifier, List<LessonNote>, int>(
  (ref, contentId) => LessonNotesNotifier(
    ref.watch(studyStorageProvider),
    contentId,
    onChanged: () => ref.invalidate(myNotesProvider),
  ),
);

/// Reads where the student stopped watching [contentId], or `null` if there
/// is nothing worth resuming.
///
/// Positions under 5 seconds are ignored (nothing to resume).
Future<Duration?> readResumePoint(StudyStorage storage, int contentId) async {
  final raw = await storage.read(lessonResumeKey(contentId));
  final ms = raw == null ? null : int.tryParse(raw);
  if (ms == null || ms < 5000) return null;
  return Duration(milliseconds: ms);
}

/// Saves where the student stopped watching [contentId]. Pass `null` to
/// clear it (the lesson was finished, so next time starts from the top).
Future<void> writeResumePoint(
  StudyStorage storage,
  int contentId,
  Duration? position,
) {
  return storage.write(
    lessonResumeKey(contentId),
    (position?.inMilliseconds ?? 0).toString(),
  );
}
