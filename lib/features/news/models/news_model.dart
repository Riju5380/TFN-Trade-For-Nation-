/// Data models for the News feature in TFN (Trade For Nation).
///
/// Mirrors the JSON shapes returned by the real backend — see
/// `NEWS_API_APP_DEVELOPER_GUIDE.md` §3.1–3.3. News never carries video (a
/// confirmed backend decision), and `imageUrl`/`category`/`publishedAt` are
/// all nullable — every screen that renders a [News] must handle that.
library;

/// A single news article, as returned by `GET /news`.
///
/// Note: this model intentionally has no `approved` field — approval
/// filtering happens entirely on the backend before an article is ever
/// returned by the API.
class News {
  /// Stable numeric identifier — safe to use as a local cache key.
  final int id;

  /// Headline title. Plain text, not pre-escaped for HTML.
  final String title;

  /// The full article body. There is no separate excerpt/short-description
  /// field — truncate this client-side for a preview.
  final String content;

  /// Absolute, ready-to-load image URL, or `null` if this article has no
  /// image at all (News is title + content + optional image only — never
  /// video).
  final String? imageUrl;

  /// The category's display name only (not an id/object), or `null` if the
  /// article has no category.
  final String? category;

  /// When the article was published, or `null` for the documented edge case
  /// of an admin-authored article whose `published_at` was never backfilled.
  final DateTime? publishedAt;

  /// Constructs a [News] article.
  const News({
    required this.id,
    required this.title,
    required this.content,
    this.imageUrl,
    this.category,
    this.publishedAt,
  });

  /// Parses a [News] article from the backend's JSON object shape.
  factory News.fromJson(Map<String, dynamic> json) {
    return News(
      id: json['id'] as int,
      title: json['title'] as String,
      content: json['content'] as String,
      imageUrl: json['image_url'] as String?,
      category: json['category'] as String?,
      publishedAt: json['published_at'] == null
          ? null
          : DateTime.parse(json['published_at'] as String),
    );
  }
}

/// A News category, as returned by `GET /news-categories`.
class NewsCategory {
  /// The category's numeric id — pass this as `category_id` when calling
  /// `GET /news`.
  final int id;

  /// The category's display name.
  final String name;

  /// Constructs a [NewsCategory].
  const NewsCategory({required this.id, required this.name});

  /// Parses a [NewsCategory] from the backend's JSON object shape.
  factory NewsCategory.fromJson(Map<String, dynamic> json) {
    return NewsCategory(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }
}

/// One page of the `GET /news` paginated response.
///
/// Parsed from Laravel's standard paginator envelope (`data`/`links`/`meta`)
/// — see `NEWS_API_APP_DEVELOPER_GUIDE.md` §3.3.
class NewsPage {
  /// The articles returned on this page.
  final List<News> articles;

  /// The page number this response represents.
  final int currentPage;

  /// The last page number available for the current query.
  final int lastPage;

  /// Whether another page can be fetched — mirrors `links.next != null`,
  /// which is the guide's recommended stop condition for infinite scroll.
  final bool hasNextPage;

  /// Constructs a [NewsPage].
  const NewsPage({
    required this.articles,
    required this.currentPage,
    required this.lastPage,
    required this.hasNextPage,
  });

  /// Parses a [NewsPage] from `GET /news`'s decoded JSON response.
  factory NewsPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as List<dynamic>;
    final meta = json['meta'] as Map<String, dynamic>;
    final links = json['links'] as Map<String, dynamic>;
    return NewsPage(
      articles: data
          .map((item) => News.fromJson(item as Map<String, dynamic>))
          .toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      hasNextPage: links['next'] != null,
    );
  }
}
