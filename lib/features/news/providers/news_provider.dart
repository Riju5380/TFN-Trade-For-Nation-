/// Riverpod provider for the News feature.
///
/// Exposes the list of financial news items for the news feed.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../mock_data/news_items.dart';
import '../models/news_model.dart';

/// Provider providing the list of available [News] articles.
///
/// Returns mock data during Phase 1. Will be updated in Phase 4 to fetch from API.
final newsListProvider = Provider<List<News>>((ref) {
  return mockNewsItems;
});
