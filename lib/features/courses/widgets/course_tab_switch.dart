/// Widget for the Courses feature.
///
/// The Explore / Purchased switch at the top of the Courses tab.
library;

import 'package:flutter/material.dart';

/// A pill-style two-way switch ("Explore" | "Purchased") bound to the
/// nearest [DefaultTabController], so it stays in step with the swipeable
/// pages beneath it and with the copy shown on the other tab.
///
/// [purchasedCount] is shown as a small badge next to "Purchased" when it is
/// above zero.
class CourseTabSwitch extends StatelessWidget {
  /// How many courses the student owns (0 hides the badge).
  final int purchasedCount;

  /// Constructs a [CourseTabSwitch].
  const CourseTabSwitch({super.key, this.purchasedCount = 0});

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      // Rebuilds on every frame of a swipe, so the highlight follows the page.
      child: AnimatedBuilder(
        animation: controller.animation!,
        builder: (context, _) {
          final selected = controller.animation!.value.round();
          return Row(
            children: [
              _Segment(
                label: 'Explore',
                selected: selected == 0,
                onTap: () => controller.animateTo(0),
              ),
              const SizedBox(width: 4),
              _Segment(
                label: 'Purchased',
                count: purchasedCount,
                selected: selected == 1,
                onTap: () => controller.animateTo(1),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One half of the [CourseTabSwitch].
class _Segment extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = selected ? colors.onPrimary : colors.onSurfaceVariant;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? colors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: SizedBox(
              height: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style:
                        theme.textTheme.labelLarge?.copyWith(color: foreground),
                  ),
                  if (count > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      constraints: const BoxConstraints(minWidth: 20),
                      height: 20,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? colors.onPrimary
                            : colors.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontFamily: 'JetBrainsMono',
                          fontSize: 11,
                          color: colors.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
