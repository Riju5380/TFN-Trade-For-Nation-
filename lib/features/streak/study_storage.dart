/// On-device storage for study time, streaks and the last-opened lesson.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'models/study_data.dart';

/// Persists [StudyData] so streaks survive an app restart.
///
/// An interface (rather than a concrete class) so widget tests can override
/// [studyStorageProvider] with an in-memory fake instead of touching the
/// real secure-storage platform channel — same pattern as the haptics and
/// theme storage. The data is saved on this phone only; nothing is sent to
/// the backend.
abstract class StudyStorage {
  /// Reads the saved data (defaults when nothing was ever saved).
  Future<StudyData> read();

  /// Saves [data], replacing what was there.
  Future<void> write(StudyData data);
}

/// Real [StudyStorage] backed by [FlutterSecureStorage].
class SecureStudyStorage implements StudyStorage {
  static const _key = 'study_data';

  final FlutterSecureStorage _storage;

  /// Constructs a [SecureStudyStorage], optionally with a custom
  /// [FlutterSecureStorage].
  SecureStudyStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<StudyData> read() async =>
      StudyData.decode(await _storage.read(key: _key));

  @override
  Future<void> write(StudyData data) =>
      _storage.write(key: _key, value: data.encode());
}

/// Provider exposing the [StudyStorage] the app should use.
///
/// Overridden with an in-memory fake in widget tests.
final studyStorageProvider =
    Provider<StudyStorage>((ref) => SecureStudyStorage());
