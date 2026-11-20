/// Repository layer for the Courses feature.
///
/// Per ARCHITECTURE.md, the `repository/` layer is the only place that talks
/// to the backend/API — screens and providers go through [CourseRepository]
/// and never call [ApiClient] directly. This makes it easy to swap in a fake
/// implementation for widget tests without touching the real network.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/course_model.dart';

/// Everything the Courses screens need from the backend.
///
/// One method per endpoint documented in `FLUTTER_APP_API_GUIDE.md`
/// §5.12–5.23. Every method requires a Bearer [token] — Courses has no
/// public/anonymous access.
abstract class CourseRepository {
  /// `GET /courses` (§5.12) — published courses only, optionally filtered
  /// by [categoryId] and/or a title search [q].
  Future<CoursePage> fetchCourses({
    int? categoryId,
    String? q,
    int page = 1,
    required String token,
  });

  /// `GET /course-categories` (§5.13) — the full, unpaginated category list.
  Future<List<CourseCategory>> fetchCategories({required String token});

  /// `GET /courses/{id}` (§5.14) — course detail with modules/content,
  /// locked or unlocked depending on the current user's access.
  Future<Course> fetchCourseDetail(int courseId, {required String token});

  /// `POST /courses/{id}/rating` (§5.15) — submits (or replaces) the
  /// current user's [rating] (1–5) for this course.
  Future<RatingResult> rateCourse(
    int courseId,
    int rating, {
    required String token,
  });

  /// `GET /courses/{id}/exams` (§5.16) — this course's exams (at most one,
  /// per §9.2), shown even while locked.
  Future<List<CourseExam>> fetchExams(int courseId, {required String token});

  /// `GET /exams/{id}` (§5.17) — exam detail including its questions.
  Future<CourseExam> fetchExamDetail(int examId, {required String token});

  /// `POST /exams/{id}/attempts` (§5.18) — submits [answers] and returns the
  /// synchronously-scored result.
  Future<ExamAttempt> submitExamAttempt(
    int examId,
    List<ExamAnswer> answers, {
    required String token,
  });

  /// `GET /exams/{id}/attempts` (§5.19) — the current user's own attempt
  /// history for this exam, newest first.
  Future<List<ExamAttempt>> fetchExamAttempts(
    int examId, {
    required String token,
  });

  /// `POST /courses/{id}/modules/{moduleId}/complete` (§5.20) — marks one
  /// module complete and returns the course's whole updated progress.
  Future<ModuleProgressResult> completeModule(
    int courseId,
    int moduleId, {
    required String token,
  });

  /// `GET /certificates` (§5.11) — the current user's own approved and
  /// rejected certificates (never a still-pending one).
  Future<List<Certificate>> fetchCertificates({required String token});

  /// `POST /courses/{id}/enroll` (§5.21) — self-enrolls into a **free**
  /// course (`Course.isFree`), no payment involved. Returns the updated
  /// course (now `hasAccess: true`).
  Future<Course> enrollFree(int courseId, {required String token});

  /// `POST /courses/{id}/purchase` (§5.22) — creates a Razorpay order for a
  /// **priced** course. If the user already has access, the backend
  /// returns a plain success message with no order fields — see
  /// [CoursePurchaseOrder]'s class doc.
  Future<CoursePurchaseOrder> purchaseCourse(
    int courseId, {
    required String token,
  });

  /// `POST /course-purchases/{purchaseId}/verify` (§5.23) — verifies a
  /// completed Razorpay checkout using the three fields its success
  /// callback returns. Returns the updated course (now `hasAccess: true`).
  Future<Course> verifyPurchase(
    int purchaseId, {
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String token,
  });
}

/// Real [CourseRepository] implementation, calling the backend via
/// [ApiClient].
class ApiCourseRepository implements CourseRepository {
  final ApiClient _client;

  /// Constructs an [ApiCourseRepository] using [client] to make requests.
  ApiCourseRepository(this._client);

  @override
  Future<CoursePage> fetchCourses({
    int? categoryId,
    String? q,
    int page = 1,
    required String token,
  }) async {
    final json = await _client.get(
      '/courses',
      query: {
        if (categoryId != null) 'category_id': '$categoryId',
        if (q != null && q.isNotEmpty) 'q': q,
        'page': '$page',
      },
      token: token,
    );
    return CoursePage.fromJson(json);
  }

  @override
  Future<List<CourseCategory>> fetchCategories({required String token}) async {
    final json = await _client.get('/course-categories', token: token);
    final data = json['data'] as List<dynamic>;
    return data
        .map((item) => CourseCategory.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Course> fetchCourseDetail(int courseId,
      {required String token}) async {
    final json = await _client.get('/courses/$courseId', token: token);
    return Course.fromJson(json['data'] as Map<String, dynamic>);
  }

  @override
  Future<RatingResult> rateCourse(
    int courseId,
    int rating, {
    required String token,
  }) async {
    final json = await _client.post(
      '/courses/$courseId/rating',
      body: {'rating': rating},
      token: token,
    );
    return RatingResult.fromJson(json);
  }

  @override
  Future<List<CourseExam>> fetchExams(
    int courseId, {
    required String token,
  }) async {
    final json = await _client.get('/courses/$courseId/exams', token: token);
    final data = json['data'] as List<dynamic>;
    return data
        .map((item) => CourseExam.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<CourseExam> fetchExamDetail(int examId,
      {required String token}) async {
    final json = await _client.get('/exams/$examId', token: token);
    return CourseExam.fromJson(json['data'] as Map<String, dynamic>);
  }

  @override
  Future<ExamAttempt> submitExamAttempt(
    int examId,
    List<ExamAnswer> answers, {
    required String token,
  }) async {
    final json = await _client.post(
      '/exams/$examId/attempts',
      body: {'answers': answers.map((answer) => answer.toJson()).toList()},
      token: token,
    );
    return ExamAttempt.fromJson(json['data'] as Map<String, dynamic>);
  }

  @override
  Future<List<ExamAttempt>> fetchExamAttempts(
    int examId, {
    required String token,
  }) async {
    final json = await _client.get('/exams/$examId/attempts', token: token);
    final data = json['data'] as List<dynamic>;
    return data
        .map((item) => ExamAttempt.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<ModuleProgressResult> completeModule(
    int courseId,
    int moduleId, {
    required String token,
  }) async {
    final json = await _client.post(
      '/courses/$courseId/modules/$moduleId/complete',
      token: token,
    );
    return ModuleProgressResult.fromJson(json);
  }

  @override
  Future<List<Certificate>> fetchCertificates({required String token}) async {
    final json = await _client.get('/certificates', token: token);
    final data = json['data'] as List<dynamic>;
    return data
        .map((item) => Certificate.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Course> enrollFree(int courseId, {required String token}) async {
    final json =
        await _client.post('/courses/$courseId/enroll', token: token);
    return Course.fromJson(json['data'] as Map<String, dynamic>);
  }

  @override
  Future<CoursePurchaseOrder> purchaseCourse(
    int courseId, {
    required String token,
  }) async {
    final json =
        await _client.post('/courses/$courseId/purchase', token: token);
    return CoursePurchaseOrder.fromJson(json);
  }

  @override
  Future<Course> verifyPurchase(
    int purchaseId, {
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String token,
  }) async {
    final json = await _client.post(
      '/course-purchases/$purchaseId/verify',
      body: {
        'razorpay_order_id': razorpayOrderId,
        'razorpay_payment_id': razorpayPaymentId,
        'razorpay_signature': razorpaySignature,
      },
      token: token,
    );
    return Course.fromJson(json['data'] as Map<String, dynamic>);
  }
}

/// Provider exposing the [CourseRepository] the app should use.
///
/// Overridden with a fake in widget tests so they don't hit the real network.
final courseRepositoryProvider = Provider<CourseRepository>((ref) {
  return ApiCourseRepository(ref.watch(apiClientProvider));
});
