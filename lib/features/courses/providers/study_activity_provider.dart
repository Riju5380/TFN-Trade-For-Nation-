/// Keeps the student's local study activity (time, streak, last lesson).
library;

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/study_storage.dart';
import '../models/study_activity_model.dart';

/// Storage key for the study-activity JSON.
const String studyActivityKey = 'study_v1_activity';

/// Seconds of unsaved study time that trigger a write to storage. Study time
/// is counted every few seconds, and writing secure storage that often would
/// be wasteful, so it is batched; [StudyActivityNotifier.flush] saves the
/// rest when a lesson is left.
const int _saveEverySeconds = 30;

/// Holds the [StudyActivity] and saves it.
class StudyActivityNotifier extends StateNotifier<StudyActivity> {
  final StudyStorage _storage;
  int _unsavedSeconds = 0;

  /// Constructs the notifier and loads any saved activity.
  StudyActivityNotifier(this._storage) : super(const StudyActivity()) {
    _load();
  }

  Future<void> _load() async {
    final raw = await _storage.read(studyActivityKey);
    if (raw == null) return;
    try {
      final loaded = StudyActivity.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      // Merge with anything recorded while loading, so nothing is lost.
      final merged = Map<String, int>.from(loaded.secondsByDay);
      state.secondsByDay.forEach((day, secs) {
        merged[day] = (merged[day] ?? 0) + secs;
      });
      state = StudyActivity(
        secondsByDay: merged,
        lastLesson: state.lastLesson ?? loaded.lastLesson,
      );
    } catch (_) {
      // Corrupt data: start fresh rather than crash.
    }
  }

  Future<void> _save() async {
    _unsavedSeconds = 0;
    await _storage.write(studyActivityKey, jsonEncode(state.toJson()));
  }

  /// Adds [seconds] of study to today (or the day of [now]).
  void addSeconds(int seconds, {DateTime? now}) {
    if (seconds <= 0) return;
    final key = StudyActivity.dayKey(now ?? DateTime.now());
    final days = Map<String, int>.from(state.secondsByDay);
    days[key] = (days[key] ?? 0) + seconds;
    state = state.copyWith(secondsByDay: days);
    _unsavedSeconds += seconds;
    if (_unsavedSeconds >= _saveEverySeconds) _save();
  }

  /// Remembers [lesson] as the last lesson watched, and saves.
  Future<void> setLastLesson(LastLesson lesson) {
    state = state.copyWith(lastLesson: lesson);
    return _save();
  }

  /// Saves any study time not yet written. Call when leaving a lesson.
  Future<void> flush() async {
    if (_unsavedSeconds > 0) await _save();
  }
}

/// The student's local study activity.
final studyActivityProvider =
    StateNotifierProvider<StudyActivityNotifier, StudyActivity>(
  (ref) => StudyActivityNotifier(ref.watch(studyStorageProvider)),
);
