/// Widget for the Courses feature.
///
/// One content row inside a [ModuleSection] — a single item from a
/// [CourseModule]'s `contents` list. Tapping a row either navigates to the
/// video/document screen (carrying its content id, so that screen can
/// report back once fully consumed — see `course_detail_provider.dart`'s
/// `markContentConsumed`) or, for Notes, records it consumed immediately
/// since there's nothing to watch/scroll through.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../streak/models/study_data.dart';
import '../../streak/providers/study_provider.dart';
import '../models/course_content_args.dart';
import '../models/course_model.dart';
import '../providers/course_detail_provider.dart';

/// Cosmetic icon lookup by [ModuleContent.contentType]'s raw label. Purely
/// decorative — an unrecognized type (an Admin adding a new one) falls back
/// gracefully to a generic icon rather than needing an app update.
const Map<String, IconData> _iconsByContentType = {
  'Video': Icons.play_circle_outline_rounded,
  'Links': Icons.link_rounded,
  'PDF': Icons.picture_as_pdf_outlined,
  'Documents': Icons.description_outlined,
  'Notes': Icons.notes_rounded,
  'Quiz': Icons.quiz_outlined,
};

/// Displays one [ModuleContent] row: locked → lock icon, no tap. Unlocked →
/// an icon for its [ModuleContent.contentType] and a tap action dispatched
/// by [ModuleContent.payloadKind] — never by the raw type string, since an
/// Admin can add new types without an app update (§9.1).
class ModuleContentTile extends ConsumerWidget {
  /// The content item to display.
  final ModuleContent content;

  /// The owning course's id — carried into [CourseContentArgs] so the
  /// video/document screen can offer a "Mark module complete" button.
  final int courseId;

  /// The owning module's id — see [courseId].
  final int moduleId;

  /// Constructs a [ModuleContentTile] for the given [content].
  const ModuleContentTile({
    super.key,
    required this.content,
    required this.courseId,
    required this.moduleId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final locked = content.locked;

    return ListTile(
      dense: true,
      leading: Icon(
        locked
            ? Icons.lock_outline_rounded
            : (_iconsByContentType[content.contentType] ??
                Icons.article_outlined),
        color: locked ? theme.colorScheme.onSurfaceVariant : null,
      ),
      title: Text(
        content.title,
        style: locked
            ? theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)
            : theme.textTheme.bodyMedium,
      ),
      onTap: locked
          ? null
          : () => openModuleContent(context, ref, courseId, moduleId, content),
      trailing: content.payloadKind == ContentPayloadKind.notes && !locked
          ? const Icon(Icons.expand_more_rounded)
          : null,
    );
  }
}

/// Where tapping a lesson should go: the route [path] and the [args] to pass.
class LessonTarget {
  /// The go_router path, e.g. `/course-content/video`.
  final String path;

  /// The arguments for that screen.
  final CourseContentArgs args;

  /// Constructs a [LessonTarget].
  const LessonTarget(this.path, this.args);
}

/// Works out which screen opens [content], or `null` when it opens none of
/// the full-screen viewers (notes, locked, a quiz placeholder, or an uploaded
/// video that is not playable yet).
///
/// Shared by [openModuleContent] and the video player's Lessons tab so both
/// send the learner to exactly the same place.
LessonTarget? lessonTarget(int courseId, int moduleId, ModuleContent content) {
  CourseContentArgs args(String url, {Map<String, String> headers = const {}}) {
    return CourseContentArgs(
      url: url,
      title: content.title,
      courseId: courseId,
      moduleId: moduleId,
      contentId: content.id,
      headers: headers,
    );
  }

  switch (content.payloadKind) {
    case ContentPayloadKind.video:
      final video = content.video!;
      if (!video.isPlayable) return null;
      // CloudFront needs the signed cookies on the playlist and on every
      // segment request.
      return LessonTarget(
        '/course-content/video',
        args(video.hlsUrl!, headers: {'Cookie': video.cookieHeader!}),
      );
    case ContentPayloadKind.link:
      return LessonTarget('/course-content/video', args(content.externalUrl!));
    case ContentPayloadKind.document:
      return LessonTarget(
          '/course-content/document', args(content.documentUrl!));
    case ContentPayloadKind.notes:
    case ContentPayloadKind.none:
      return null;
  }
}

/// Opens one lesson [content] of a course module — the video player, the
/// document viewer, or the notes sheet, depending on its payload kind.
///
/// Shared by [ModuleContentTile] (tapping a lesson row) and the course
/// page's "Continue learning" button, so both behave identically. Video and
/// document lessons are also remembered as the "Continue learning" target
/// shown on Home; the course title comes from the already-loaded course
/// detail (skipped if it is somehow not available).
///
/// With [replace] 	rue the new lesson replaces the current screen instead of
/// stacking on top (used when switching lessons inside the player).
void openModuleContent(
  BuildContext context,
  WidgetRef ref,
  int courseId,
  int moduleId,
  ModuleContent content, {
  bool replace = false,
}) {
  // An uploaded video that cannot play yet: say so instead of doing nothing,
  // so a tap never feels broken.
  final video = content.video;
  if (content.payloadKind == ContentPayloadKind.video &&
      video != null &&
      !video.isPlayable) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(video.unavailableMessage!)));
    return;
  }

  final target = lessonTarget(courseId, moduleId, content);
  if (target != null) {
    final courseTitle = ref.read(courseDetailProvider(courseId)).course?.title;
    if (courseTitle != null) {
      ref.read(studyProvider.notifier).recordLesson(LastLesson(
            courseId: courseId,
            courseTitle: courseTitle,
            lessonTitle: content.title,
          ));
    }
    if (replace) {
      context.pushReplacement(target.path, extra: target.args);
    } else {
      context.push(target.path, extra: target.args);
    }
    return;
  }

  if (content.payloadKind == ContentPayloadKind.notes) {
    // Notes are plain text with no playback/scroll-to-end concept — opening
    // the sheet at all is treated as "consumed" (see
    // `CourseModule.allContentConsumed`), unlike video/PDF which require
    // reaching the actual end of the content.
    ref
        .read(courseDetailProvider(courseId).notifier)
        .markContentConsumed(content.id);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) =>
          _NotesSheet(title: content.title, notes: content.notes!),
    );
  }
}

/// Bottom sheet showing a "Notes" content item's plain text.
class _NotesSheet extends StatelessWidget {
  final String title;
  final String notes;

  const _NotesSheet({required this.title, required this.notes});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Text(notes,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
          ],
        ),
      ),
    );
  }
}
