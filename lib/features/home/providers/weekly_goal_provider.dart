/// The student's weekly study goal, kept on this phone.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/study_storage.dart';

/// Storage key for the weekly goal, in minutes.
const String weeklyGoalKey = 'study_v1_weekly_goal_min';

/// The goal used until the student picks one: 3 hours a week.
const int defaultWeeklyGoalMinutes = 180;

/// The goals the student can choose from, in minutes: 1h, 2h, 3h, 5h, 7h and
/// 10h (the longest).
const List<int> weeklyGoalChoices = [60, 120, 180, 300, 420, 600];

/// Holds the weekly goal in minutes and saves changes.
///
/// Like study time and streaks, the goal lives only on this phone (the
/// backend has no such data).
class WeeklyGoalNotifier extends StateNotifier<int> {
  final StudyStorage _storage;

  /// Constructs the notifier and loads any saved goal.
  WeeklyGoalNotifier(this._storage) : super(defaultWeeklyGoalMinutes) {
    _load();
  }

  Future<void> _load() async {
    final saved = int.tryParse(await _storage.read(weeklyGoalKey) ?? '');
    if (saved != null && saved > 0 && mounted) state = saved;
  }

  /// Sets and saves a new goal of [minutes] a week.
  Future<void> setGoal(int minutes) {
    state = minutes;
    return _storage.write(weeklyGoalKey, '$minutes');
  }
}

/// The weekly study goal, in minutes.
final weeklyGoalProvider = StateNotifierProvider<WeeklyGoalNotifier, int>(
  (ref) => WeeklyGoalNotifier(ref.watch(studyStorageProvider)),
);

/// Formats [minutes] as `35 min`, `3h` or `2h 25m`.
String formatMinutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}
