/// Data models for the Courses feature in TFN (Trade For Nation).
///
/// Mirrors the JSON shapes returned by the real backend — see
/// `docs/FLUTTER_APP_API_GUIDE.md` §5.12–5.20 and §9 for the exact fields and the
/// business rules behind them.
library;

/// A course category, as returned by `GET /course-categories` and nested
/// inside a [Course]'s `category` field.
class CourseCategory {
  /// The category's numeric id — pass this as `category_id` when calling
  /// `GET /courses`.
  final int id;

  /// The category's display name.
  final String name;

  /// Constructs a [CourseCategory].
  const CourseCategory({required this.id, required this.name});

  /// Parses a [CourseCategory] from the backend's JSON object shape.
  factory CourseCategory.fromJson(Map<String, dynamic> json) {
    return CourseCategory(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }
}

/// Which of a [ModuleContent]'s payload fields actually holds real content.
///
/// Deliberately derived from *which field is populated*, not from the raw
/// [ModuleContent.contentType] string — the API doc (§9.1) explicitly warns
/// `content_type` is an open, admin-managed list and must never be switched
/// over exhaustively. This enum is the real, stable dispatch key for
/// "what should tapping this row do".
enum ContentPayloadKind {
  /// Play [ModuleContent.video] — an uploaded lesson video whose status is
  /// `ready` (§5.14a). Checked before [link], since Video content no longer
  /// uses `external_url`.
  video,

  /// An uploaded video exists but can't be played yet — still processing,
  /// failed, or unavailable (§5.14a). The row shows a status instead of
  /// opening anything, and doesn't block "mark module complete" because
  /// there's nothing the user could watch.
  videoNotReady,

  /// Open [ModuleContent.externalUrl] — used by "Links" (and any old Video
  /// item still stored as a plain link).
  link,

  /// Open [ModuleContent.documentUrl] — used by "PDF"/"Documents".
  document,

  /// Show [ModuleContent.notes] inline — used by "Notes".
  notes,

  /// Nothing to open (locked, or a "Quiz" placeholder row per §9.1).
  none,
}

/// Where an uploaded lesson video is in the backend's pipeline — the
/// `video.status` field from §5.14a.
enum VideoStatus {
  /// The Admin uploaded a file; it's still being converted for streaming.
  processing,

  /// Conversion failed — show a generic "video unavailable" message.
  failed,

  /// Converted, but the backend can't sign playback cookies right now
  /// (shouldn't happen in production).
  unavailable,

  /// Fully playable — [ContentVideo.hlsUrl] and [ContentVideo.cookies] are set.
  ready,

  /// A status value this app version doesn't know yet — treated like
  /// [unavailable] so a future backend change can't crash the app.
  unknown;

  /// Maps the backend's raw `status` string to a [VideoStatus].
  static VideoStatus fromApi(String? raw) {
    switch (raw) {
      case 'processing':
        return VideoStatus.processing;
      case 'failed':
        return VideoStatus.failed;
      case 'unavailable':
        return VideoStatus.unavailable;
      case 'ready':
        return VideoStatus.ready;
      default:
        return VideoStatus.unknown;
    }
  }
}

/// An uploaded lesson video streamed from CloudFront (§5.14a).
///
/// When [status] is [VideoStatus.ready], playing it needs both the
/// [hlsUrl] *and* the three signed [cookies] — CloudFront rejects every
/// request (playlist and each video segment) that doesn't carry them. The
/// cookies cover every video in the same course and expire at [expiresAt].
class ContentVideo {
  /// Where this video is in the upload → convert → ready pipeline.
  final VideoStatus status;

  /// The HLS master playlist URL (`.m3u8`). Only set when [status] is ready.
  final String? hlsUrl;

  /// The CloudFront signed cookies (`CloudFront-Policy`,
  /// `CloudFront-Signature`, `CloudFront-Key-Pair-Id`). Empty unless ready.
  final Map<String, String> cookies;

  /// When [cookies] stop working (default ~3 hours after the course was
  /// fetched). After this, re-fetch `GET /courses/{id}` for fresh ones.
  final DateTime? expiresAt;

  /// Constructs a [ContentVideo].
  const ContentVideo({
    required this.status,
    this.hlsUrl,
    this.cookies = const {},
    this.expiresAt,
  });

  /// Parses a [ContentVideo] from the backend's `video` object.
  factory ContentVideo.fromJson(Map<String, dynamic> json) {
    final rawCookies = json['cookies'];
    final rawExpiry = json['expires_at'] as String?;
    return ContentVideo(
      status: VideoStatus.fromApi(json['status'] as String?),
      hlsUrl: json['hls_url'] as String?,
      cookies: rawCookies is Map
          ? rawCookies.map((key, value) => MapEntry('$key', '$value'))
          : const {},
      expiresAt: rawExpiry == null ? null : DateTime.tryParse(rawExpiry),
    );
  }

  /// True only when the video can actually be played right now.
  bool get isPlayable =>
      status == VideoStatus.ready && hlsUrl != null && cookies.isNotEmpty;

  /// True once [expiresAt] has passed — the cookies would now get a `403`
  /// from CloudFront, so the course must be re-fetched before playing.
  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);

  /// The HTTP headers the video player must send with every request — the
  /// three cookies joined into one `Cookie` header, e.g.
  /// `CloudFront-Policy=…; CloudFront-Signature=…; CloudFront-Key-Pair-Id=…`.
  Map<String, String> get httpHeaders {
    final cookieHeader = cookies.entries
        .map((entry) => '${entry.key}=${entry.value}')
        .join('; ');
    return {'Cookie': cookieHeader};
  }
}

/// One content item inside a [CourseModule].
class ModuleContent {
  /// Unique identifier for this content item.
  final int id;

  /// Display title of the content item.
  final String title;

  /// Raw, admin-managed content type label (e.g. "Video", "PDF", "Notes",
  /// "Documents", "Links", "Quiz", or any type an Admin has added). Use this
  /// only for a cosmetic icon/label lookup — never branch real behavior on
  /// it; use [payloadKind] for that instead.
  final String contentType;

  /// Position of this content item within its module.
  final int order;

  /// Whether this content is still locked (the owning course's
  /// `has_access` was `false` when this was fetched).
  final bool locked;

  /// The link URL, for content types like "Links". `null` while locked, or
  /// if this content type doesn't use this field. Video no longer uses this
  /// field since 12 Oct 2026 — see [video].
  final String? externalUrl;

  /// The uploaded document URL, for content types like "PDF"/"Documents".
  /// `null` while locked, or if this content type doesn't use this field.
  final String? documentUrl;

  /// Plain admin-typed text, for the "Notes" content type. `null` while
  /// locked, or if this content type doesn't use this field.
  final String? notes;

  /// The uploaded lesson video, for "Video" content (§5.14a). `null` while
  /// locked, or when nothing has been uploaded for this item yet.
  final ContentVideo? video;

  /// Constructs a [ModuleContent].
  const ModuleContent({
    required this.id,
    required this.title,
    required this.contentType,
    required this.order,
    required this.locked,
    this.externalUrl,
    this.documentUrl,
    this.notes,
    this.video,
  });

  /// Parses a [ModuleContent] from the backend's JSON object shape.
  factory ModuleContent.fromJson(Map<String, dynamic> json) {
    return ModuleContent(
      id: json['id'] as int,
      title: json['title'] as String,
      contentType: json['content_type'] as String,
      order: json['order'] as int,
      locked: json['locked'] as bool,
      externalUrl: json['external_url'] as String?,
      documentUrl: json['document_url'] as String?,
      notes: json['notes'] as String?,
      video: json['video'] is Map<String, dynamic>
          ? ContentVideo.fromJson(json['video'] as Map<String, dynamic>)
          : null,
    );
  }

  /// Which payload this content item actually carries — see
  /// [ContentPayloadKind]'s doc comment for why this, not [contentType], is
  /// the right thing to dispatch UI behavior on.
  ContentPayloadKind get payloadKind {
    if (locked) return ContentPayloadKind.none;
    final video = this.video;
    if (video != null) {
      return video.isPlayable
          ? ContentPayloadKind.video
          : ContentPayloadKind.videoNotReady;
    }
    if (externalUrl != null) return ContentPayloadKind.link;
    if (documentUrl != null) return ContentPayloadKind.document;
    if (notes != null) return ContentPayloadKind.notes;
    return ContentPayloadKind.none;
  }
}

/// One module within a course's curriculum.
class CourseModule {
  /// Unique identifier for the module.
  final int id;

  /// Display title of the module.
  final String title;

  /// Longer description shown under the module title, or `null`.
  final String? description;

  /// Position of this module within the course.
  final int order;

  /// Whether the user has completed this module — see
  /// `POST /courses/{id}/modules/{moduleId}/complete` (§5.20).
  final bool isCompleted;

  /// This module's content items, in order.
  final List<ModuleContent> contents;

  /// Constructs a [CourseModule].
  const CourseModule({
    required this.id,
    required this.title,
    required this.order,
    required this.isCompleted,
    required this.contents,
    this.description,
  });

  /// Parses a [CourseModule] from the backend's JSON object shape.
  factory CourseModule.fromJson(Map<String, dynamic> json) {
    final contents = json['contents'] as List<dynamic>?;
    return CourseModule(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String?,
      order: json['order'] as int,
      isCompleted: json['is_completed'] as bool,
      contents: contents == null
          ? const []
          : contents
              .map((item) =>
                  ModuleContent.fromJson(item as Map<String, dynamic>))
              .toList(),
    );
  }

  /// Returns a copy of this module with [isCompleted] replaced.
  CourseModule copyWith({bool? isCompleted}) {
    return CourseModule(
      id: id,
      title: title,
      description: description,
      order: order,
      isCompleted: isCompleted ?? this.isCompleted,
      contents: contents,
    );
  }

  /// Whether every openable content item in this module (i.e. every
  /// [ModuleContent] whose [ModuleContent.payloadKind] isn't
  /// [ContentPayloadKind.none] — locked items and unlinked "Quiz"
  /// placeholders are excluded automatically) has been fully consumed: a
  /// video played to the end, a PDF scrolled to its last page, or a Notes
  /// item opened at least once.
  ///
  /// [consumedContentIds] is purely a client-side, in-memory signal (see
  /// `CourseDetailState`) — the backend has no concept of per-content-item
  /// consumption, only whether a module was explicitly marked complete
  /// (§5.20). A module with nothing openable at all (every item locked, or
  /// only a Quiz placeholder) is vacuously "consumed" — there's nothing to
  /// gate on.
  bool allContentConsumed(Set<int> consumedContentIds) {
    return contents
        .where((content) =>
            content.payloadKind != ContentPayloadKind.none &&
            content.payloadKind != ContentPayloadKind.videoNotReady)
        .every((content) => consumedContentIds.contains(content.id));
  }
}

/// Represents one course, as returned by both `GET /courses` (list item —
/// [modules] is empty) and `GET /courses/{id}` (detail — [modules] populated).
/// One class serves both shapes since the only real difference is whether
/// `modules` is present in the JSON.
class Course {
  /// Unique identifier for the course.
  final int id;

  /// Course title.
  final String title;

  /// URL-friendly slug, mostly useful for building share links.
  final String slug;

  /// Full course description shown on the detail screen.
  final String description;

  /// Thumbnail image URL shown on course cards, or `null` if none uploaded.
  final String? thumbnailUrl;

  /// Real-money price in INR.
  final double price;

  /// Server-computed `price == 0` — always branch purchase UI off this,
  /// never re-derive it from [price] directly (§6 of
  /// `docs/COURSES_GUIDE.md`).
  final bool isFree;

  /// Topic category, or `null` if the course has none assigned.
  final CourseCategory? category;

  /// Free-text display name of the instructor.
  final String instructorName;

  /// Free-text duration label (e.g. "4 weeks"), or `null`.
  final String? duration;

  /// Days a purchase stays valid for, or `null` for lifetime access.
  final int? validityDays;

  /// Aggregate star rating out of 5, or `null` when there are no ratings
  /// yet — treat as "No ratings yet", never a fake `0.0`.
  final double? averageRating;

  /// Number of ratings this course has received.
  final int ratingCount;

  /// Number of students currently enrolled.
  final int studentCount;

  /// Whether the current user has access to this course's content.
  final bool hasAccess;

  /// When this course was created.
  final DateTime createdAt;

  /// When the current user's access to this course ends, or `null`.
  ///
  /// NOT sent by the API today: `GET /courses` only returns the course's
  /// `validity_days` and `has_access`, never the purchase's own `expires_at`
  /// (docs/COURSES_GUIDE.md §9.1). This is parsed from an optional
  /// `access_expires_at` field so a countdown appears the moment the backend
  /// starts sending it; until then it stays `null` and [access] reports only
  /// what is really known (lifetime vs an N-day window).
  final DateTime? accessExpiresAt;

  /// Percentage of modules completed by the current user, `0`–`100`, or
  /// `null` while [hasAccess] is `false` (progress isn't meaningful yet).
  final double? courseProgressPercent;

  /// Whether the current user has completed this course (unlocks its exam),
  /// or `null` while [hasAccess] is `false`.
  final bool? courseCompleted;

  /// This course's modules, in order. Empty on the `GET /courses` list
  /// shape, which never includes them.
  final List<CourseModule> modules;

  /// Constructs a [Course].
  const Course({
    required this.id,
    required this.title,
    required this.slug,
    required this.description,
    required this.price,
    required this.isFree,
    required this.instructorName,
    required this.ratingCount,
    required this.studentCount,
    required this.hasAccess,
    required this.createdAt,
    this.thumbnailUrl,
    this.category,
    this.duration,
    this.validityDays,
    this.accessExpiresAt,
    this.averageRating,
    this.courseProgressPercent,
    this.courseCompleted,
    this.modules = const [],
  });

  /// Parses a [Course] from the backend's JSON object shape (§5.12/§5.14).
  ///
  /// `description`/`instructor_name` are documented as always-present, but
  /// at least one real course in production has both as `null` (an admin
  /// entry that skipped those fields despite the form "requiring" them) —
  /// falling back to `''` here rather than crashing the whole page's parse,
  /// which previously took down every other course in the same response
  /// (including every other category, since `category_id=null`/"All"
  /// always includes it).
  factory Course.fromJson(Map<String, dynamic> json) {
    final categoryJson = json['category'] as Map<String, dynamic>?;
    final modulesJson = json['modules'] as List<dynamic>?;
    return Course(
      id: json['id'] as int,
      title: json['title'] as String,
      slug: json['slug'] as String,
      description: json['description'] as String? ?? '',
      thumbnailUrl: json['thumbnail_url'] as String?,
      price: (json['price'] as num).toDouble(),
      isFree: json['is_free'] as bool,
      category:
          categoryJson == null ? null : CourseCategory.fromJson(categoryJson),
      instructorName: json['instructor_name'] as String? ?? '',
      duration: json['duration'] as String?,
      validityDays: json['validity_days'] as int?,
      accessExpiresAt: json['access_expires_at'] is String
          ? DateTime.tryParse(json['access_expires_at'] as String)
          : null,
      averageRating: (json['average_rating'] as num?)?.toDouble(),
      ratingCount: json['rating_count'] as int,
      studentCount: json['student_count'] as int,
      hasAccess: json['has_access'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
      courseProgressPercent:
          (json['course_progress_percent'] as num?)?.toDouble(),
      courseCompleted: json['course_completed'] as bool?,
      modules: modulesJson == null
          ? const []
          : modulesJson
              .map(
                  (item) => CourseModule.fromJson(item as Map<String, dynamic>))
              .toList(),
    );
  }

  /// Returns a copy of this course with the given fields replaced — used for
  /// optimistic local patches after rating, module completion, or a
  /// successful enroll/purchase, so the UI updates immediately without an
  /// extra `GET /courses/{id}` round trip.
  Course copyWith({
    bool? hasAccess,
    double? courseProgressPercent,
    bool? courseCompleted,
    double? averageRating,
    int? ratingCount,
    List<CourseModule>? modules,
  }) {
    return Course(
      id: id,
      title: title,
      slug: slug,
      description: description,
      thumbnailUrl: thumbnailUrl,
      price: price,
      isFree: isFree,
      category: category,
      instructorName: instructorName,
      duration: duration,
      validityDays: validityDays,
      accessExpiresAt: accessExpiresAt,
      averageRating: averageRating ?? this.averageRating,
      ratingCount: ratingCount ?? this.ratingCount,
      studentCount: studentCount,
      hasAccess: hasAccess ?? this.hasAccess,
      createdAt: createdAt,
      courseProgressPercent:
          courseProgressPercent ?? this.courseProgressPercent,
      courseCompleted: courseCompleted ?? this.courseCompleted,
      modules: modules ?? this.modules,
    );
  }

  /// Courses priced above this (in INR) get the premium experience: a gold
  /// badge and accents on cards, the course page and the video player.
  static const double premiumPriceThreshold = 10000;

  /// Whether this is a premium course — priced above
  /// [premiumPriceThreshold]. Free courses and cheaper ones are never premium.
  bool get isPremium => price > premiumPriceThreshold;

  /// What can truthfully be said about how long the user keeps access.
  ///
  /// With a real [accessExpiresAt] this is a live countdown; without one it
  /// only reports the course's own window ([validityDays]) or lifetime access
  /// — it never guesses days remaining. [now] is injectable for tests.
  CourseAccessInfo access({DateTime? now}) {
    final expires = accessExpiresAt;
    if (expires != null) {
      final remaining = expires.difference(now ?? DateTime.now());
      if (remaining.isNegative || remaining == Duration.zero) {
        return const CourseAccessInfo(
          kind: CourseAccessKind.expired,
          label: 'Access expired',
        );
      }
      // Round up: 2 hours left still reads "1 day left", never "0 days".
      final days = (remaining.inHours / 24).ceil();
      return CourseAccessInfo(
        kind: days <= 7
            ? CourseAccessKind.expiringSoon
            : CourseAccessKind.limited,
        label: days == 1 ? '1 day left' : '$days days left',
        daysLeft: days,
      );
    }
    final window = validityDays;
    if (window == null) {
      return const CourseAccessInfo(
        kind: CourseAccessKind.lifetime,
        label: 'Lifetime access',
      );
    }
    return CourseAccessInfo(
      kind: CourseAccessKind.limited,
      label: window == 1 ? '1-day access' : '$window-day access',
    );
  }

  /// Finds the content item with [contentId] in any of this course's
  /// modules, or `null` if it isn't there. Used by the video player to pick
  /// up fresh CloudFront cookies after re-fetching the course (§5.14a).
  ModuleContent? findContent(int contentId) {
    for (final module in modules) {
      for (final content in module.contents) {
        if (content.id == contentId) return content;
      }
    }
    return null;
  }
}

/// One page of the `GET /courses` paginated response — mirrors [NewsPage]'s
/// shape for the same Laravel paginator envelope.
class CoursePage {
  /// The courses returned on this page.
  final List<Course> courses;

  /// The page number this response represents.
  final int currentPage;

  /// The last page number available for the current query.
  final int lastPage;

  /// Whether another page can be fetched — mirrors `links.next != null`.
  final bool hasNextPage;

  /// Constructs a [CoursePage].
  const CoursePage({
    required this.courses,
    required this.currentPage,
    required this.lastPage,
    required this.hasNextPage,
  });

  /// Parses a [CoursePage] from `GET /courses`'s decoded JSON response.
  factory CoursePage.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as List<dynamic>;
    final meta = json['meta'] as Map<String, dynamic>;
    final links = json['links'] as Map<String, dynamic>;
    return CoursePage(
      courses: data
          .map((item) => Course.fromJson(item as Map<String, dynamic>))
          .toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      hasNextPage: links['next'] != null,
    );
  }
}

/// The response shape of `POST /courses/{id}/rating` (§5.15).
class RatingResult {
  /// The course's new aggregate rating after this submission.
  final double? averageRating;

  /// The course's new rating count after this submission.
  final int ratingCount;

  /// Constructs a [RatingResult].
  const RatingResult({required this.averageRating, required this.ratingCount});

  /// Parses a [RatingResult] from the backend's JSON object shape.
  factory RatingResult.fromJson(Map<String, dynamic> json) {
    return RatingResult(
      averageRating: (json['average_rating'] as num?)?.toDouble(),
      ratingCount: json['rating_count'] as int,
    );
  }
}

/// The response shape of `POST /courses/{id}/purchase` (§5.22) — a Razorpay
/// order to open Checkout with, in the common case.
///
/// If the user already has access to the course (e.g. an admin already
/// granted it), the backend instead returns a plain success [message] with
/// no order fields at all — [orderId] is `null` in that case, which is the
/// signal to skip opening Checkout entirely and just refresh the course.
class CoursePurchaseOrder {
  /// This purchase's id — pass it to `verify()` (§5.23). `null` when no
  /// order was created (see class doc).
  final int? purchaseId;

  /// The Razorpay order id to open Checkout with. `null` when no order was
  /// created (see class doc).
  final String? orderId;

  /// The order amount in rupees — multiply by 100 for Checkout's paise.
  final int? amount;

  /// The order's currency, e.g. `"INR"`.
  final String? currency;

  /// The Razorpay Key ID to open Checkout with — never hardcode this in the
  /// app, always use whatever this response returns (§8 of
  /// `docs/RAZORPAY_PAYMENT_GATEWAY_GUIDE.md`).
  final String? key;

  /// A human-readable message — populated on the "already has access" path,
  /// otherwise `null`.
  final String? message;

  /// Constructs a [CoursePurchaseOrder].
  const CoursePurchaseOrder({
    this.purchaseId,
    this.orderId,
    this.amount,
    this.currency,
    this.key,
    this.message,
  });

  /// Parses a [CoursePurchaseOrder] from the backend's JSON object shape.
  factory CoursePurchaseOrder.fromJson(Map<String, dynamic> json) {
    return CoursePurchaseOrder(
      purchaseId: json['purchase_id'] as int?,
      orderId: json['order_id'] as String?,
      amount: json['amount'] as int?,
      currency: json['currency'] as String?,
      key: json['key'] as String?,
      message: json['message'] as String?,
    );
  }
}

/// The response shape of `POST /courses/{id}/modules/{moduleId}/complete`
/// (§5.20) — the *whole course's* updated progress, not just the one module.
class ModuleProgressResult {
  /// The course's new overall progress percentage after this completion.
  final double courseProgressPercent;

  /// Whether the course is now fully complete (unlocks its exam).
  final bool courseCompleted;

  /// Constructs a [ModuleProgressResult].
  const ModuleProgressResult({
    required this.courseProgressPercent,
    required this.courseCompleted,
  });

  /// Parses a [ModuleProgressResult] from the backend's JSON object shape.
  factory ModuleProgressResult.fromJson(Map<String, dynamic> json) {
    return ModuleProgressResult(
      courseProgressPercent:
          (json['course_progress_percent'] as num).toDouble(),
      courseCompleted: json['course_completed'] as bool,
    );
  }
}

/// One answer option for an [ExamQuestion]. `is_correct` is never sent by
/// the backend (§5.17) — this app only ever knows an option's id and text.
class ExamOption {
  /// Unique identifier for this option — send this back in [ExamAnswer]
  /// when the user picks it.
  final int id;

  /// Display text for this option.
  final String optionText;

  /// Constructs an [ExamOption].
  const ExamOption({required this.id, required this.optionText});

  /// Parses an [ExamOption] from the backend's JSON object shape.
  factory ExamOption.fromJson(Map<String, dynamic> json) {
    return ExamOption(
      id: json['id'] as int,
      optionText: json['option_text'] as String,
    );
  }
}

/// One question inside an exam.
class ExamQuestion {
  /// Unique identifier for this question.
  final int id;

  /// The question's text.
  final String questionText;

  /// Raw question type — `'mcq'` or `'true_false'`. Stored as-is and never
  /// branched on: the API doc says render both identically as a
  /// single-select list of [options].
  final String questionType;

  /// Marks awarded for answering this question correctly.
  final int marks;

  /// Position of this question within the exam.
  final int order;

  /// This question's answer options, in order.
  final List<ExamOption> options;

  /// Constructs an [ExamQuestion].
  const ExamQuestion({
    required this.id,
    required this.questionText,
    required this.questionType,
    required this.marks,
    required this.order,
    required this.options,
  });

  /// Parses an [ExamQuestion] from the backend's JSON object shape.
  factory ExamQuestion.fromJson(Map<String, dynamic> json) {
    final options = json['options'] as List<dynamic>;
    return ExamQuestion(
      id: json['id'] as int,
      questionText: json['question_text'] as String,
      questionType: json['question_type'] as String,
      marks: json['marks'] as int,
      order: json['order'] as int,
      options: options
          .map((item) => ExamOption.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// One exam belonging to a course. A course has at most one exam going
/// forward (§9.2) — `GET /courses/{id}/exams` returns a list purely for
/// forward-compatibility, but this app should only ever render its first item.
class CourseExam {
  /// Unique identifier for this exam.
  final int id;

  /// Display title of the exam.
  final String title;

  /// Longer description, or `null`.
  final String? description;

  /// How long the user has to complete the exam once started.
  final int durationMinutes;

  /// Minimum percentage of [totalMarks] needed to pass.
  final int passingPercentage;

  /// Total marks available across every question.
  final int totalMarks;

  /// Marks needed to pass — server-computed, never re-derive this yourself.
  final int passMarks;

  /// Live count of this exam's questions — server-computed.
  final int totalQuestions;

  /// Maximum attempts allowed, or `null` for unlimited.
  final int? maxAttempts;

  /// How many attempts the current user has already used.
  final int attemptsUsed;

  /// Attempts left for the current user, or `null` iff [maxAttempts] is
  /// `null` (unlimited) — check for `null` before doing arithmetic on this.
  final int? attemptsRemaining;

  /// Days to wait after a failed attempt before retrying, or `null` for no
  /// cooldown.
  final int? retryWaitDays;

  /// Whether the current user can attempt this exam at all right now —
  /// independent of [attemptsRemaining]/the retry cooldown, both enforced
  /// separately at submission time (§5.18).
  final bool unlocked;

  /// This exam's questions — populated on `GET /exams/{id}` (§5.17), empty
  /// on the `GET /courses/{id}/exams` list shape (§5.16).
  final List<ExamQuestion> questions;

  /// Constructs a [CourseExam].
  const CourseExam({
    required this.id,
    required this.title,
    required this.durationMinutes,
    required this.passingPercentage,
    required this.totalMarks,
    required this.passMarks,
    required this.totalQuestions,
    required this.attemptsUsed,
    required this.unlocked,
    this.description,
    this.maxAttempts,
    this.attemptsRemaining,
    this.retryWaitDays,
    this.questions = const [],
  });

  /// Parses a [CourseExam] from the backend's JSON object shape.
  factory CourseExam.fromJson(Map<String, dynamic> json) {
    final questions = json['questions'] as List<dynamic>?;
    return CourseExam(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String?,
      durationMinutes: json['duration_minutes'] as int,
      passingPercentage: json['passing_percentage'] as int,
      totalMarks: json['total_marks'] as int,
      passMarks: json['pass_marks'] as int,
      totalQuestions: json['total_questions'] as int,
      maxAttempts: json['max_attempts'] as int?,
      attemptsUsed: json['attempts_used'] as int,
      attemptsRemaining: json['attempts_remaining'] as int?,
      retryWaitDays: json['retry_wait_days'] as int?,
      unlocked: json['unlocked'] as bool,
      questions: questions == null
          ? const []
          : questions
              .map(
                  (item) => ExamQuestion.fromJson(item as Map<String, dynamic>))
              .toList(),
    );
  }
}

/// Request-side value type for one answer inside `POST /exams/{id}/attempts`
/// (§5.18) — has no `fromJson`, only [toJson], since this only ever gets sent.
class ExamAnswer {
  /// The question being answered.
  final int questionId;

  /// The chosen option's id, or `null` if the user skipped this question.
  final int? selectedOptionId;

  /// Constructs an [ExamAnswer].
  const ExamAnswer({required this.questionId, this.selectedOptionId});

  /// Serializes this answer to the JSON shape the backend expects.
  Map<String, dynamic> toJson() {
    return {
      'question_id': questionId,
      'selected_option_id': selectedOptionId,
    };
  }
}

/// The result of one exam attempt, as returned by both `POST
/// /exams/{id}/attempts` (§5.18) and `GET /exams/{id}/attempts` (§5.19).
class ExamAttempt {
  /// Unique identifier for this attempt.
  final int id;

  /// Marks scored on this attempt.
  final int score;

  /// Total marks available on this exam (same as [CourseExam.totalMarks]).
  final int totalMarks;

  /// Marks needed to pass (same as [CourseExam.passMarks]).
  final int passMarks;

  /// Whether this attempt passed — already computed server-side
  /// (`score >= passMarks`), never re-derive it.
  final bool isPassed;

  /// When this attempt was submitted.
  final DateTime attemptedAt;

  /// Constructs an [ExamAttempt].
  const ExamAttempt({
    required this.id,
    required this.score,
    required this.totalMarks,
    required this.passMarks,
    required this.isPassed,
    required this.attemptedAt,
  });

  /// Parses an [ExamAttempt] from the backend's JSON object shape.
  factory ExamAttempt.fromJson(Map<String, dynamic> json) {
    return ExamAttempt(
      id: json['id'] as int,
      score: json['score'] as int,
      totalMarks: json['total_marks'] as int,
      passMarks: json['pass_marks'] as int,
      isPassed: json['is_passed'] as bool,
      attemptedAt: DateTime.parse(json['attempted_at'] as String),
    );
  }
}

/// One certificate as returned by `GET /certificates` (§5.11) — this
/// endpoint never returns a still-pending certificate, but does return both
/// `"approved"` and (since 13 Aug 2026) `"rejected"` ones.
class Certificate {
  /// Unique identifier for this certificate.
  final int id;

  /// Either `"approved"` or `"rejected"`.
  final String status;

  /// The course's title at the time the certificate was earned — display
  /// only, not linkable back to a real course from this field alone.
  final String courseTitle;

  /// Human-readable certificate number, shown on the rendered PDF and used
  /// for public verification.
  final String certificateNumber;

  /// When this certificate was issued (set at admin-approval time), or
  /// `null` for a rejected certificate — it was never approved.
  final DateTime? issuedAt;

  /// When an admin approved this certificate, or `null` for a rejected one.
  final DateTime? approvedAt;

  /// Direct URL to the rendered certificate PDF — no extra auth needed to
  /// load it. `null` for a rejected certificate (nothing was rendered).
  final String? fileUrl;

  /// Why an admin rejected this certificate — `null` unless [status] is
  /// `"rejected"`.
  final String? rejectionReason;

  /// Constructs a [Certificate].
  const Certificate({
    required this.id,
    required this.status,
    required this.courseTitle,
    required this.certificateNumber,
    this.issuedAt,
    this.approvedAt,
    this.fileUrl,
    this.rejectionReason,
  });

  /// Parses a [Certificate] from the backend's JSON object shape.
  factory Certificate.fromJson(Map<String, dynamic> json) {
    return Certificate(
      id: json['id'] as int,
      status: json['status'] as String,
      courseTitle: json['course_title'] as String,
      certificateNumber: json['certificate_number'] as String,
      issuedAt: json['issued_at'] == null
          ? null
          : DateTime.parse(json['issued_at'] as String),
      approvedAt: json['approved_at'] == null
          ? null
          : DateTime.parse(json['approved_at'] as String),
      fileUrl: json['file_url'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
    );
  }
}

/// The kinds of access a purchased course can be in.
enum CourseAccessKind {
  /// No expiry — the user keeps the course forever.
  lifetime,

  /// Access has an end (a window length, or a known number of days left) that
  /// is not close yet.
  limited,

  /// A known expiry within the next 7 days.
  expiringSoon,

  /// A known expiry that has passed.
  expired,
}

/// A display-ready summary of a course's access, from [Course.access].
class CourseAccessInfo {
  /// Which kind of access this is.
  final CourseAccessKind kind;

  /// Short text for a chip, e.g. `Lifetime access` or `12 days left`.
  final String label;

  /// Whole days left, only when a real expiry date is known.
  final int? daysLeft;

  /// Constructs a [CourseAccessInfo].
  const CourseAccessInfo({
    required this.kind,
    required this.label,
    this.daysLeft,
  });
}
