/// Gathers every note the student has taken, across all lessons.
library;

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/study_storage.dart';
import '../models/lesson_note_model.dart';
import '../models/lesson_ref_model.dart';
import 'lesson_study_provider.dart';

/// Storage key for the index of lessons that have notes.
const String lessonRefsKey = 'study_v1_lesson_refs';

/// Reads the saved lesson index, keyed by content id. Empty if nothing saved
/// or the saved data is unreadable.
Future<Map<int, LessonRef>> readLessonRefs(StudyStorage storage) async {
  final raw = await storage.read(lessonRefsKey);
  if (raw == null) return {};
  try {
    final list = jsonDecode(raw) as List<dynamic>;
    final refs =
        list.map((e) => LessonRef.fromJson(e as Map<String, dynamic>)).toList();
    return {for (final ref in refs) ref.contentId: ref};
  } catch (_) {
    return {};
  }
}

/// Records [lesson] in the index (replacing any older entry for the same
/// lesson, so titles stay current).
Future<void> rememberLessonRef(StudyStorage storage, LessonRef lesson) async {
  final refs = await readLessonRefs(storage);
  refs[lesson.contentId] = lesson;
  await storage.write(
    lessonRefsKey,
    jsonEncode(refs.values.map((r) => r.toJson()).toList()),
  );
}

/// Loads every lesson's notes into groups, sorted by course then lesson.
/// Lessons whose notes were all deleted are left out.
Future<List<NoteGroup>> loadAllNotes(StudyStorage storage) async {
  final refs = await readLessonRefs(storage);
  final groups = <NoteGroup>[];
  for (final lesson in refs.values) {
    final raw = await storage.read(lessonNotesKey(lesson.contentId));
    if (raw == null) continue;
    try {
      final notes = (jsonDecode(raw) as List<dynamic>)
          .map((e) => LessonNote.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.positionMs.compareTo(b.positionMs));
      if (notes.isNotEmpty) groups.add(NoteGroup(lesson: lesson, notes: notes));
    } catch (_) {
      // Skip a lesson whose notes are unreadable.
    }
  }
  groups.sort((a, b) {
    final byCourse = a.lesson.courseTitle.compareTo(b.lesson.courseTitle);
    return byCourse != 0
        ? byCourse
        : a.lesson.lessonTitle.compareTo(b.lesson.lessonTitle);
  });
  return groups;
}

/// Every note across every lesson, grouped by lesson. Refreshes whenever a
/// note is added or deleted (see [lessonNotesProvider]).
final myNotesProvider = FutureProvider.autoDispose<List<NoteGroup>>(
  (ref) => loadAllNotes(ref.watch(studyStorageProvider)),
);
