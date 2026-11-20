/// Small text formatters shared by the course cards (Home and Courses tab).
library;

import 'models/course_model.dart';

/// Formats a rupee amount with Indian-style grouping and no decimals:
/// `13998` -> `₹13,998`, `1250000` -> `₹12,50,000`.
String formatRupees(double amount) {
  final whole = amount.round().toString();
  if (whole.length <= 3) return '₹$whole';

  // The last three digits stay together; the rest group in pairs.
  final lastThree = whole.substring(whole.length - 3);
  var rest = whole.substring(0, whole.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '₹${groups.join(',')},$lastThree';
}

/// The price label for [course]: "Free" or the formatted rupee price.
String coursePriceLabel(Course course) =>
    course.isFree ? 'Free' : formatRupees(course.price);

/// The rating label for [course]: "5.0 (1)", or "New" when nobody has
/// rated it yet.
String courseRatingLabel(Course course) {
  final average = course.averageRating;
  if (average == null || course.ratingCount == 0) return 'New';
  return '${average.toStringAsFixed(1)} (${course.ratingCount})';
}
