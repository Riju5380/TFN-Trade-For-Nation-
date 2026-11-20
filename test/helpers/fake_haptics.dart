/// Test doubles for the haptic feedback preference — no real
/// secure-storage platform channel touched by any widget test that uses
/// these.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tfn/core/storage/haptics_storage.dart';

/// In-memory [HapticsStorage] fake. Starts with nothing persisted, same as
/// a fresh install — [HapticsNotifier] then defaults to [HapticsMode.system].
class FakeHapticsStorage implements HapticsStorage {
  /// The currently "persisted" choice, or `null` for nothing saved yet.
  HapticsMode? mode;

  @override
  Future<void> saveMode(HapticsMode value) async => mode = value;

  @override
  Future<HapticsMode?> readMode() async => mode;
}

/// Provider overrides for a test that should see [storage]'s persisted
/// haptics choice (or the default-System behavior, if omitted).
List<Override> hapticsOverrides({FakeHapticsStorage? storage}) {
  return [
    hapticsStorageProvider.overrideWithValue(storage ?? FakeHapticsStorage()),
  ];
}
