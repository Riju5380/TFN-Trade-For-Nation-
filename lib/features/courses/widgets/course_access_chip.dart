import 'package:flutter/material.dart';
import '../models/course_model.dart';

/// A small pill telling a premium student how long they keep a purchased
/// course: "Lifetime access", "30-day access", "12 days left" or
/// "Access expired".
///
/// Colors carry the meaning: gold for lifetime (a premium perk), green for a
/// normal window, saffron when it is about to run out, red when it has.
/// What it says comes from [Course.access], which never invents a countdown
/// the backend did not send.
class CourseAccessChip extends StatelessWidget {
  /// The course whose access to describe.
  final Course course;

  /// Constructs a [CourseAccessChip].
  const CourseAccessChip({super.key, required this.course});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final info = course.access();

    final (Color background, Color foreground, IconData icon) =
        switch (info.kind) {
      CourseAccessKind.lifetime => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
          Icons.all_inclusive_rounded,
        ),
      CourseAccessKind.limited => (
          colors.primaryContainer,
          colors.onPrimaryContainer,
          Icons.schedule_rounded,
        ),
      CourseAccessKind.expiringSoon => (
          colors.secondaryContainer,
          colors.onSecondaryContainer,
          Icons.hourglass_bottom_rounded,
        ),
      CourseAccessKind.expired => (
          colors.errorContainer,
          colors.onErrorContainer,
          Icons.lock_clock_rounded,
        ),
    };

    return Semantics(
      label: info.label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 6),
            Text(
              info.label,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
