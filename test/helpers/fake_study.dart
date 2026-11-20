/// Test doubles for the study streak feature — no real secure storage
/// touched, and a fixed "today" so streaks are predictable.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tfn/features/streak/models/study_data.dart';
import 'package:tfn/features/streak/providers/study_provider.dart';
import 'package:tfn/features/streak/study_storage.dart';

/// In-memory [StudyStorage]: starts with [data] and remembers every write.
class FakeStudyStorage implements StudyStorage {
  /// The data currently "on the phone".
  StudyData data;

  /// How many times [write] has been called.
  int writeCount = 0;

  /// Creates a fake holding [data] (empty by default).
  FakeStudyStorage([this.data = const StudyData()]);

  @override
  Future<StudyData> read() async => data;

  @override
  Future<void> write(StudyData newData) async {
    data = newData;
    writeCount++;
  }
}

/// Overrides the study storage and clock. [now] is the fixed "current time"
/// the streak is calculated against.
List<Override> studyOverrides({FakeStudyStorage? storage, DateTime? now}) {
  return [
    studyStorageProvider.overrideWithValue(storage ?? FakeStudyStorage()),
    if (now != null) studyClockProvider.overrideWithValue(() => now),
  ];
}
