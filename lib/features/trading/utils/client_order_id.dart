import 'dart:math';

/// Creates a random version-4 UUID for an order's `client_order_id`.
///
/// WHY: the backend uses this id to make orders **idempotent**. One user
/// action gets one id; if the same id is sent again (a double tap, or a retry
/// after a timeout) the server returns the original order instead of placing
/// a second one (docs/paper-trading/PHASE_2 §7).
///
/// [random] can be supplied by tests for a repeatable result; the app uses a
/// secure random generator.
String newClientOrderId([Random? random]) {
  final rng = random ?? Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  // Version 4 and RFC 4122 variant bits, so the server's UUID validation passes.
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int from, int to) => bytes
      .sublist(from, to)
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}
