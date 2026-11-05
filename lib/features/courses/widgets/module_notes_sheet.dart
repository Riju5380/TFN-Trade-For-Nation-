import 'package:flutter/material.dart';

/// Bottom sheet showing a "Notes" lesson's plain text (the course's own
/// written notes, not the student's personal video notes).
class ModuleNotesSheet extends StatelessWidget {
  /// The lesson's title.
  final String title;

  /// The notes text to show.
  final String notes;

  /// Constructs a [ModuleNotesSheet].
  const ModuleNotesSheet({super.key, required this.title, required this.notes});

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
