import 'package:flutter/material.dart';
import '../models/course_model.dart';

/// A row of small stat tiles under the course title: duration, students and
/// number of modules. A tile whose data is missing (e.g. no duration set) is
/// left out rather than showing a blank.
class CourseStatTiles extends StatelessWidget {
  /// The course to describe.
  final Course course;

  /// Constructs a [CourseStatTiles].
  const CourseStatTiles({super.key, required this.course});

  /// Formats a student count with thousands separators: `1240` -> `1,240`.
  static String _count(int n) {
    final digits = n.toString();
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }

  @override
  Widget build(BuildContext context) {
    final tiles = <_StatTile>[
      if (course.duration != null && course.duration!.isNotEmpty)
        _StatTile(
          icon: Icons.schedule_rounded,
          value: course.duration!,
          label: 'Duration',
        ),
      _StatTile(
        icon: Icons.groups_2_outlined,
        value: _count(course.studentCount),
        label: 'Students',
      ),
      if (course.modules.isNotEmpty)
        _StatTile(
          icon: Icons.layers_outlined,
          value: '${course.modules.length} '
              '${course.modules.length == 1 ? 'module' : 'modules'}',
          label: 'Curriculum',
        ),
    ];

    return Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: tiles[i]),
        ],
      ],
    );
  }
}

/// One stat tile: an icon, a value and a label.
class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colors.primary),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          Text(label, style: theme.textTheme.bodySmall?.copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}
