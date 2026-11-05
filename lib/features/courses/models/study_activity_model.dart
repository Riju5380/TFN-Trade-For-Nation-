/// Local study-activity data behind the Home learning dashboard.
library;

/// Formats [seconds] of study time for display: `0 min`, `25 min`, `1h 20m`.
String formatStudyTime(int seconds) {
  final minutes = seconds ~/ 60;
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '${hours}h' : '${hours}h ${rest}m';
}

/// The lesson a student was last watching, so Home can offer "Continue
/// learning". Stored on the device only.
class LastLesson {
  /// Course the lesson belongs to.
  final int courseId;

  /// Module the lesson belongs to.
  final int moduleId;

  /// The lesson's content id.
  final int contentId;

  /// Course title for display (may be empty if it was not loaded yet).
  final String courseTitle;

  /// Lesson title for display.
  final String lessonTitle;

  /// Constructs a [LastLesson].
  const LastLesson({
    required this.courseId,
    required this.moduleId,
    required this.contentId,
    required this.courseTitle,
    required this.lessonTitle,
  });

  /// Converts to the stored JSON shape.
  Map<String, dynamic> toJson() => {
        'courseId': courseId,
        'moduleId': moduleId,
        'contentId': contentId,
        'courseTitle': courseTitle,
        'lessonTitle': lessonTitle,
      };

  /// Parses from the stored JSON shape.
  factory LastLesson.fromJson(Map<String, dynamic> json) => LastLesson(
        courseId: json['courseId'] as int,
        moduleId: json['moduleId'] as int,
        contentId: json['contentId'] as int,
        courseTitle: json['courseTitle'] as String? ?? '',
        lessonTitle: json['lessonTitle'] as String? ?? '',
      );
}

/// How much the student has studied, per calendar day, plus their last
/// lesson.
///
/// Study time counts seconds a lesson video was actually playing. It lives
/// only on this phone (the backend has no such API), so it is not shared
/// between devices.
class StudyActivity {
  /// Seconds studied, keyed by day (`2026-11-04`).
  final Map<String, int> secondsByDay;

  /// The last lesson watched, or `null` if none yet.
  final LastLesson? lastLesson;

  /// Constructs a [StudyActivity].
  const StudyActivity({this.secondsByDay = const {}, this.lastLesson});

  /// The key used for [day] in [secondsByDay], e.g. `2026-11-04`.
  static String dayKey(DateTime day) {
    final mm = day.month.toString().padLeft(2, '0');
    final dd = day.day.toString().padLeft(2, '0');
    return '${day.year}-$mm-$dd';
  }

  /// A day counts toward the streak once it has at least this much study.
  static const int streakThresholdSeconds = 60;

  /// Seconds studied on [day].
  int secondsOn(DateTime day) => secondsByDay[dayKey(day)] ?? 0;

  /// Seconds studied over the 7 days ending on [now] (today included).
  int weekSeconds(DateTime now) {
    var total = 0;
    for (var i = 0; i < 7; i++) {
      total += secondsOn(DateTime(now.year, now.month, now.day - i));
    }
    return total;
  }

  /// Consecutive days studied, counting back from today.
  ///
  /// If nothing was studied yet today the streak is not broken: it counts
  /// back from yesterday, so a student who studied yesterday still sees their
  /// streak until today ends.
  int streak(DateTime now) {
    var day = DateTime(now.year, now.month, now.day);
    if (secondsOn(day) < streakThresholdSeconds) {
      day = DateTime(day.year, day.month, day.day - 1);
    }
    var count = 0;
    while (secondsOn(day) >= streakThresholdSeconds) {
      count++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return count;
  }

  /// Returns a copy with the given fields replaced.
  StudyActivity copyWith({
    Map<String, int>? secondsByDay,
    LastLesson? lastLesson,
  }) =>
      StudyActivity(
        secondsByDay: secondsByDay ?? this.secondsByDay,
        lastLesson: lastLesson ?? this.lastLesson,
      );

  /// Converts to the stored JSON shape.
  Map<String, dynamic> toJson() => {
        'days': secondsByDay,
        'last': lastLesson?.toJson(),
      };

  /// Parses from the stored JSON shape.
  factory StudyActivity.fromJson(Map<String, dynamic> json) {
    final days = json['days'] as Map<String, dynamic>? ?? const {};
    final last = json['last'] as Map<String, dynamic>?;
    return StudyActivity(
      secondsByDay: days.map((k, v) => MapEntry(k, v as int)),
      lastLesson: last == null ? null : LastLesson.fromJson(last),
    );
  }
}
