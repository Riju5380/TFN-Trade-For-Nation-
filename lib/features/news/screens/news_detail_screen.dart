/// Detailed view screen for a single news post in TFN (Trade For Nation).
///
/// Handles rendering media placeholders for video news, full-size images for image news,
/// category tag, headline, publication date, and description body text.
library;

import 'package:flutter/material.dart';
import '../models/news_model.dart';

/// Detail screen displaying full content for a selected [News] item.
class NewsDetailScreen extends StatelessWidget {
  /// The selected [News] object passed via router extras.
  final News news;

  /// Constructs a [NewsDetailScreen] widget.
  const NewsDetailScreen({
    super.key,
    required this.news,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('News Detail'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMediaContainer(context),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8.0, vertical: 3.0),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4.0),
                    ),
                    child: Text(
                      news.category,
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    news.title,
                    style: const TextStyle(
                      fontSize: 20.0,
                      fontWeight: FontWeight.bold,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  Row(
                    children: [
                      Icon(Icons.access_time,
                          size: 14.0, color: Colors.grey[600]),
                      const SizedBox(width: 4.0),
                      Text(
                        _formatFormattedDate(news.publishedDate),
                        style: TextStyle(
                          fontSize: 12.0,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24.0, thickness: 1.0),
                  Text(
                    news.description,
                    style: const TextStyle(
                      fontSize: 15.0,
                      height: 1.6,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Renders media header content according to [news.type].
  ///
  /// Video news displays a placeholder player box. Image news displays a network image.
  /// Text-only description news returns an empty widget.
  Widget _buildMediaContainer(BuildContext context) {
    switch (news.type) {
      case NewsType.video:
        return AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            color: Colors.black87,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12.0),
                    decoration: const BoxDecoration(
                      color: Colors.white24,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 48.0,
                    ),
                  ),
                  const SizedBox(height: 12.0),
                  const Text(
                    'Video Player (Phase 4 integration)',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case NewsType.image:
        if (news.thumbnailUrl == null) return const SizedBox.shrink();
        return AspectRatio(
          aspectRatio: 16 / 9,
          child: Image.network(
            news.thumbnailUrl!,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: Colors.grey[300],
              child: const Center(
                child: Icon(Icons.broken_image, size: 48, color: Colors.grey),
              ),
            ),
          ),
        );
      case NewsType.description:
        return const SizedBox.shrink();
    }
  }

  /// Formats [dateTime] into a clean date string for display.
  String _formatFormattedDate(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
