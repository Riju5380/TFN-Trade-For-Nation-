/// Data models for the News feature in TFN (Trade For Nation).
///
/// Defines [NewsType] and [News] model representing financial/market news articles.
library;

/// Represents the type of media attached to a news post.
enum NewsType {
  /// News item containing a video update.
  video,

  /// News item containing an image.
  image,

  /// Text-only news update with no media asset.
  description,
}

/// Data class representing a news item displayed in the news feed.
///
/// Note: This model intentionally does NOT include an `approved` field.
/// Approval filtering is performed on the backend/admin side before the client
/// receives news data via the API.
class News {
  /// Unique identifier for the news item.
  final String id;

  /// Headline title of the news post.
  final String title;

  /// Media classification of the news item ([NewsType.video], [NewsType.image], or [NewsType.description]).
  final NewsType type;

  /// Topic category tag assigned by admin (e.g. "RBI Policy", "IPO", "Forex").
  final String category;

  /// Optional thumbnail URL for video or image news types.
  final String? thumbnailUrl;

  /// Full text content/body of the news post.
  final String description;

  /// Date and time when the news item was published.
  final DateTime publishedDate;

  /// Constructs a [News] instance.
  const News({
    required this.id,
    required this.title,
    required this.type,
    required this.category,
    this.thumbnailUrl,
    required this.description,
    required this.publishedDate,
  });
}
