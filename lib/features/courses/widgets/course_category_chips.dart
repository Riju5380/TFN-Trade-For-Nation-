/// Category filter chip row for the Courses feed.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/tfn_category_chip_row.dart';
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
        return TfnCategoryChipRow(
          names: [for (final c in categories) c.name],
          ids: [for (final c in categories) c.id],
          selectedId: selectedCategoryId,
          onSelected: (id) =>
              ref.read(coursesFeedProvider.notifier).selectCategory(id),
        );
      },
      loading: () => const SizedBox(height: 48),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
