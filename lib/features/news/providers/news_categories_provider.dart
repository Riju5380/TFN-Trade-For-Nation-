/// Riverpod provider for the News category list.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/news_model.dart';
import '../repository/news_repository.dart';

/// Fetches the full, unpaginated category list for the News chip row.
///
/// A [FutureProvider], not a `StateNotifier` — this list is read-only and
/// has no pagination/partial-state of its own (see
/// `NEWS_API_APP_DEVELOPER_GUIDE.md` §3.2). Can resolve to an empty list if
/// no Admin has created any categories yet — the chip row must hide itself
/// gracefully in that case, not treat it as an error.
final newsCategoriesProvider = FutureProvider<List<NewsCategory>>((ref) async {
  final token = ref.watch(authProvider).token;
  if (token == null) return const [];
  return ref.watch(newsRepositoryProvider).fetchCategories(token: token);
});
