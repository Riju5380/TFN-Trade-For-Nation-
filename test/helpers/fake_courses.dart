/// Test doubles for the Courses feature — no real network touched by any
/// widget test that uses these.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/courses/models/course_model.dart';
import 'package:tfn/features/courses/repository/course_repository.dart';

/// The canned category list returned by [FakeCourseRepository.fetchCategories].
final testCourseCategories = [
  const CourseCategory(id: 1, name: 'Equity'),
  const CourseCategory(id: 2, name: 'Options'),
];

/// List-item shape (no `modules`) for a course the user already has access
/// to, fully completed.
final testPurchasedCourse = Course(
  id: 101,
  title: 'Equity Trading Fundamentals',
  slug: 'equity-trading-fundamentals',
  description: 'Learn the fundamentals of equity markets.',
  price: 999,
  isFree: false,
  category: testCourseCategories[0],
  instructorName: 'Ananya Rao',
  duration: '2 weeks',
  averageRating: 4.6,
  ratingCount: 128,
  studentCount: 50,
  hasAccess: true,
  createdAt: DateTime(2026, 1, 1),
);

/// List-item shape for a course the user hasn't purchased yet.
final testExploreCourse = Course(
  id: 102,
  title: 'Options Trading Masterclass',
  slug: 'options-trading-masterclass',
  description: 'A deep dive into option chains and strategies.',
  price: 1999,
  isFree: false,
  category: testCourseCategories[1],
  instructorName: 'Karthik Iyer',
  duration: '3 weeks',
  averageRating: 4.4,
  ratingCount: 76,
  studentCount: 30,
  hasAccess: false,
  createdAt: DateTime(2026, 1, 2),
);

/// List-item shape for a free course the user hasn't enrolled in yet.
final testFreeCourse = Course(
  id: 103,
  title: 'Investing Basics',
  slug: 'investing-basics',
  description: 'A free introduction to investing.',
  price: 0,
  isFree: true,
  category: testCourseCategories[0],
  instructorName: 'Ananya Rao',
  duration: '1 week',
  averageRating: 4.8,
  ratingCount: 40,
  studentCount: 500,
  hasAccess: false,
  createdAt: DateTime(2026, 1, 3),
);

/// Detail shape (with `modules`) for [testPurchasedCourse] — every module
/// already completed, so its exam is unlocked.
final testPurchasedCourseDetail = Course(
  id: testPurchasedCourse.id,
  title: testPurchasedCourse.title,
  slug: testPurchasedCourse.slug,
  description: testPurchasedCourse.description,
  price: testPurchasedCourse.price,
  isFree: testPurchasedCourse.isFree,
  category: testPurchasedCourse.category,
  instructorName: testPurchasedCourse.instructorName,
  duration: testPurchasedCourse.duration,
  averageRating: testPurchasedCourse.averageRating,
  ratingCount: testPurchasedCourse.ratingCount,
  studentCount: testPurchasedCourse.studentCount,
  hasAccess: true,
  createdAt: testPurchasedCourse.createdAt,
  courseProgressPercent: 100,
  courseCompleted: true,
  modules: [
    const CourseModule(
      id: 1,
      title: 'Module 1: Introduction',
      order: 1,
      isCompleted: true,
      contents: [
        ModuleContent(
          id: 1,
          title: 'Welcome video',
          contentType: 'Video',
          order: 1,
          locked: false,
          externalUrl: 'https://cdn.example.com/welcome/master.m3u8',
        ),
      ],
    ),
  ],
);

/// Detail shape for [testExploreCourse] — no access yet, one locked module.
final testExploreCourseDetail = Course(
  id: testExploreCourse.id,
  title: testExploreCourse.title,
  slug: testExploreCourse.slug,
  description: testExploreCourse.description,
  price: testExploreCourse.price,
  isFree: testExploreCourse.isFree,
  category: testExploreCourse.category,
  instructorName: testExploreCourse.instructorName,
  duration: testExploreCourse.duration,
  averageRating: testExploreCourse.averageRating,
  ratingCount: testExploreCourse.ratingCount,
  studentCount: testExploreCourse.studentCount,
  hasAccess: false,
  createdAt: testExploreCourse.createdAt,
  modules: [
    const CourseModule(
      id: 2,
      title: 'Module 1: Option Chain Basics',
      order: 1,
      isCompleted: false,
      contents: [
        ModuleContent(
          id: 2,
          title: 'Option chain walkthrough',
          contentType: 'Video',
          order: 1,
          locked: true,
        ),
      ],
    ),
  ],
);

/// Detail shape for [testFreeCourse] — no access yet, one locked module.
final testFreeCourseDetail = Course(
  id: testFreeCourse.id,
  title: testFreeCourse.title,
  slug: testFreeCourse.slug,
  description: testFreeCourse.description,
  price: testFreeCourse.price,
  isFree: testFreeCourse.isFree,
  category: testFreeCourse.category,
  instructorName: testFreeCourse.instructorName,
  duration: testFreeCourse.duration,
  averageRating: testFreeCourse.averageRating,
  ratingCount: testFreeCourse.ratingCount,
  studentCount: testFreeCourse.studentCount,
  hasAccess: false,
  createdAt: testFreeCourse.createdAt,
  modules: [
    const CourseModule(
      id: 3,
      title: 'Module 1: Why Invest',
      order: 1,
      isCompleted: false,
      contents: [
        ModuleContent(
          id: 3,
          title: 'Why invest',
          contentType: 'Video',
          order: 1,
          locked: true,
        ),
      ],
    ),
  ],
);

/// The exam belonging to [testPurchasedCourseDetail] — unlocked since that
/// course is already fully completed.
const testUnlockedExam = CourseExam(
  id: 501,
  title: 'Equity Basics Final Exam',
  durationMinutes: 30,
  passingPercentage: 60,
  totalMarks: 2,
  passMarks: 2,
  totalQuestions: 1,
  attemptsUsed: 0,
  attemptsRemaining: 3,
  maxAttempts: 3,
  unlocked: true,
  questions: [
    ExamQuestion(
      id: 10,
      questionText: 'A market order guarantees execution price.',
      questionType: 'true_false',
      marks: 2,
      order: 1,
      options: [
        ExamOption(id: 43, optionText: 'True'),
        ExamOption(id: 44, optionText: 'False'),
      ],
    ),
  ],
);

/// The canned approved certificate returned once
/// [FakeCourseRepository.certificates] is populated.
final testCertificate = Certificate(
  id: 32,
  status: 'approved',
  courseTitle: 'Equity Trading Fundamentals',
  certificateNumber: 'TFN-2026-000042',
  issuedAt: DateTime(2026, 8, 12),
  approvedAt: DateTime(2026, 8, 12),
  fileUrl:
      'https://tradefornation.tech/storage/certificates/TFN-2026-000042.pdf',
);

/// A canned rejected certificate — no [Certificate.fileUrl]/[Certificate.issuedAt],
/// a real [Certificate.rejectionReason] instead.
const testRejectedCertificate = Certificate(
  id: 33,
  status: 'rejected',
  courseTitle: 'Options Trading 101',
  certificateNumber: 'TFN-2026-000043',
  rejectionReason: 'Score does not match your submitted exam attempt.',
);

/// In-memory [CourseRepository] fake. Defaults to a happy path returning
/// [testExploreCourse]/[testPurchasedCourse] — set a `*Error` field to make
/// that call throw instead, or replace the other fields to control exactly
/// what's returned.
class FakeCourseRepository implements CourseRepository {
  /// Set to make [fetchCourses] throw instead of succeeding.
  ApiException? fetchCoursesError;

  /// Pages returned by [fetchCourses], keyed by page number.
  Map<int, CoursePage> pages = {
    1: CoursePage(
      courses: [testPurchasedCourse, testExploreCourse],
      currentPage: 1,
      lastPage: 1,
      hasNextPage: false,
    ),
  };

  /// The category list [fetchCategories] returns.
  List<CourseCategory> categories = testCourseCategories;

  /// Course detail responses, keyed by course id.
  Map<int, Course> details = {
    testPurchasedCourse.id: testPurchasedCourseDetail,
    testExploreCourse.id: testExploreCourseDetail,
    testFreeCourse.id: testFreeCourseDetail,
  };

  /// Exam lists, keyed by course id.
  Map<int, List<CourseExam>> examsByCourseId = {
    testPurchasedCourse.id: [testUnlockedExam],
    testExploreCourse.id: [],
  };

  /// Exam detail responses, keyed by exam id.
  Map<int, CourseExam> examDetails = {testUnlockedExam.id: testUnlockedExam};

  /// Attempt history, keyed by exam id.
  Map<int, List<ExamAttempt>> attemptsByExamId = {testUnlockedExam.id: []};

  /// The certificates [fetchCertificates] returns.
  List<Certificate> certificates = [];

  /// Set to make [submitExamAttempt] return a specific result rather than a
  /// score computed from [correctOptionIdsByQuestionId].
  ExamAttempt? nextAttemptResult;

  /// Correct option id per question id, used to auto-score
  /// [submitExamAttempt] when [nextAttemptResult] isn't set.
  final Map<int, int> correctOptionIdsByQuestionId = {10: 44};

  /// The most recent `category_id` a screen requested (`null` for "All").
  int? lastRequestedCategoryId;

  /// The most recent `q` a screen requested.
  String? lastRequestedQuery;

  /// The most recent page number a screen requested.
  int? lastRequestedPage;

  /// The most recent `(courseId, rating)` submitted to [rateCourse].
  (int, int)? lastRating;

  /// The most recent `(courseId, moduleId)` submitted to [completeModule].
  (int, int)? lastCompletedModule;

  /// Set to make [enrollFree] throw instead of succeeding.
  ApiException? enrollFreeError;

  /// The most recent course id passed to [enrollFree].
  int? lastEnrolledCourseId;

  /// Set to make [purchaseCourse] throw instead of succeeding.
  ApiException? purchaseCourseError;

  /// The most recent course id passed to [purchaseCourse].
  int? lastPurchasedCourseId;

  /// What [purchaseCourse] returns — defaults to a real order for whichever
  /// course was requested.
  CoursePurchaseOrder Function(int courseId)? purchaseCourseResult;

  /// Set to make [verifyPurchase] throw instead of succeeding.
  ApiException? verifyPurchaseError;

  /// The most recent `(purchaseId, razorpayOrderId, razorpayPaymentId,
  /// razorpaySignature)` submitted to [verifyPurchase].
  (int, String, String, String)? lastVerifiedPurchase;

  @override
  Future<CoursePage> fetchCourses({
    int? categoryId,
    String? q,
    int page = 1,
    required String token,
  }) async {
    lastRequestedCategoryId = categoryId;
    lastRequestedQuery = q;
    lastRequestedPage = page;
    if (fetchCoursesError != null) throw fetchCoursesError!;
    return pages[page] ??
        const CoursePage(
            courses: [], currentPage: 1, lastPage: 1, hasNextPage: false);
  }

  @override
  Future<List<CourseCategory>> fetchCategories({required String token}) async {
    return categories;
  }

  @override
  Future<Course> fetchCourseDetail(int courseId,
      {required String token}) async {
    final course = details[courseId];
    if (course == null) {
      throw const ApiException(statusCode: 404, message: 'Not found.');
    }
    return course;
  }

  @override
  Future<RatingResult> rateCourse(
    int courseId,
    int rating, {
    required String token,
  }) async {
    lastRating = (courseId, rating);
    return RatingResult(averageRating: rating.toDouble(), ratingCount: 1);
  }

  @override
  Future<List<CourseExam>> fetchExams(
    int courseId, {
    required String token,
  }) async {
    return examsByCourseId[courseId] ?? [];
  }

  @override
  Future<CourseExam> fetchExamDetail(int examId,
      {required String token}) async {
    final exam = examDetails[examId];
    if (exam == null) {
      throw const ApiException(statusCode: 404, message: 'Not found.');
    }
    return exam;
  }

  @override
  Future<ExamAttempt> submitExamAttempt(
    int examId,
    List<ExamAnswer> answers, {
    required String token,
  }) async {
    if (nextAttemptResult != null) return nextAttemptResult!;
    final exam = examDetails[examId]!;
    var score = 0;
    for (final answer in answers) {
      if (correctOptionIdsByQuestionId[answer.questionId] ==
          answer.selectedOptionId) {
        final question =
            exam.questions.firstWhere((q) => q.id == answer.questionId);
        score += question.marks;
      }
    }
    return ExamAttempt(
      id: 1,
      score: score,
      totalMarks: exam.totalMarks,
      passMarks: exam.passMarks,
      isPassed: score >= exam.passMarks,
      attemptedAt: DateTime(2026, 8, 12),
    );
  }

  @override
  Future<List<ExamAttempt>> fetchExamAttempts(
    int examId, {
    required String token,
  }) async {
    return attemptsByExamId[examId] ?? [];
  }

  @override
  Future<ModuleProgressResult> completeModule(
    int courseId,
    int moduleId, {
    required String token,
  }) async {
    lastCompletedModule = (courseId, moduleId);
    return const ModuleProgressResult(
        courseProgressPercent: 100, courseCompleted: true);
  }

  @override
  Future<List<Certificate>> fetchCertificates({required String token}) async {
    return certificates;
  }

  @override
  Future<Course> enrollFree(int courseId, {required String token}) async {
    lastEnrolledCourseId = courseId;
    if (enrollFreeError != null) throw enrollFreeError!;
    final course = details[courseId]!;
    final updated = course.copyWith(hasAccess: true);
    details[courseId] = updated;
    return updated;
  }

  @override
  Future<CoursePurchaseOrder> purchaseCourse(
    int courseId, {
    required String token,
  }) async {
    lastPurchasedCourseId = courseId;
    if (purchaseCourseError != null) throw purchaseCourseError!;
    if (purchaseCourseResult != null) return purchaseCourseResult!(courseId);
    return CoursePurchaseOrder(
      purchaseId: courseId,
      orderId: 'order_test123',
      amount: details[courseId]?.price.toInt(),
      currency: 'INR',
      key: 'rzp_test_fake',
    );
  }

  @override
  Future<Course> verifyPurchase(
    int purchaseId, {
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String token,
  }) async {
    lastVerifiedPurchase =
        (purchaseId, razorpayOrderId, razorpayPaymentId, razorpaySignature);
    if (verifyPurchaseError != null) throw verifyPurchaseError!;
    // [purchaseCourse] returns `purchaseId: courseId` above, so this fake
    // can look the course straight up the same way the real backend would
    // resolve a purchase row back to its course.
    final course = details[purchaseId]!;
    final updated = course.copyWith(hasAccess: true);
    details[purchaseId] = updated;
    return updated;
  }
}

/// Provider overrides for a test that should see [repository]'s canned
/// Courses data — combine with `loggedInAuthOverrides()` from
/// `fake_auth.dart` so a session token exists (Courses repository calls
/// require one).
List<Override> coursesOverrides({FakeCourseRepository? repository}) {
  return [
    courseRepositoryProvider
        .overrideWithValue(repository ?? FakeCourseRepository()),
  ];
}
