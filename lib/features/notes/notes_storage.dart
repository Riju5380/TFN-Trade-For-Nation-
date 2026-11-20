/// On-device storage for the user's lesson notes.
library;

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'models/note.dart';

/// Persists the list of [Note]s so they survive an app restart.
///
/// An interface (rather than a concrete class) so widget tests can override
/// [notesStorageProvider] with an in-memory fake instead of touching the real
/// secure-storage platform channel — same pattern as the haptics and study
/// storage. Notes are kept on this phone only; nothing goes to the backend.
abstract class NotesStorage {
  /// Reads every saved note (empty when nothing was ever saved).
  Future<List<Note>> read();

  /// Saves [notes], replacing what was there.
  Future<void> write(List<Note> notes);
}

/// Real [NotesStorage] backed by [FlutterSecureStorage].
class SecureNotesStorage implements NotesStorage {
  static const _key = 'lesson_notes';

  final FlutterSecureStorage _storage;

  /// Constructs a [SecureNotesStorage], optionally with a custom
  /// [FlutterSecureStorage].
  SecureNotesStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<List<Note>> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final json = jsonDecode(raw);
      if (json is! List) return [];
      return [
        for (final entry in json)
          if (Note.fromJson(entry) case final note?) note,
      ];
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> write(List<Note> notes) => _storage.write(
        key: _key,
        value: jsonEncode([for (final note in notes) note.toJson()]),
      );
}

/// Provider exposing the [NotesStorage] the app should use.
///
/// Overridden with an in-memory fake in widget tests.
final notesStorageProvider =
    Provider<NotesStorage>((ref) => SecureNotesStorage());
