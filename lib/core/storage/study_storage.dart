/// On-device storage for study data: video resume points, lesson notes,
/// document bookmarks and the last page read.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../features/auth/providers/auth_provider.dart';

/// A tiny string key/value store for study data.
///
/// An interface (rather than a concrete class) so widget tests can override
/// [studyStorageProvider] with an in-memory fake instead of touching the real
/// secure-storage platform channel — mirrors `haptics_storage.dart`.
///
/// This data lives only on the phone: the backend has no notes/bookmarks API,
/// so it is not synced across devices and is lost if the app is uninstalled.
abstract class StudyStorage {
  /// Reads the string saved under [key], or `null` if nothing was saved.
  Future<String?> read(String key);

  /// Saves [value] under [key], replacing any previous value.
  Future<void> write(String key, String value);
}

/// Real [StudyStorage] backed by [FlutterSecureStorage].
class SecureStudyStorage implements StudyStorage {
  final FlutterSecureStorage _storage;

  /// Constructs a [SecureStudyStorage], optionally with a custom
  /// [FlutterSecureStorage].
  SecureStudyStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      // Study data is a convenience; a storage failure must never break
      // playback or reading.
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // See [read].
    }
  }
}

/// A [StudyStorage] that keeps one user's data apart from everyone else's.
///
/// Every key is prefixed with [scope] (the user's id), so two accounts that
/// log in on the same phone never see each other's notes, bookmarks, last
/// page or study time. Without this, lesson ids alone identified the data
/// and the second account inherited the first one's.
class ScopedStudyStorage implements StudyStorage {
  final StudyStorage _inner;
  final String _scope;

  /// Constructs a [ScopedStudyStorage] that prefixes keys with [scope].
  ScopedStudyStorage(this._inner, this._scope);

  String _scoped(String key) => '$_scope:$key';

  @override
  Future<String?> read(String key) => _inner.read(_scoped(key));

  @override
  Future<void> write(String key, String value) =>
      _inner.write(_scoped(key), value);
}

/// Provider exposing the app's [StudyStorage], scoped to the logged-in user.
///
/// It is rebuilt when a different user logs in, so each account reads and
/// writes only its own study data. While nobody is logged in the data is
/// unscoped (nothing is read or written then in practice).
final studyStorageProvider = Provider<StudyStorage>((ref) {
  final userId = ref.watch(authProvider.select((state) => state.user?.id));
  final storage = SecureStudyStorage();
  return userId == null ? storage : ScopedStudyStorage(storage, 'u$userId');
});
