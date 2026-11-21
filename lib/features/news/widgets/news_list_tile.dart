import 'package:flutter/material.dart';
import '../models/news_model.dart';

/// "5 mins ago" / "3 hours ago" / "91 days ago" for [publishedAt], or
/// "Date unavailable" when the backend sent no date (a documented edge
/// case).
String formatNewsAge(DateTime? publishedAt, {DateTime? now}) {
  if (publishedAt == null) return 'Date unavailable';
  final difference = (now ?? DateTime.now()).difference(publishedAt);
  if (difference.inMinutes < 60) return '${difference.inMinutes} mins ago';
  if (difference.inHours < 24) return '${difference.inHours} hours ago';
  return '${difference.inDays} days ago';
}

/// A flat news row for lists: a small green category label with the age,
/// the headline, a two-line preview, and a rounded thumbnail on the right.
///
/// Used by Home's "Latest news" and the News tab, with a hairline divider
/// between rows (added by the caller).
class NewsListTile extends StatelessWidget {
  /// The article to show.
  final News news;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  /// Constructs a [NewsListTile].
  const NewsListTile({super.key, required this.news, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final imageUrl = news.imageUrl;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        if (news.category != null)
                          TextSpan(
                            text: news.category,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (news.category != null)
                          TextSpan(
                            text: '  ·  ',
                            style: theme.textTheme.bodySmall,
                          ),
                        TextSpan(
                          text: formatNewsAge(news.publishedAt),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    news.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    news.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (imageUrl != null) ...[
              const SizedBox(width: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  imageUrl,
                  width: 108,
                  height: 108,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 108,
                    height: 108,
                    color: scheme.surfaceContainerHigh,
                    child: Icon(Icons.image_not_supported_outlined,
                        color: scheme.onSurfaceVariant),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
