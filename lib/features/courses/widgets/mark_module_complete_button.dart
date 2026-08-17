/// Widget for the Courses feature.
///
/// Button shown under a module's video/document viewer to mark it complete.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/course_detail_provider.dart';

/// Marks module [moduleId] of course [courseId] complete (§5.20) when
/// tapped. Once [CourseModule.isCompleted] flips true, the button disables
/// itself and swaps to a "Module completed" label — Flutter's default
/// disabled `FilledButton` styling already renders that as grayed-out, so no
/// custom colors are needed here.
class MarkModuleCompleteButton extends ConsumerWidget {
  final int courseId;
  final int moduleId;

  /// Constructs a [MarkModuleCompleteButton] for [moduleId] of [courseId].
  const MarkModuleCompleteButton({
    super.key,
    required this.courseId,
    required this.moduleId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules =
        ref.watch(courseDetailProvider(courseId)).course?.modules ?? const [];
    final isCompleted =
        modules.any((module) => module.id == moduleId && module.isCompleted);

    return FilledButton.icon(
      onPressed: isCompleted
          ? null
          : () => ref
              .read(courseDetailProvider(courseId).notifier)
              .completeModule(moduleId),
      icon:
          Icon(isCompleted ? Icons.check_circle_rounded : Icons.check_rounded),
      label: Text(isCompleted ? 'Module completed' : 'Mark module complete'),
    );
  }
}
