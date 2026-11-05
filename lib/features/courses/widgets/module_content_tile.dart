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
import '../models/course_model.dart';
import '../utils/lesson_launcher.dart';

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
      subtitle: videoStatusText(content) == null
          ? null
          : Text(
              videoStatusText(content)!,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
      onTap: locked
          ? null
          : () => openModuleContent(
                context,
                ref,
                courseId: courseId,
                moduleId: moduleId,
                content: content,
              ),
      trailing: content.payloadKind == ContentPayloadKind.notes && !locked
          ? const Icon(Icons.expand_more_rounded)
          : null,
    );
  }
}
