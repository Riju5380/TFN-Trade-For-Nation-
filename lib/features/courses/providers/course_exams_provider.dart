/// Riverpod provider for a course's exam list.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/course_model.dart';
import '../repository/course_repository.dart';

/// `GET /courses/{id}/exams` (§5.16) — a course has at most one exam going
/// forward (§9.2). Only ever called from a screen state where
/// [Course.hasAccess] is already true, so a 403 here should be effectively
/// unreachable in normal use.
final courseExamsProvider =
    FutureProvider.family<List<CourseExam>, int>((ref, courseId) async {
  final token = ref.watch(authProvider).token;
  if (token == null) return const [];
  return ref.watch(courseRepositoryProvider).fetchExams(courseId, token: token);
});
