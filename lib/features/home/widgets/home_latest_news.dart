import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../news/providers/news_provider.dart';
import '../../news/widgets/news_card.dart';

/// "Latest news": the three newest approved stories, each the same compact
/// row used on the News tab, under a header with a "See all" link.
///
/// Hidden while there are no stories (still loading, or none published).
class HomeLatestNews extends ConsumerWidget {
  /// Constructs a [HomeLatestNews].
  const HomeLatestNews({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final articles = ref.watch(newsFeedProvider.select((s) => s.articles));
    if (articles.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Latest news',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 19)),
            TextButton(
              onPressed: () => context.go('/news'),
              style: TextButton.styleFrom(
                foregroundColor: colors.primary,
                minimumSize: const Size(44, 44),
              ),
              child: const Text('See all'),
            ),
          ],
        ),
        for (final story in articles.take(3))
          NewsCard(
            news: story,
            onTap: () => context.push('/news/detail', extra: story),
          ),
      ],
    );
  }
}
