import 'lesson_note_model.dart';

/// Identifies one lesson (and its course) so notes taken in it can be listed
/// together and opened again from the My Notes screen.
///
/// Notes themselves are stored per lesson id; this small record is what lets
/// My Notes show readable titles and jump back to the right video.
class LessonRef {
  /// The lesson's content id.
  final int contentId;

  /// The course it belongs to.
  final int courseId;

  /// The module it belongs to.
  final int moduleId;

  /// Course title, for grouping.
  final String courseTitle;

  /// Lesson title.
  final String lessonTitle;

  /// Constructs a [LessonRef].
  const LessonRef({
    required this.contentId,
    required this.courseId,
    required this.moduleId,
    required this.courseTitle,
    required this.lessonTitle,
  });

  /// Converts to the stored JSON shape.
  Map<String, dynamic> toJson() => {
        'contentId': contentId,
        'courseId': courseId,
        'moduleId': moduleId,
        'courseTitle': courseTitle,
        'lessonTitle': lessonTitle,
      };

  /// Parses from the stored JSON shape.
  factory LessonRef.fromJson(Map<String, dynamic> json) => LessonRef(
        contentId: json['contentId'] as int,
        courseId: json['courseId'] as int,
        moduleId: json['moduleId'] as int,
        courseTitle: json['courseTitle'] as String? ?? '',
        lessonTitle: json['lessonTitle'] as String? ?? '',
      );
}

/// One lesson together with the notes taken in it.
class NoteGroup {
  /// The lesson.
  final LessonRef lesson;

  /// Its notes, in video order.
  final List<LessonNote> notes;

  /// Constructs a [NoteGroup].
  const NoteGroup({required this.lesson, required this.notes});
}
