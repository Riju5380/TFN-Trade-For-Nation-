/// Widget for the Courses feature.
///
/// Button shown under a module's video/document viewer to mark it complete.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/course_detail_provider.dart';

/// Marks module [moduleId] of course [courseId] complete (§5.20) when
/// tapped. Disabled — and labeled accordingly — in two cases: the module is
/// already complete, or the user hasn't yet consumed every openable content
/// item in it (every video played to the end, every PDF scrolled to its
/// last page — see [CourseModule.allContentConsumed]). Flutter's default
/// disabled `FilledButton` styling already renders both as grayed-out, so
/// no custom colors are needed here.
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
    final state = ref.watch(courseDetailProvider(courseId));
    final modules = state.course?.modules ?? const [];
    final isCompleted =
        modules.any((module) => module.id == moduleId && module.isCompleted);
    final ready = modules
        .where((module) => module.id == moduleId)
        .every((module) => module.allContentConsumed(state.consumedContentIds));

    final label = isCompleted
        ? 'Module completed'
        : (ready ? 'Mark module complete' : 'Finish this module to unlock');
    final icon = isCompleted
        ? Icons.check_circle_rounded
        : (ready ? Icons.check_rounded : Icons.hourglass_empty_rounded);

    return FilledButton.icon(
      onPressed: (isCompleted || !ready)
          ? null
          : () => ref
              .read(courseDetailProvider(courseId).notifier)
              .completeModule(moduleId),
      icon: Icon(icon),
      label: Text(label),
    );
  }
}
