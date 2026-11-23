/// Small parsing helpers shared by the paper-trading models.
library;

/// Turns a money/price value from the API into a `double` for DISPLAY.
///
/// WHY a helper: the backend sends money as **strings** (`"2874.30"`) so no
/// precision is lost on the wire (docs/paper-trading/README.md rule 1), but
/// the wallet `balance` is a JSON **number**. This accepts both, and returns
/// `null` for a missing or unparseable value so the screen can show "—"
/// instead of a fake zero.
///
/// The app never does money maths with these values (fill price, charges and
/// P&L all come from the server, PHASE_2 §7) — it only formats them.
double? parseMoney(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

/// Parses an ISO-8601 timestamp (`...Z`) into the device's local time, or
/// `null` when missing. The server sends UTC; the phone clock shows IST
/// (README rule 12).
DateTime? parseTimestamp(Object? value) {
  if (value is! String) return null;
  return DateTime.tryParse(value)?.toLocal();
}
