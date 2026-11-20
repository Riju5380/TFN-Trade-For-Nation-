/// Data saved on the phone for the study streak and "Continue learning".
library;

import 'dart:convert';

/// The lesson the user opened most recently — what Home's "Continue
/// learning" card points back to.
class LastLesson {
  /// Id of the course the lesson belongs to (the card opens that course).
  final int courseId;

  /// The course's title, shown under the lesson title.
  final String courseTitle;

  /// The lesson (video or document) title.
  final String lessonTitle;

  /// Constructs a [LastLesson].
  const LastLesson({
    required this.courseId,
    required this.courseTitle,
    required this.lessonTitle,
  });

  /// Converts this lesson to JSON for storage.
  Map<String, dynamic> toJson() => {
        'courseId': courseId,
        'courseTitle': courseTitle,
        'lessonTitle': lessonTitle,
      };

  /// Reads a lesson back from stored JSON, or `null` if it is malformed.
  static LastLesson? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final courseId = json['courseId'];
    final courseTitle = json['courseTitle'];
    final lessonTitle = json['lessonTitle'];
    if (courseId is! int || courseTitle is! String || lessonTitle is! String) {
      return null;
    }
    return LastLesson(
      courseId: courseId,
      courseTitle: courseTitle,
      lessonTitle: lessonTitle,
    );
  }
}

/// Everything the study feature remembers between app launches.
///
/// Stored only on this phone (no backend), as one small JSON document.
class StudyData {
  /// Study time in seconds per calendar day, keyed `yyyy-MM-dd` (local time).
  final Map<String, int> secondsByDay;

  /// The weekly study goal in minutes (default 3 hours).
  final int weeklyGoalMinutes;

  /// The most recently opened lesson, if any.
  final LastLesson? lastLesson;

  /// Where the learner stopped in each lesson, so it can resume there.
  /// Keys are `v<contentId>` (seconds into a video) or `d<contentId>` (a
  /// document page number); see [videoKey] and [documentKey].
  final Map<String, int> positions;

  /// Constructs a [StudyData].
  const StudyData({
    this.secondsByDay = const {},
    this.weeklyGoalMinutes = defaultWeeklyGoalMinutes,
    this.lastLesson,
    this.positions = const {},
  });

  /// The [positions] key for a video lesson's saved position (in seconds).
  static String videoKey(int contentId) => 'v$contentId';

  /// The [positions] key for a document lesson's saved page number.
  static String documentKey(int contentId) => 'd$contentId';

  /// Weekly goal used until the user picks another (3 hours).
  static const int defaultWeeklyGoalMinutes = 180;

  /// A copy with the given fields replaced.
  StudyData copyWith({
    Map<String, int>? secondsByDay,
    int? weeklyGoalMinutes,
    LastLesson? lastLesson,
    Map<String, int>? positions,
  }) {
    return StudyData(
      secondsByDay: secondsByDay ?? this.secondsByDay,
      weeklyGoalMinutes: weeklyGoalMinutes ?? this.weeklyGoalMinutes,
      lastLesson: lastLesson ?? this.lastLesson,
      positions: positions ?? this.positions,
    );
  }

  /// Encodes this data as a JSON string for storage.
  String encode() => jsonEncode({
        'secondsByDay': secondsByDay,
        'weeklyGoalMinutes': weeklyGoalMinutes,
        'lastLesson': lastLesson?.toJson(),
        'positions': positions,
      });

  /// Decodes stored JSON. Anything missing or malformed falls back to the
  /// defaults rather than throwing, so a corrupted save never crashes Home.
  static StudyData decode(String? raw) {
    if (raw == null || raw.isEmpty) return const StudyData();
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return const StudyData();
      final days = <String, int>{};
      final rawDays = json['secondsByDay'];
      if (rawDays is Map) {
        rawDays.forEach((key, value) {
          if (key is String && value is int && value > 0) days[key] = value;
        });
      }
      final positions = <String, int>{};
      final rawPositions = json['positions'];
      if (rawPositions is Map) {
        rawPositions.forEach((key, value) {
          if (key is String && value is int && value > 0) {
            positions[key] = value;
          }
        });
      }
      final goal = json['weeklyGoalMinutes'];
      return StudyData(
        positions: positions,
        secondsByDay: days,
        weeklyGoalMinutes:
            goal is int && goal > 0 ? goal : StudyData.defaultWeeklyGoalMinutes,
        lastLesson: LastLesson.fromJson(json['lastLesson']),
      );
    } catch (_) {
      return const StudyData();
    }
  }
}
