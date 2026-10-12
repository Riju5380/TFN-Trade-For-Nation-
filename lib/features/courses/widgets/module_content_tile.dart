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
      subtitle: _videoStatusText(content) == null
          ? null
          : Text(
              _videoStatusText(content)!,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
      onTap: locked ? null : () => _openContent(context, ref),
      trailing: content.payloadKind == ContentPayloadKind.notes && !locked
          ? const Icon(Icons.expand_more_rounded)
          : null,
    );
  }

  /// Opens an uploaded, ready lesson video (§5.14a) in the video screen.
  ///
  /// The CloudFront cookies expire (~3 hours after the course was fetched).
  /// If they already have, re-fetch the course first and use the fresh
  /// cookies — an expired cookie makes every video request fail with `403`,
  /// which would look like a broken stream.
  Future<void> _openUploadedVideo(BuildContext context, WidgetRef ref) async {
    var video = content.video!;
    if (video.isExpired) {
      final notifier = ref.read(courseDetailProvider(courseId).notifier);
      await notifier.refresh();
      final fresh = ref
          .read(courseDetailProvider(courseId))
          .course
          ?.findContent(content.id)
          ?.video;
      if (fresh == null || !fresh.isPlayable) return;
      video = fresh;
    }
    if (!context.mounted) return;
    context.push(
      '/course-content/video',
      extra: CourseContentArgs(
        url: video.hlsUrl!,
        httpHeaders: video.httpHeaders,
        expiresAt: video.expiresAt,
        title: content.title,
        courseId: courseId,
        moduleId: moduleId,
        contentId: content.id,
      ),
    );
  }

  /// Opens this content item, dispatched by [ModuleContent.payloadKind].
  void _openContent(BuildContext context, WidgetRef ref) {
    switch (content.payloadKind) {
      case ContentPayloadKind.video:
        _openUploadedVideo(context, ref);
      case ContentPayloadKind.videoNotReady:
        // Nothing to play yet — repeat the status line as a SnackBar so the
        // tap visibly does something instead of feeling broken.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_videoStatusText(content)!)),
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
        // Notes are plain text with no playback/scroll-to-end concept —
        // opening the sheet at all is treated as "consumed" (see
        // `CourseModule.allContentConsumed`), unlike video/PDF which
        // require reaching the actual end of the content.
        ref
            .read(courseDetailProvider(courseId).notifier)
            .markContentConsumed(content.id);
        showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (context) =>
              _NotesSheet(title: content.title, notes: content.notes!),
        );
      case ContentPayloadKind.none:
        // Locked, or an unlinked "Quiz" placeholder row (§9.1) — nothing to
        // open. onTap is already null for these, so this is unreachable.
        break;
    }
  }
}

/// A short, user-friendly line describing why an uploaded video can't be
/// played yet, or `null` if [content] has no such problem (§5.14a). Kept
/// generic on purpose — users don't need to see technical failure details.
String? _videoStatusText(ModuleContent content) {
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
