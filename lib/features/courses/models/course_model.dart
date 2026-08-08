/// Data models for the Courses feature in TFN (Trade For Nation).
///
/// Defines [Course], [CourseModule], [CourseExam], and [CourseReview] per
/// REQUIREMENTS.md §6 and ARCHITECTURE.md's `courses/models/` plan.
library;

/// The content type of one course module.
enum ModuleType {
  /// Video lecture module.
  video,

  /// Plain text/article module.
  text,

  /// Downloadable document module (e.g. PDF).
  document,
}

/// One module within a course's curriculum.
class CourseModule {
  /// Unique identifier for the module.
  final String id;

  /// Display title of the module.
  final String title;

  /// Content type ([ModuleType.video], [ModuleType.text], or [ModuleType.document]).
  final ModuleType type;

  /// Whether the user has marked this module complete.
  ///
  /// Phase 1: toggled locally by the user for demo purposes — real progress
  /// tracking will be driven by actual video/document completion in Phase 3.
  final bool completed;

  /// Constructs a [CourseModule].
  const CourseModule({
    required this.id,
    required this.title,
    required this.type,
    this.completed = false,
  });

  /// Returns a copy of this module with the given fields replaced.
  CourseModule copyWith({bool? completed}) {
    return CourseModule(
      id: id,
      title: title,
      type: type,
      completed: completed ?? this.completed,
    );
  }
}

/// One exam within a course. REQUIREMENTS.md §6 allows multiple exams per course.
class CourseExam {
  /// Unique identifier for the exam.
  final String id;

  /// Display title of the exam.
  final String title;

  /// Number of questions in the exam.
  final int questionCount;

  /// Whether the user has passed this exam.
  final bool passed;

  /// Constructs a [CourseExam].
  const CourseExam({
    required this.id,
    required this.title,
    required this.questionCount,
    this.passed = false,
  });
}

/// A single rating & review left on a course.
class CourseReview {
  /// Display name of the reviewer.
  final String reviewerName;

  /// Star rating out of 5.
  final double rating;

  /// Review comment text.
  final String comment;

  /// Constructs a [CourseReview].
  const CourseReview({
    required this.reviewerName,
    required this.rating,
    required this.comment,
  });
}

/// Represents one purchasable course.
class Course {
  /// Unique identifier for the course.
  final String id;

  /// Course title.
  final String title;

  /// Name of the instructor/author.
  final String instructor;

  /// Topic category (e.g. "Equity Basics", "Technical Analysis").
  final String category;

  /// Thumbnail image URL shown on course cards.
  final String thumbnailUrl;

  /// Real-money price in INR — paid via Razorpay/Stripe (Phase 3 logic).
  final double price;

  /// Aggregate star rating out of 5.
  final double rating;

  /// Number of ratings/reviews this course has received.
  final int reviewCount;

  /// Full course description shown on the detail screen.
  final String description;

  /// Curriculum modules (video/text/document), in order.
  final List<CourseModule> modules;

  /// Exams belonging to this course.
  final List<CourseExam> exams;

  /// Sample ratings & reviews for the detail screen.
  final List<CourseReview> reviews;

  /// Whether the current user has purchased this course.
  ///
  /// Per REQUIREMENTS.md §6, a purchased course is removed from "Explore"
  /// entirely and only appears under "Purchased Courses".
  final bool isPurchased;

  /// Whether the admin has approved this course's certificate for download.
  ///
  /// Per REQUIREMENTS.md §6, completing all modules does NOT immediately
  /// unlock the certificate — it stays pending until an admin approves it.
  final bool certificateApproved;

  /// Constructs a [Course].
  const Course({
    required this.id,
    required this.title,
    required this.instructor,
    required this.category,
    required this.thumbnailUrl,
    required this.price,
    required this.rating,
    required this.reviewCount,
    required this.description,
    required this.modules,
    required this.exams,
    this.reviews = const [],
    this.isPurchased = false,
    this.certificateApproved = false,
  });

  /// Percentage of [modules] marked complete, from 0 to 100.
  double get progressPercent {
    if (modules.isEmpty) return 0;
    final completedCount = modules.where((m) => m.completed).length;
    return completedCount / modules.length * 100;
  }

  /// Whether every module in the course has been completed.
  bool get isCompleted =>
      modules.isNotEmpty && modules.every((m) => m.completed);

  /// Returns a copy of this course with the given fields replaced.
  Course copyWith({
    List<CourseModule>? modules,
    bool? isPurchased,
    bool? certificateApproved,
  }) {
    return Course(
      id: id,
      title: title,
      instructor: instructor,
      category: category,
      thumbnailUrl: thumbnailUrl,
      price: price,
      rating: rating,
      reviewCount: reviewCount,
      description: description,
      modules: modules ?? this.modules,
      exams: exams,
      reviews: reviews,
      isPurchased: isPurchased ?? this.isPurchased,
      certificateApproved: certificateApproved ?? this.certificateApproved,
    );
  }
}
