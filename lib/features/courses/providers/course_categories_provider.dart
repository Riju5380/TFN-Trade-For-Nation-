/// Riverpod provider for the Course category list.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/course_model.dart';
import '../repository/course_repository.dart';

/// Fetches the full, unpaginated category list for the Courses chip row.
///
/// A [FutureProvider], not a `StateNotifier` — this list is read-only and
/// has no pagination/partial-state of its own (§5.13). Can resolve to an
/// empty list if no Admin has created any categories yet — the chip row
/// must hide itself gracefully in that case, not treat it as an error.
final courseCategoriesProvider =
    FutureProvider<List<CourseCategory>>((ref) async {
  final token = ref.watch(authProvider).token;
  if (token == null) return const [];
  return ref.watch(courseRepositoryProvider).fetchCategories(token: token);
});
