import 'package:tfn/core/storage/study_storage.dart';

/// In-memory [StudyStorage] for tests, so nothing touches the real
/// secure-storage platform channel.
class FakeStudyStorage implements StudyStorage {
  /// The saved values, by key. Tests can read this to check what was saved.
  final Map<String, String> data = {};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async {
    data[key] = value;
  }
}
