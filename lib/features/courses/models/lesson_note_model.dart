/// A personal note a student attaches to a moment in a lesson video.
library;

/// Formats [d] as `m:ss`, or `h:mm:ss` once it reaches an hour.
String formatClock(Duration d) {
  final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:$ss';
  }
  return '$minutes:$ss';
}

/// One timestamped note on a lesson video.
///
/// Stored only on the device (see `study_storage.dart`): the backend has no
/// notes API.
class LessonNote {
  /// Unique id (creation time in microseconds), used to delete the note.
  final String id;

  /// Where in the video the note was taken, in milliseconds.
  final int positionMs;

  /// The note's text.
  final String text;

  /// Constructs a [LessonNote].
  const LessonNote({
    required this.id,
    required this.positionMs,
    required this.text,
  });

  /// The note's video position as a [Duration].
  Duration get position => Duration(milliseconds: positionMs);

  /// The position formatted for display, e.g. `6:32`.
  String get timeLabel => formatClock(position);

  /// Converts this note to its stored JSON shape.
  Map<String, dynamic> toJson() => {
        'id': id,
        'positionMs': positionMs,
        'text': text,
      };

  /// Parses a note from its stored JSON shape.
  factory LessonNote.fromJson(Map<String, dynamic> json) {
    return LessonNote(
      id: json['id'] as String,
      positionMs: json['positionMs'] as int,
      text: json['text'] as String,
    );
  }
}
