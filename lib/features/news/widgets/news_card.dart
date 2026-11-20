/// Card widget for a single News article in the feed.
library;

import 'package:flutter/material.dart';
import '../models/news_model.dart';

/// Displays one [News] article: image (if present), category badge (if
/// present), title, a content preview, and a relative-time string —
/// falling back gracefully wherever the backend allows a field to be
/// `null` (see `NEWS_API_APP_DEVELOPER_GUIDE.md` §6's data-safety checklist).
class NewsCard extends StatelessWidget {
  /// The [News] article to display.
  final News news;

  /// Callback executed when the card is tapped.
  final VoidCallback onTap;

  /// Constructs a [NewsCard].
  const NewsCard({super.key, required this.news, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (news.imageUrl != null) _buildImageHeader(context),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (news.category != null) ...[
                    _buildCategoryBadge(context),
                    const SizedBox(height: 6.0),
                  ],
                  Text(
                    news.title,
                    style: const TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    news.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.0, color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    _formatDate(news.publishedAt),
                    style: TextStyle(fontSize: 11.0, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the article's image header — only called when [News.imageUrl]
  /// is non-null.
  Widget _buildImageHeader(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Image.network(
        news.imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: Colors.grey[300],
          child: const Icon(Icons.broken_image, size: 48, color: Colors.grey),
        ),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: Colors.grey[200],
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2.0),
            ),
          );
        },
      ),
    );
  }

  /// Builds a pill badge for [News.category] — only called when non-null.
  Widget _buildCategoryBadge(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Text(
        news.category!,
        style: TextStyle(
          fontSize: 11.0,
          fontWeight: FontWeight.bold,
          color: primaryColor,
        ),
      ),
    );
  }

  /// Formats [publishedAt] into a relative time string, falling back to
  /// "Date unavailable" for the documented `null` edge case rather than
  /// crashing a date parser.
  String _formatDate(DateTime? publishedAt) {
    if (publishedAt == null) return 'Date unavailable';
    final difference = DateTime.now().difference(publishedAt);
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} mins ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else {
      return '${difference.inDays} days ago';
    }
  }
}
