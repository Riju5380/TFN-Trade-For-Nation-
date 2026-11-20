/// Riverpod state for the study streak, weekly goal and "Continue learning".
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/study_data.dart';
import '../study_logic.dart';
import '../study_storage.dart';

/// How many days of history are kept; older days are dropped when saving so
/// the stored document stays tiny.
const int _keepDays = 120;

/// What the study notifier exposes: the saved [data] and whether it has
/// finished loading from the phone yet.
class StudyState {
  /// The study data (empty defaults until [isLoaded]).
  final StudyData data;

  /// Whether the saved data has been read from storage.
  final bool isLoaded;

  /// Constructs a [StudyState].
  const StudyState({this.data = const StudyData(), this.isLoaded = false});
}

/// Records study time and persists it on the phone.
///
/// Study time is added in small chunks by `StudySession` while a video is
/// playing or a document is open; this notifier only stores and exposes it.
/// Every storage call is wrapped so a storage problem can never crash the
/// app — at worst the streak simply isn't remembered.
class StudyNotifier extends StateNotifier<StudyState> {
  final StudyStorage _storage;
  final DateTime Function() _clock;

  /// Set once the user changes the goal, so a late-finishing load does not
  /// overwrite their choice.
  bool _goalTouched = false;

  /// Constructs a [StudyNotifier] and starts loading the saved data.
  StudyNotifier(this._storage, this._clock) : super(const StudyState()) {
    _load();
  }

  /// Reads the saved data, merging anything recorded while it was loading.
  Future<void> _load() async {
    StudyData stored;
    try {
      stored = await _storage.read();
    } catch (_) {
      stored = const StudyData();
    }
    if (!mounted) return;

    final merged = Map<String, int>.from(stored.secondsByDay);
    state.data.secondsByDay.forEach((day, seconds) {
      merged[day] = (merged[day] ?? 0) + seconds;
    });
    state = StudyState(
      isLoaded: true,
      data: StudyData(
        secondsByDay: merged,
        weeklyGoalMinutes: _goalTouched
            ? state.data.weeklyGoalMinutes
            : stored.weeklyGoalMinutes,
        lastLesson: state.data.lastLesson ?? stored.lastLesson,
        // Positions saved while the read was in flight win over stored ones.
        positions: {...stored.positions, ...state.data.positions},
      ),
    );
  }

  /// Remembers where the learner is in a lesson: [key] comes from
  /// `StudyData.videoKey` / `StudyData.documentKey`, [value] is seconds or a
  /// page number. A value of 0 or less clears the saved position.
  void savePosition(String key, int value) {
    final positions = Map<String, int>.from(state.data.positions);
    if (value <= 0) {
      positions.remove(key);
    } else {
      positions[key] = value;
    }
    _update(state.data.copyWith(positions: positions));
  }

  /// The saved position for [key], or 0 when there is none.
  int positionFor(String key) => state.data.positions[key] ?? 0;

  /// Adds [seconds] of study to today.
  void addStudySeconds(int seconds) {
    if (seconds <= 0) return;
    final key = dayKey(_clock());
    final days = Map<String, int>.from(state.data.secondsByDay);
    days[key] = (days[key] ?? 0) + seconds;
    _update(state.data.copyWith(secondsByDay: days));
  }

  /// Sets the weekly study goal, in minutes.
  void setWeeklyGoalMinutes(int minutes) {
    _goalTouched = true;
    _update(state.data.copyWith(weeklyGoalMinutes: minutes));
  }

  /// Remembers [lesson] as the one to continue from.
  void recordLesson(LastLesson lesson) {
    _update(state.data.copyWith(lastLesson: lesson));
  }

  /// Applies [data] to the state and saves it (without waiting).
  void _update(StudyData data) {
    if (!mounted) return;
    state = StudyState(data: data, isLoaded: state.isLoaded);
    _save(data);
  }

  /// Saves [data] after dropping days older than [_keepDays].
  void _save(StudyData data) {
    final oldest = dayKey(DateTime(
      _clock().year,
      _clock().month,
      _clock().day - _keepDays,
    ));
    final kept = Map<String, int>.fromEntries(
      data.secondsByDay.entries.where((e) => e.key.compareTo(oldest) >= 0),
    );
    _storage.write(data.copyWith(secondsByDay: kept)).catchError((_) {});
  }
}

/// The clock the study feature reads "now" from — overridable in tests so
/// streak behaviour can be checked on fixed dates.
final studyClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Provider exposing the study state and its notifier.
final studyProvider = StateNotifierProvider<StudyNotifier, StudyState>((ref) {
  return StudyNotifier(
    ref.watch(studyStorageProvider),
    ref.watch(studyClockProvider),
  );
});

/// What Home needs to draw the streak card, worked out from [StudyState].
class StudySummary {
  /// Current streak in days.
  final int streak;

  /// Whether today already has enough study to count.
  final bool studiedToday;

  /// Study seconds so far this week (Monday to now).
  final int weeklySeconds;

  /// The weekly goal in minutes.
  final int goalMinutes;

  /// The lesson to continue from, if any.
  final LastLesson? lastLesson;

  /// Constructs a [StudySummary].
  const StudySummary({
    required this.streak,
    required this.studiedToday,
    required this.weeklySeconds,
    required this.goalMinutes,
    required this.lastLesson,
  });

  /// How far through the weekly goal the user is, from 0.0 to 1.0.
  double get goalProgress {
    final goalSeconds = goalMinutes * 60;
    if (goalSeconds <= 0) return 0;
    return (weeklySeconds / goalSeconds).clamp(0.0, 1.0);
  }
}

/// The derived [StudySummary] for Home.
final studySummaryProvider = Provider<StudySummary>((ref) {
  final data = ref.watch(studyProvider).data;
  final now = ref.watch(studyClockProvider)();
  return StudySummary(
    streak: currentStreak(data.secondsByDay, now),
    studiedToday: studiedToday(data.secondsByDay, now),
    weeklySeconds: weeklySeconds(data.secondsByDay, now),
    goalMinutes: data.weeklyGoalMinutes,
    lastLesson: data.lastLesson,
  );
});
