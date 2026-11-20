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

  /// The specific content item id within that module — set alongside
  /// [courseId]/[moduleId] so the video/document screen can report "this
  /// content item was fully consumed" (video played to the end, PDF
  /// scrolled to its last page) back to `CourseDetailNotifier`, gating the
  /// module's "mark complete" checkbox/button.
  final int? contentId;

  /// Extra HTTP headers the video player must send on every request —
  /// the CloudFront `Cookie` header for an uploaded (HLS) lesson video.
  /// Empty for plain links and documents.
  final Map<String, String> headers;

  /// Constructs [CourseContentArgs].
  const CourseContentArgs({
    required this.url,
    required this.title,
    this.courseId,
    this.moduleId,
    this.contentId,
    this.headers = const {},
  });
}
