/// Repository layer for the News feature.
///
/// Per ARCHITECTURE.md, the `repository/` layer is the only place that talks
/// to the backend/API — screens and providers go through [NewsRepository]
/// and never call [ApiClient] directly. This makes it easy to swap in a fake
/// implementation for widget tests (see `newsRepositoryProvider`) without
/// touching the real network.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/news_model.dart';

/// Everything the News screens need from the backend.
///
/// One method per endpoint documented in `NEWS_API_APP_DEVELOPER_GUIDE.md`
/// §3.1–3.2. Both endpoints require a Bearer [token] — News has no
/// public/anonymous access.
abstract class NewsRepository {
  /// `GET /news` (§3.1) — approved articles only, newest-published-first.
  /// Pass [categoryId] to filter server-side; omit it for every category.
  Future<NewsPage> fetchNews({
    int? categoryId,
    int page = 1,
    required String token,
  });

  /// `GET /news-categories` (§3.2) — the full, unpaginated category list.
  Future<List<NewsCategory>> fetchCategories({required String token});
}

/// Real [NewsRepository] implementation, calling the backend via [ApiClient].
class ApiNewsRepository implements NewsRepository {
  final ApiClient _client;

  /// Constructs an [ApiNewsRepository] using [client] to make requests.
  ApiNewsRepository(this._client);

  @override
  Future<NewsPage> fetchNews({
    int? categoryId,
    int page = 1,
    required String token,
  }) async {
    final json = await _client.get(
      '/news',
      query: {
        if (categoryId != null) 'category_id': '$categoryId',
        'page': '$page',
      },
      token: token,
    );
    return NewsPage.fromJson(json);
  }

  @override
  Future<List<NewsCategory>> fetchCategories({required String token}) async {
    final json = await _client.get('/news-categories', token: token);
    final data = json['data'] as List<dynamic>;
    return data
        .map((item) => NewsCategory.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}

/// Provider exposing the [NewsRepository] the app should use.
///
/// Overridden with a fake in widget tests so they don't hit the real
/// network — see `test/news_ui_test.dart`.
final newsRepositoryProvider = Provider<NewsRepository>((ref) {
  return ApiNewsRepository(ref.watch(apiClientProvider));
});
