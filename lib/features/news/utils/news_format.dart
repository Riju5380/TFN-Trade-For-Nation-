/// Small text helpers shared by the News feed and article screens.
library;

import '../models/news_model.dart';

/// "5 mins ago" / "3 hours ago" / "2 days ago", or "Date unavailable" for
/// the documented `null` edge case (an article whose `published_at` was never
/// filled in) rather than crashing a date parser.
String newsAge(DateTime? publishedAt) {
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

/// A readable date and time, e.g. "4/11/2026 at 09:30", or "Date unavailable".
String newsFullDate(DateTime? publishedAt) {
  if (publishedAt == null) return 'Date unavailable';
  return '${publishedAt.day}/${publishedAt.month}/${publishedAt.year} at '
      '${publishedAt.hour.toString().padLeft(2, '0')}:'
      '${publishedAt.minute.toString().padLeft(2, '0')}';
}

/// Estimated reading time of [news] in whole minutes (at about 200 words a
/// minute, never less than 1). The API does not send one, so it is worked out
/// from the article text.
int readMinutes(News news) {
  final words =
      news.content.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return (words.length / 200).ceil().clamp(1, 999);
}
