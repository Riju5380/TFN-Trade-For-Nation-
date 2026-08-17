/// Navigation arguments for the video/document module-content screens.
library;

/// Bundles what the video player and document viewer screens need,
/// passed via `go_router`'s `extra` from [ModuleContentTile] or
/// `certifications_screen.dart`.
class CourseContentArgs {
  /// The `external_url` (video screen) or `document_url`/`file_url`
  /// (document screen) to open.
  final String url;

  /// Display title shown in the screen's app bar.
  final String title;

  /// The owning course's id, if this content belongs to a course module —
  /// `null` when reused for a certificate's `file_url`, which suppresses
  /// the "Mark module complete" button (meaningless in that context).
  final int? courseId;

  /// The specific module id to mark complete, if [courseId] is set.
  final int? moduleId;

  /// Constructs [CourseContentArgs].
  const CourseContentArgs({
    required this.url,
    required this.title,
    this.courseId,
    this.moduleId,
  });
}
