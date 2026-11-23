/// On-device memory of the last system-closed trade the user was told about.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Remembers, per user, the highest trade id of an automatic square-off or an
/// expiry settlement that the app has already shown.
///
/// WHY: if the system closes a position while the app is closed, the app finds
/// out on the next open by reading the trades list. To show ONLY what is new it
/// must remember what it has already shown (docs/paper-trading PHASE_3 §6.5).
///
/// An interface so widget tests can override [seenTradeStorageProvider] with an
/// in-memory fake instead of the real secure-storage platform channel — the
/// same pattern as the other storage classes.
abstract class SeenTradeStorage {
  /// The highest trade id already shown to [userId], or `null` if the app has
  /// never checked for this user (the first check only sets a baseline).
  Future<int?> readLastSeen(int userId);

  /// Remembers [tradeId] as the highest one shown to [userId].
  Future<void> saveLastSeen(int userId, int tradeId);
}

/// Real [SeenTradeStorage] backed by [FlutterSecureStorage].
class SecureSeenTradeStorage implements SeenTradeStorage {
  final FlutterSecureStorage _storage;

  /// Constructs the storage, optionally with a custom [FlutterSecureStorage].
  SecureSeenTradeStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  /// One key per user, so two accounts on one phone do not share a marker.
  String _key(int userId) => 'last_seen_system_trade_$userId';

  @override
  Future<int?> readLastSeen(int userId) async {
    final value = await _storage.read(key: _key(userId));
    return value == null ? null : int.tryParse(value);
  }

  @override
  Future<void> saveLastSeen(int userId, int tradeId) =>
      _storage.write(key: _key(userId), value: '$tradeId');
}

/// Provider exposing the [SeenTradeStorage] the app should use. Overridden with
/// an in-memory fake in widget tests.
final seenTradeStorageProvider =
    Provider<SeenTradeStorage>((ref) => SecureSeenTradeStorage());
