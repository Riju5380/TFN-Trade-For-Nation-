/// Widget for the Courses feature.
///
/// One row in a course's module checklist (REQUIREMENTS.md §6: "module checklist").
library;

import 'package:flutter/material.dart';
import '../models/course_model.dart';

/// Displays one [CourseModule] with a type icon, title, and completion checkbox.
class ModuleTile extends StatelessWidget {
  /// The module to display.
  final CourseModule module;

  /// Called when the user taps the tile to toggle completion.
  ///
  /// Null when the owning course hasn't been purchased yet — modules are
  /// shown but not interactive until purchase.
  final VoidCallback? onToggle;

  /// Constructs a [ModuleTile] for the given [module].
  const ModuleTile({super.key, required this.module, this.onToggle});

  IconData _iconForType(ModuleType type) {
    switch (type) {
      case ModuleType.video:
        return Icons.play_circle_outline_rounded;
      case ModuleType.text:
        return Icons.article_outlined;
      case ModuleType.document:
        return Icons.description_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(_iconForType(module.type)),
      title: Text(module.title),
      trailing: Checkbox(
          value: module.completed,
          onChanged: onToggle == null ? null : (_) => onToggle!()),
      onTap: onToggle,
    );
  }
}
