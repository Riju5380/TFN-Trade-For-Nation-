/// Riverpod providers for the Courses feature.
///
/// Exposes the full catalog, the Explore/Purchased split (REQUIREMENTS.md
/// §6), and the actions that mutate course state during Phase 1.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../mock_data/courses.dart';
import '../models/course_model.dart';

/// Holds the full course catalog and Phase 1 demo actions on it.
///
/// Real purchase (Razorpay/Stripe), module-completion tracking, and
/// certificate approval are all backend-driven in later phases (Phase 3) —
/// this notifier stands in for that so the UI can be built and reviewed now.
class CoursesNotifier extends StateNotifier<List<Course>> {
  /// Seeds the catalog with mock courses.
  CoursesNotifier() : super(List.of(mockCourses));

  /// Seeds the catalog with a specific [courses] list.
  ///
  /// Exists for tests that need a smaller, deterministic catalog (e.g. to
  /// avoid rendering every mock course's network thumbnail) without
  /// duplicating [CoursesNotifier]'s mutation logic.
  CoursesNotifier.seeded(super.courses);

  /// Marks a course as purchased.
  ///
  /// Phase 1: skips the real payment gateway entirely. Once purchased, the
  /// course is filtered out of [exploreCoursesProvider] and into
  /// [purchasedCoursesProvider] per REQUIREMENTS.md §6.
  void purchaseCourse(String courseId) {
    state = [
      for (final course in state)
        if (course.id == courseId)
          course.copyWith(isPurchased: true)
        else
          course,
    ];
  }

  /// Toggles one module's completion state within a course.
  void toggleModuleCompletion(String courseId, String moduleId) {
    state = [
      for (final course in state)
        if (course.id == courseId)
          course.copyWith(
            modules: [
              for (final module in course.modules)
                if (module.id == moduleId)
                  module.copyWith(completed: !module.completed)
                else
                  module,
            ],
          )
        else
          course,
    ];
  }

  /// Toggles whether a course's certificate has been admin-approved.
  ///
  /// Phase 1 placeholder only: real approval happens in the (out-of-scope)
  /// Admin CRM panel — see ADMIN_CRM_NOTES.md. This exists purely so the
  /// pending-vs-approved certificate UI can both be demoed here.
  void toggleCertificateApproval(String courseId) {
    state = [
      for (final course in state)
        if (course.id == courseId)
          course.copyWith(certificateApproved: !course.certificateApproved)
        else
          course,
    ];
  }
}

/// Provider exposing the full course catalog and its mutation actions.
final coursesProvider =
    StateNotifierProvider<CoursesNotifier, List<Course>>((ref) {
  return CoursesNotifier();
});

/// Courses available to purchase — excludes anything already purchased.
final exploreCoursesProvider = Provider<List<Course>>((ref) {
  return ref
      .watch(coursesProvider)
      .where((course) => !course.isPurchased)
      .toList();
});

/// Courses the user has already purchased.
final purchasedCoursesProvider = Provider<List<Course>>((ref) {
  return ref
      .watch(coursesProvider)
      .where((course) => course.isPurchased)
      .toList();
});
