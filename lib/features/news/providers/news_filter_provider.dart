/// Riverpod provider for News search filtering.
///
/// Category selection now lives in [NewsFeedState] (`news_provider.dart`),
/// since the backend requires category filtering to always be a fresh
/// network request. This file only owns the search text — confirmed scope:
/// the backend has no `?q=` search endpoint yet, so search filters
/// client-side over whatever article(s) are already loaded, not the
/// backend's full history.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/news_model.dart';
import 'news_provider.dart';

/// [StateNotifier] holding the News screen's current search text.
class NewsSearchNotifier extends StateNotifier<String> {
  /// Constructs a [NewsSearchNotifier] with an empty query.
  NewsSearchNotifier() : super('');

  /// Updates the active search query.
  void setQuery(String query) => state = query;

  /// Resets the search query to an empty string.
  void clear() => state = '';
}

/// Provider holding the News screen's current search text.
final newsSearchProvider =
    StateNotifierProvider<NewsSearchNotifier, String>((ref) {
  return NewsSearchNotifier();
});

/// Case-insensitive substring match of [newsSearchProvider] against
/// [NewsFeedState.articles]' `title`/`content`.
///
/// Searches only the article(s) already fetched into memory for the active
/// category — there is no backend search endpoint to call instead, so this
/// is a "search what's loaded" filter, not a full-history search.
final filteredNewsProvider = Provider<List<News>>((ref) {
  final articles = ref.watch(newsFeedProvider).articles;
  final query = ref.watch(newsSearchProvider).trim().toLowerCase();
  if (query.isEmpty) return articles;

  return articles.where((item) {
    return item.title.toLowerCase().contains(query) ||
        item.content.toLowerCase().contains(query);
  }).toList();
});
