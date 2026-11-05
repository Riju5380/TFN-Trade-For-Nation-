/// Category filter chip row for the Courses feed.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/course_categories_provider.dart';
import '../providers/courses_provider.dart';

/// Horizontally scrollable row of Course category filter chips.
///
/// Renders an "All" chip plus one chip per category from
/// [courseCategoriesProvider]. Tapping a chip calls
/// [CoursesFeedNotifier.selectCategory], which always triggers a fresh
/// network fetch — categories are never filtered client-side. Hides itself
/// entirely while categories are loading/errored/empty, since an empty
/// category list is a valid, expected backend state, not a bug.
class CourseCategoryChips extends ConsumerWidget {
  /// Constructs a [CourseCategoryChips] row.
  const CourseCategoryChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(courseCategoriesProvider);
    final selectedCategoryId =
        ref.watch(coursesFeedProvider).selectedCategoryId;

    return categoriesAsync.when(
      data: (categories) {
        if (categories.isEmpty) return const SizedBox.shrink();
        return SizedBox(
          height: 34.0,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: _CompactFilterChip(
                  label: 'All',
                  selected: selectedCategoryId == null,
                  onSelected: () => ref
                      .read(coursesFeedProvider.notifier)
                      .selectCategory(null),
                ),
              ),
              for (final category in categories)
                Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: _CompactFilterChip(
                    label: category.name,
                    selected: selectedCategoryId == category.id,
                    onSelected: () => ref
                        .read(coursesFeedProvider.notifier)
                        .selectCategory(category.id),
                  ),
                ),
            ],
          ),
        );
      },
      loading: () => const SizedBox(height: 34.0),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

/// One category pill: filled green-tint when selected, outlined otherwise.
class _CompactFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _CompactFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primaryContainer : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? Colors.transparent : colors.outlineVariant,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onSelected,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: selected
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
