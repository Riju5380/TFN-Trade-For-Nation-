import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/course_content_args.dart';
import '../models/course_model.dart';
import '../providers/course_detail_provider.dart';
import '../widgets/module_notes_sheet.dart';

/// Opens the lesson video [contentId] of [courseId] in the video player,
/// optionally starting at [startAt] (otherwise it resumes where the student
/// left off).
///
/// Used by Home's "Continue learning" and the My Notes screen, which only
/// know ids, not the signed video address. This loads the course if needed
/// and, when the video's CloudFront cookies have expired, re-fetches the
/// course for fresh ones first (an expired cookie makes every request fail
/// with `403`, which would look like a broken video — §5.14a).
///
/// Returns `false` (and shows a message) if the lesson can't be played right
/// now, e.g. it is still processing or the student no longer has access.
Future<bool> openLessonVideo(
  BuildContext context,
  WidgetRef ref, {
  required int courseId,
  required int contentId,
  Duration? startAt,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final notifier = ref.read(courseDetailProvider(courseId).notifier);

  Course? course = ref.read(courseDetailProvider(courseId)).course;
  if (course == null) {
    await notifier.fetch();
    course = ref.read(courseDetailProvider(courseId)).course;
  }

  ModuleContent? content = course?.findContent(contentId);
  if (content?.video?.isExpired ?? false) {
    await notifier.refresh();
    course = ref.read(courseDetailProvider(courseId)).course;
    content = course?.findContent(contentId);
  }

  final video = content?.video;
  if (course == null || content == null || video == null || !video.isPlayable) {
    messenger.showSnackBar(
      const SnackBar(content: Text('This lesson is not available right now.')),
    );
    return false;
  }

  // Find the module that holds this lesson (needed by "Mark module complete").
  final module = course.modules.firstWhere(
    (m) => m.contents.any((c) => c.id == contentId),
    orElse: () => course!.modules.first,
  );

  if (!context.mounted) return false;
  context.push(
    '/course-content/video',
    extra: CourseContentArgs(
      url: video.hlsUrl!,
      httpHeaders: video.httpHeaders,
      expiresAt: video.expiresAt,
      title: content.title,
      courseId: courseId,
      moduleId: module.id,
      contentId: contentId,
      startAt: startAt,
    ),
  );
  return true;
}

/// A short, user-friendly line describing why an uploaded video can't be
/// played yet, or `null` if [content] has no such problem (§5.14a). Kept
/// generic on purpose — users don't need to see technical failure details.
String? videoStatusText(ModuleContent content) {
  if (content.payloadKind != ContentPayloadKind.videoNotReady) return null;
  switch (content.video!.status) {
    case VideoStatus.processing:
      return 'Video is being prepared — check back soon.';
    case VideoStatus.failed:
    case VideoStatus.unavailable:
    case VideoStatus.unknown:
    case VideoStatus.ready:
      return 'Video unavailable right now.';
  }
}

/// Opens one lesson, whatever its type, dispatched by
/// [ModuleContent.payloadKind] — never by the raw type label, since an Admin
/// can add new types without an app update (§9.1):
/// - video: the video player (see [openLessonVideo]);
/// - link: the video screen with the external URL;
/// - document: the document viewer;
/// - notes: marked consumed immediately and shown in a bottom sheet (there is
///   no playback or scroll-to-end for plain text);
/// - video not ready: a message saying so.
///
/// Used by a lesson row in the curriculum and by "Continue learning", so the
/// two always behave the same.
Future<void> openModuleContent(
  BuildContext context,
  WidgetRef ref, {
  required int courseId,
  required int moduleId,
  required ModuleContent content,
}) async {
  switch (content.payloadKind) {
    case ContentPayloadKind.video:
      await openLessonVideo(
        context,
        ref,
        courseId: courseId,
        contentId: content.id,
      );
    case ContentPayloadKind.videoNotReady:
      // Nothing to play yet — say why, so the tap visibly does something
      // instead of feeling broken.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(videoStatusText(content)!)),
      );
    case ContentPayloadKind.link:
      context.push(
        '/course-content/video',
        extra: CourseContentArgs(
          url: content.externalUrl!,
          title: content.title,
          courseId: courseId,
          moduleId: moduleId,
          contentId: content.id,
        ),
      );
    case ContentPayloadKind.document:
      context.push(
        '/course-content/document',
        extra: CourseContentArgs(
          url: content.documentUrl!,
          title: content.title,
          courseId: courseId,
          moduleId: moduleId,
          contentId: content.id,
        ),
      );
    case ContentPayloadKind.notes:
      // Opening the notes at all counts as "consumed" (see
      // `CourseModule.allContentConsumed`).
      ref
          .read(courseDetailProvider(courseId).notifier)
          .markContentConsumed(content.id);
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) =>
            ModuleNotesSheet(title: content.title, notes: content.notes!),
      );
    case ContentPayloadKind.none:
      // Locked, or an unlinked placeholder row (e.g. "Quiz", §9.1): nothing
      // to open.
      break;
  }
}

/// Whether [content] can actually be opened right now (a ready video, a
/// link, a document or notes). Locked items, unlinked placeholders and videos
/// still processing cannot.
bool isOpenableLesson(ModuleContent content) {
  switch (content.payloadKind) {
    case ContentPayloadKind.video:
    case ContentPayloadKind.link:
    case ContentPayloadKind.document:
    case ContentPayloadKind.notes:
      return true;
    case ContentPayloadKind.videoNotReady:
    case ContentPayloadKind.none:
      return false;
  }
}

/// What "Continue learning" should open in [course]: the first openable
/// lesson of the FIRST class that is not yet marked complete — a video, a
/// document, a link or notes, whichever comes first in that class.
///
/// It never skips ahead: while that class is unfinished it is always the one
/// offered, until the student ticks it complete. Returns `null` when every
/// class is complete, or when the first unfinished class has nothing
/// openable yet.
({CourseModule module, ModuleContent content})? nextLesson(Course course) {
  for (final module in course.modules) {
    if (module.isCompleted) continue;
    for (final content in module.contents) {
      if (isOpenableLesson(content)) return (module: module, content: content);
    }
    return null;
  }
  return null;
}
