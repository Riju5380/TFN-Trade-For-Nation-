/// The data model for a lesson note saved on the phone.
library;

/// Whether a note was taken while watching a video or reading a document.
enum NoteKind {
  /// Saved at a moment in a lesson video; [Note.position] is in seconds.
  video,

  /// Saved on a page of a lesson document; [Note.position] is the page number.
  document,
}

/// One note the user wrote while studying a lesson.
///
/// Notes live only on this phone (no backend). Each carries enough about its
/// lesson (course and lesson titles) to be listed and grouped on the My Notes
/// screen without loading the course again.
class Note {
  /// Unique id (creation time in microseconds, as text).
  final String id;

  /// Whether this is a video or a document note.
  final NoteKind kind;

  /// Id of the course the lesson belongs to.
  final int courseId;

  /// The course title, used to group notes.
  final String courseTitle;

  /// The lesson (video or document) title.
  final String lessonTitle;

  /// Seconds into the video, or the document page number (see [kind]).
  final int position;

  /// What the user wrote.
  final String text;

  /// When the note was written.
  final DateTime createdAt;

  /// Constructs a [Note].
  const Note({
    required this.id,
    required this.kind,
    required this.courseId,
    required this.courseTitle,
    required this.lessonTitle,
    required this.position,
    required this.text,
    required this.createdAt,
  });

  /// The "0:03" / "1:02:05" label for a video note's [position], or
  /// "Page 4" for a document note.
  String get positionLabel =>
      kind == NoteKind.video ? formatNoteTimestamp(position) : 'Page $position';

  /// Converts this note to JSON for storage.
  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'courseId': courseId,
        'courseTitle': courseTitle,
        'lessonTitle': lessonTitle,
        'position': position,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  /// Reads a note back from stored JSON, or returns `null` when the entry is
  /// malformed (so one bad entry can never hide all the others).
  static Note? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final kind = json['kind'];
    final courseId = json['courseId'];
    final courseTitle = json['courseTitle'];
    final lessonTitle = json['lessonTitle'];
    final position = json['position'];
    final text = json['text'];
    final createdAt = json['createdAt'];
    if (id is! String ||
        kind is! String ||
        courseId is! int ||
        courseTitle is! String ||
        lessonTitle is! String ||
        position is! int ||
        text is! String ||
        createdAt is! String) {
      return null;
    }
    final parsedDate = DateTime.tryParse(createdAt);
    if (parsedDate == null) return null;
    return Note(
      id: id,
      kind: kind == 'document' ? NoteKind.document : NoteKind.video,
      courseId: courseId,
      courseTitle: courseTitle,
      lessonTitle: lessonTitle,
      position: position,
      text: text,
      createdAt: parsedDate,
    );
  }
}

/// Formats [seconds] as "m:ss", or "h:mm:ss" from one hour up: `3` -> `0:03`,
/// `125` -> `2:05`, `3725` -> `1:02:05`.
String formatNoteTimestamp(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;
  final hours = safe ~/ 3600;
  final minutes = (safe % 3600) ~/ 60;
  final secs = (safe % 60).toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:$secs';
  }
  return '$minutes:$secs';
}
