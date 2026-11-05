/// Remembers, on this phone, the star rating the user gave a course.
///
/// The API only accepts a rating (`POST /courses/{id}/rating`) and returns the
/// course's average and count; it never tells the app what *this user*
/// rated. Keeping the last rating they submitted locally lets the course page
/// show "Thanks for rating! You rated 4" when they come back. It is stored
/// per user (see `studyStorageProvider`) and is not synced between devices.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/study_storage.dart';

/// Storage key for the rating given to course [courseId].
String myRatingKey(int courseId) => 'study_v1_rating_$courseId';

/// Holds the user's own rating (1–5) for one course, or `null` if they have
/// not rated it from this phone.
class MyRatingNotifier extends StateNotifier<int?> {
  final StudyStorage _storage;
  final int _courseId;

  /// Constructs the notifier for [courseId] and loads any saved rating.
  MyRatingNotifier(this._storage, this._courseId) : super(null) {
    _load();
  }

  Future<void> _load() async {
    final raw = await _storage.read(myRatingKey(_courseId));
    final stars = raw == null ? null : int.tryParse(raw);
    if (stars != null && stars >= 1 && stars <= 5) state = stars;
  }

  /// Saves [stars] (1–5) as the user's rating. Other values are ignored.
  Future<void> save(int stars) async {
    if (stars < 1 || stars > 5) return;
    state = stars;
    await _storage.write(myRatingKey(_courseId), stars.toString());
  }
}

/// The user's own rating for one course, keyed by course id.
final myRatingProvider =
    StateNotifierProvider.family<MyRatingNotifier, int?, int>(
  (ref, courseId) =>
      MyRatingNotifier(ref.watch(studyStorageProvider), courseId),
);
