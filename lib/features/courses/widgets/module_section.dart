/// Widget for the Courses feature.
///
/// One module in a course's curriculum: a header row (title, description,
/// mark-complete checkbox) plus its nested [ModuleContentTile] rows.
/// Replaces the old flat `ModuleTile` now that completion happens at the
/// module level (§5.20), not per content item.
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

  /// Called when the user taps the "mark complete" checkbox.
  ///
  /// `null` when the owning course hasn't been purchased yet, while a
  /// completion request for this module is already in flight, or while
  /// [showConsumeHint] is true (the user hasn't opened every video/PDF in
  /// this module yet) — the checkbox is disabled in all three cases.
  final VoidCallback? onMarkComplete;

  /// Shows a small hint under the module's description explaining why the
  /// checkbox is greyed out: the user has access and there's no request in
  /// flight, but they haven't yet played every video to the end or
  /// scrolled every PDF to its last page in this module (see
  /// `CourseModule.allContentConsumed`).
  final bool showConsumeHint;

  /// Constructs a [ModuleSection] for the given [module].
  const ModuleSection({
    super.key,
    required this.module,
    required this.courseId,
    this.onMarkComplete,
    this.showConsumeHint = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ExpansionTile(
      initiallyExpanded: true,
      title: Text(module.title, style: theme.textTheme.titleSmall),
      subtitle: (module.description == null && !showConsumeHint)
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (module.description != null) Text(module.description!),
                if (showConsumeHint)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      'Open every video/PDF below to unlock "mark complete"',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
              ],
            ),
      trailing: Checkbox(
        value: module.isCompleted,
        onChanged: onMarkComplete == null ? null : (_) => onMarkComplete!(),
      ),
      children: [
        for (final content in module.contents)
          ModuleContentTile(
            content: content,
            courseId: courseId,
            moduleId: module.id,
          ),
      ],
    );
  }
}
