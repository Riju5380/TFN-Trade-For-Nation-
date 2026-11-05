/// Widget for the Courses feature.
///
/// One module (a "class") in a course's curriculum, drawn as a rounded card:
/// a header row (mark-complete checkbox, title, lesson count, description)
/// plus its nested [ModuleContentTile] rows. Replaces the old flat
/// `ModuleTile` now that completion happens at the module level (§5.20), not
/// per content item.
///
/// For a course the user hasn't bought, the checkbox is replaced by a numbered
/// badge and a lock, and the card starts collapsed so the page stays short.
library;

import 'package:flutter/material.dart';
import '../models/course_model.dart';
import 'module_content_tile.dart';

/// Displays one [CourseModule]: header + expandable list of its [contents].
class ModuleSection extends StatelessWidget {
  /// The module to display.
  final CourseModule module;

  /// The owning course's id — passed down to each [ModuleContentTile].
  final int courseId;

  /// Whether the user owns the course. When `false` the card is collapsed,
  /// shows a lock, and has no checkbox.
  final bool hasAccess;

  /// This module's 1-based position, shown in the badge while the course is
  /// not owned.
  final int number;

  /// Called when the user taps the "mark complete" checkbox.
  ///
  /// `null` when the owning course hasn't been purchased yet, while a
  /// completion request for this module is already in flight, or while
  /// [showConsumeHint] is true (the user hasn't opened every video/PDF in
  /// this module yet) — the checkbox is disabled in all three cases.
  final VoidCallback? onMarkComplete;

  /// Shows a small hint under the module's description explaining why the
  /// checkbox is greyed out: the user has access and there's no request in
  /// flight, but hasn't opened every video/PDF in this module yet.
  final bool showConsumeHint;

  /// Constructs a [ModuleSection].
  const ModuleSection({
    super.key,
    required this.module,
    required this.courseId,
    this.hasAccess = true,
    this.number = 1,
    this.onMarkComplete,
    this.showConsumeHint = false,
  });

  /// "1 lesson" / "3 lessons", plus " · complete" once the module is done.
  String get _summary {
    final count = module.contents.length;
    final lessons = '$count ${count == 1 ? 'lesson' : 'lessons'}';
    // "complete" only means something to someone who owns the course.
    return hasAccess && module.isCompleted ? '$lessons · complete' : lessons;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        // Hides ExpansionTile's own divider lines; the card's border is enough.
        data: theme.copyWith(
          dividerColor: Colors.transparent,
          // Keeps the checkbox/number close to the title.
          listTileTheme: const ListTileThemeData(
            minLeadingWidth: 0,
            horizontalTitleGap: 6,
          ),
        ),
        child: ExpansionTile(
          // A new key when access changes makes the card rebuild, so buying a
          // course opens its curriculum straight away.
          key: ValueKey('module-${module.id}-$hasAccess'),
          // Owned courses start open so lessons are one tap away; unowned
          // ones start collapsed to keep the page short.
          initiallyExpanded: hasAccess,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          leading: hasAccess
              ? Checkbox(
                  value: module.isCompleted,
                  onChanged:
                      onMarkComplete == null ? null : (_) => onMarkComplete!(),
                )
              : Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$number',
                    style: TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 12,
                      color: colors.primary,
                    ),
                  ),
                ),
          title: Text(module.title, style: theme.textTheme.titleSmall),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (module.description != null) Text(module.description!),
              Text(_summary, style: theme.textTheme.bodySmall),
              if (showConsumeHint)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    'Open every video/PDF below to unlock "mark complete"',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
            ],
          ),
          trailing: hasAccess
              ? null
              : Icon(Icons.lock_outline_rounded,
                  size: 18, color: colors.onSurfaceVariant),
          children: [
            for (final content in module.contents)
              ModuleContentTile(
                content: content,
                courseId: courseId,
                moduleId: module.id,
              ),
          ],
        ),
      ),
    );
  }
}
