/// Riverpod provider for a single course's detail screen.
///
/// Owns the fetch/refresh of one course (§5.14) plus the actions that
/// mutate it in place: rating (§5.15), module completion (§5.20), gaining
/// access — free self-enroll (§5.21) or a real Razorpay purchase
/// (§5.22–5.23) — and tracking (client-side only) which content items
/// have actually been consumed, gating each module's completion.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/payments/razorpay_checkout_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/course_model.dart';
import '../repository/course_repository.dart';
import 'courses_provider.dart';

/// One course detail screen's current state.
class CourseDetailState {
  /// The fetched course, or `null` before the first successful load.
  final Course? course;

  /// True while the initial load or a refresh is in flight.
  final bool isLoading;

  /// The most recent load failure's message, or `null`.
  final String? loadError;

  /// True while a rating submission is in flight.
  final bool isRating;

  /// The most recent rating failure's message, or `null`.
  final String? ratingError;

  /// Ids of modules currently being marked complete — lets the UI disable
  /// just that module's checkbox instead of the whole screen.
  final Set<int> completingModuleIds;

  /// The most recent module-completion failure's message, or `null`.
  final String? moduleError;

  /// Ids of [ModuleContent] items the user has fully consumed this session
  /// — a video played to the end, a PDF scrolled to its last page, or a
  /// Notes item opened. Purely a client-side, in-memory signal (the
  /// backend has no concept of this) used to gate each module's "mark
  /// complete" checkbox/button — see [CourseModule.allContentConsumed].
  final Set<int> consumedContentIds;

  /// True while a free enroll or a Razorpay purchase/verify is in flight.
  final bool isPurchasing;

  /// The most recent enroll/purchase failure's message, or `null` — never
  /// set for a plain user-cancelled checkout (see [CourseDetailNotifier.purchase]).
  final String? purchaseError;

  /// Constructs a [CourseDetailState].
  const CourseDetailState({
    this.course,
    this.isLoading = false,
    this.loadError,
    this.isRating = false,
    this.ratingError,
    this.completingModuleIds = const {},
    this.moduleError,
    this.consumedContentIds = const {},
    this.isPurchasing = false,
    this.purchaseError,
  });

  /// Copies this state, replacing only the fields passed in. Pass the
  /// matching `clearX` flag `true` to explicitly reset an error field to
  /// `null` (a plain `null` argument otherwise means "keep the current
  /// value", per the usual `copyWith` convention).
  CourseDetailState copyWith({
    Course? course,
    bool? isLoading,
    String? loadError,
    bool clearLoadError = false,
    bool? isRating,
    String? ratingError,
    bool clearRatingError = false,
    Set<int>? completingModuleIds,
    String? moduleError,
    bool clearModuleError = false,
    Set<int>? consumedContentIds,
    bool? isPurchasing,
    String? purchaseError,
    bool clearPurchaseError = false,
  }) {
    return CourseDetailState(
      course: course ?? this.course,
      isLoading: isLoading ?? this.isLoading,
      loadError: clearLoadError ? null : (loadError ?? this.loadError),
      isRating: isRating ?? this.isRating,
      ratingError: clearRatingError ? null : (ratingError ?? this.ratingError),
      completingModuleIds: completingModuleIds ?? this.completingModuleIds,
      moduleError: clearModuleError ? null : (moduleError ?? this.moduleError),
      consumedContentIds: consumedContentIds ?? this.consumedContentIds,
      isPurchasing: isPurchasing ?? this.isPurchasing,
      purchaseError:
          clearPurchaseError ? null : (purchaseError ?? this.purchaseError),
    );
  }
}

/// [StateNotifier] managing one course's [CourseDetailState], keyed by
/// course id via [courseDetailProvider]'s `.family`.
class CourseDetailNotifier extends StateNotifier<CourseDetailState> {
  final CourseRepository _repository;
  final Ref _ref;
  final int courseId;

  /// Constructs a [CourseDetailNotifier] and immediately fetches the course.
  CourseDetailNotifier(this._repository, this._ref, this.courseId)
      : super(const CourseDetailState()) {
    fetch();
  }

  /// Fetches (or re-fetches) this course's detail (§5.14).
  Future<void> fetch() async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;

    state = state.copyWith(isLoading: true, clearLoadError: true);
    try {
      final course =
          await _repository.fetchCourseDetail(courseId, token: token);
      state = state.copyWith(course: course, isLoading: false);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      state = state.copyWith(isLoading: false, loadError: e.message);
    } catch (_) {
      // A malformed field on this course (production has shown at least
      // one real course with fields the API doc calls "always present"
      // actually null) must not leave [isLoading] stuck true forever.
      state = state.copyWith(
        isLoading: false,
        loadError: 'Something went wrong loading this course.',
      );
    }
  }

  /// Re-fetches this course (pull-to-refresh).
  Future<void> refresh() => fetch();

  /// Background refresh used by auto-refresh: no spinner, no error banner,
  /// and the old course stays on screen if the request fails.
  ///
  /// Skipped while the user is mid-action (rating, buying, ticking a class,
  /// or a normal load), so a refresh can never overwrite what they're doing.
  Future<void> refreshSilently() async {
    final token = _ref.read(authProvider).token;
    if (token == null || state.course == null) return;
    if (state.isLoading ||
        state.isRating ||
        state.isPurchasing ||
        state.completingModuleIds.isNotEmpty) {
      return;
    }
    try {
      final course =
          await _repository.fetchCourseDetail(courseId, token: token);
      if (!mounted) return;
      // Re-check: the user may have started an action while we waited.
      if (state.isRating ||
          state.isPurchasing ||
          state.completingModuleIds.isNotEmpty) {
        return;
      }
      state = state.copyWith(course: course);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
      }
    } catch (_) {
      // Ignored: keep showing the last good data.
    }
  }

  /// Submits (or replaces) the user's [stars] rating for this course
  /// (§5.15). A 403 ("no access") or 422 (bad value) both surface via
  /// [CourseDetailState.ratingError] — a real user should rarely see either
  /// since the star-picker is only shown once [Course.hasAccess] is true.
  Future<void> rate(int stars) async {
    final token = _ref.read(authProvider).token;
    final course = state.course;
    if (token == null || course == null) return;

    state = state.copyWith(isRating: true, clearRatingError: true);
    try {
      final result =
          await _repository.rateCourse(courseId, stars, token: token);
      state = state.copyWith(
        isRating: false,
        course: course.copyWith(
          averageRating: result.averageRating,
          ratingCount: result.ratingCount,
        ),
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      final message = e.firstErrorFor('rating') ?? e.message;
      state = state.copyWith(isRating: false, ratingError: message);
    }
  }

  /// Marks [moduleId] complete (§5.20) and patches the course's progress,
  /// completion, and that module's own [CourseModule.isCompleted] straight
  /// from the response — no extra `GET /courses/{id}` round trip needed.
  Future<void> completeModule(int moduleId) async {
    final token = _ref.read(authProvider).token;
    final course = state.course;
    if (token == null || course == null) return;

    state = state.copyWith(
      completingModuleIds: {...state.completingModuleIds, moduleId},
      clearModuleError: true,
    );
    try {
      final result =
          await _repository.completeModule(courseId, moduleId, token: token);
      final updatedModules = [
        for (final module in course.modules)
          if (module.id == moduleId)
            module.copyWith(isCompleted: true)
          else
            module,
      ];
      state = state.copyWith(
        course: course.copyWith(
          courseProgressPercent: result.courseProgressPercent,
          courseCompleted: result.courseCompleted,
          modules: updatedModules,
        ),
        completingModuleIds: {...state.completingModuleIds}..remove(moduleId),
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      state = state.copyWith(
        completingModuleIds: {...state.completingModuleIds}..remove(moduleId),
        moduleError: e.message,
      );
    }
  }

  /// Records that [contentId] has been fully consumed — a video played to
  /// the end, a PDF scrolled to its last page, or a Notes item opened.
  /// Purely client-side/in-memory (no backend call): this only gates the
  /// "mark complete" checkbox/button via [CourseModule.allContentConsumed],
  /// it does not itself mark anything complete. A no-op (skips the state
  /// update) if [contentId] is already recorded, so repeated calls — e.g.
  /// a video re-reaching its end after the user seeks back and forward —
  /// don't trigger pointless rebuilds.
  void markContentConsumed(int contentId) {
    if (state.consumedContentIds.contains(contentId)) return;
    state = state.copyWith(
      consumedContentIds: {...state.consumedContentIds, contentId},
    );
  }

  /// Self-enrolls into this course via `POST /courses/{id}/enroll` (§5.21)
  /// — only valid when [Course.isFree] is `true`. No payment involved.
  ///
  /// Also patches [coursesFeedProvider]'s already-fetched list so the
  /// Explore/Purchased split moves this course over immediately — without
  /// this, the course list would keep showing stale `hasAccess: false`
  /// until its next full re-fetch.
  Future<void> enroll() async {
    final token = _ref.read(authProvider).token;
    if (token == null || state.course == null) return;

    state = state.copyWith(isPurchasing: true, clearPurchaseError: true);
    try {
      final updated = await _repository.enrollFree(courseId, token: token);
      state = state.copyWith(course: updated, isPurchasing: false);
      _ref.read(coursesFeedProvider.notifier).patchCourseAccess(courseId, true);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      state = state.copyWith(isPurchasing: false, purchaseError: e.message);
    }
  }

  /// Buys this course for real money — creates a Razorpay order
  /// (`POST /courses/{id}/purchase`, §5.22), opens Checkout, then verifies
  /// the completed payment (`POST /course-purchases/{id}/verify`, §5.23).
  ///
  /// A user backing out of Checkout is treated as a quiet no-op, not an
  /// error — [CourseDetailState.purchaseError] stays `null` so the UI
  /// doesn't scare the user for just closing the payment sheet.
  Future<void> purchase() async {
    final token = _ref.read(authProvider).token;
    final course = state.course;
    if (token == null || course == null) return;

    state = state.copyWith(isPurchasing: true, clearPurchaseError: true);
    try {
      final order = await _repository.purchaseCourse(courseId, token: token);
      if (order.orderId == null || order.purchaseId == null) {
        // Already has access (e.g. an admin granted it) — nothing to check
        // out, just pick up the real state.
        await refresh();
        state = state.copyWith(isPurchasing: false);
        _ref
            .read(coursesFeedProvider.notifier)
            .patchCourseAccess(courseId, true);
        return;
      }

      final checkoutResult =
          await _ref.read(razorpayCheckoutServiceProvider).checkout(
                keyId: order.key!,
                orderId: order.orderId!,
                // The backend returns rupees; Checkout expects paise.
                amountInPaise: (order.amount ?? 0) * 100,
                currency: order.currency ?? 'INR',
                name: course.title,
              );

      if (checkoutResult.cancelled) {
        state = state.copyWith(isPurchasing: false);
        return;
      }
      if (!checkoutResult.success) {
        state = state.copyWith(
          isPurchasing: false,
          purchaseError: checkoutResult.errorMessage ?? 'Payment failed.',
        );
        return;
      }

      final updated = await _repository.verifyPurchase(
        order.purchaseId!,
        razorpayOrderId: checkoutResult.orderId!,
        razorpayPaymentId: checkoutResult.paymentId!,
        razorpaySignature: checkoutResult.signature!,
        token: token,
      );
      state = state.copyWith(course: updated, isPurchasing: false);
      _ref.read(coursesFeedProvider.notifier).patchCourseAccess(courseId, true);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      state = state.copyWith(isPurchasing: false, purchaseError: e.message);
    }
  }
}

/// Provider exposing one course's [CourseDetailState] and
/// [CourseDetailNotifier], keyed by course id.
final courseDetailProvider =
    StateNotifierProvider.family<CourseDetailNotifier, CourseDetailState, int>(
        (ref, courseId) {
  return CourseDetailNotifier(
      ref.watch(courseRepositoryProvider), ref, courseId);
});
