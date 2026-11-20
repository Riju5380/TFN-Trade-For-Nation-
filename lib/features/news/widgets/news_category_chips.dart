/// Category filter chip row for the News feed.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/tfn_category_chip_row.dart';
import '../providers/news_categories_provider.dart';
import '../providers/news_provider.dart';

/// Horizontally scrollable row of News category filter chips.
///
/// Renders an "All" chip plus one chip per category from
/// [newsCategoriesProvider]. Tapping a chip calls
/// [NewsFeedNotifier.selectCategory], which always triggers a fresh network
/// fetch — categories are never filtered client-side, per the API guide.
/// Hides itself entirely while categories are loading/errored/empty, since
/// an empty category list is a valid, expected backend state, not a bug.
class NewsCategoryChips extends ConsumerWidget {
  /// Constructs a [NewsCategoryChips] row.
  const NewsCategoryChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(newsCategoriesProvider);
    final selectedCategoryId = ref.watch(newsFeedProvider).selectedCategoryId;

    return categoriesAsync.when(
      data: (categories) {
        if (categories.isEmpty) return const SizedBox.shrink();
        return TfnCategoryChipRow(
          names: [for (final c in categories) c.name],
          ids: [for (final c in categories) c.id],
          selectedId: selectedCategoryId,
          onSelected: (id) =>
              ref.read(newsFeedProvider.notifier).selectCategory(id),
        );
      },
      loading: () => const SizedBox(height: 48),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
