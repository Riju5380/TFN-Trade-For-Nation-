/// The story row used throughout the News feed.
library;

import 'package:flutter/material.dart';
import '../../../core/widgets/app_banner.dart';
import '../models/news_model.dart';
import '../utils/news_format.dart';

/// A compact story row: category and age above a three-line headline, with a
/// small square picture (or the default banner) on the right.
///
/// When the headline is shorter than three lines, the first words of the
/// article fill the rest of the space, so every row has the same height and
/// look whatever the headline length (a short headline would otherwise leave
/// an empty gap beside the picture).
class NewsCard extends StatelessWidget {
  /// The [News] article to display.
  final News news;

  /// Callback executed when the row is tapped.
  final VoidCallback onTap;

  /// How many lines the headline and the excerpt share between them.
  static const int _maxTitleLines = 3;

  /// Constructs a [NewsCard].
  const NewsCard({super.key, required this.news, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final category = news.category;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.outlineVariant)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (category != null) ...[
                        Flexible(
                          child: Text(
                            category,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'JetBrainsMono',
                              fontSize: 12,
                              color: colors.primary,
                            ),
                          ),
                        ),
                        Text(
                          '  ·  ',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                      Text(
                        newsAge(news.publishedAt),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LayoutBuilder(
                    builder: (context, box) {
                      final titleStyle =
                          theme.textTheme.titleSmall?.copyWith(height: 1.3);
                      // Measure the headline to see how many lines it takes.
                      final painter = TextPainter(
                        text: TextSpan(text: news.title, style: titleStyle),
                        maxLines: _maxTitleLines,
                        textDirection: Directionality.of(context),
                        textScaler: MediaQuery.textScalerOf(context),
                      )..layout(maxWidth: box.maxWidth);
                      final titleLines = painter.computeLineMetrics().length;
                      final excerptLines = _maxTitleLines - titleLines;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            news.title,
                            maxLines: _maxTitleLines,
                            overflow: TextOverflow.ellipsis,
                            style: titleStyle,
                          ),
                          if (excerptLines > 0) ...[
                            const SizedBox(height: 4),
                            Text(
                              news.content.replaceAll(RegExp(r'\s+'), ' '),
                              maxLines: excerptLines,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 92,
                height: 92,
                child: AppBannerImage(imageUrl: news.imageUrl),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
