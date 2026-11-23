import 'trade_format.dart';

/// Turns a server date (`2026-11-26`) into "26 Nov 2026" for a chip or label.
/// Returns the text unchanged if it is not a date, so a surprise value is shown
/// rather than hidden.
String expiryLabel(String? isoDate) {
  final date = DateTime.tryParse(isoDate ?? '');
  return date == null ? (isoDate ?? '—') : formatDate(date);
}

/// A short "26 Nov" form for tight spaces (the underlyings list).
String expiryShortLabel(String? isoDate) {
  final date = DateTime.tryParse(isoDate ?? '');
  if (date == null) return isoDate ?? '—';
  final full = formatDate(date); // "26 Nov 2026"
  return full.substring(0, full.length - 5);
}

/// The note to show on an expiry day once new positions are no longer allowed,
/// or `null` when nothing needs saying (PHASE_3 §6.1 and §7).
///
/// The rule is the server's: from `expiry_cutoff_minutes_before_close` (30 by
/// default) before the close, only CLOSING orders are accepted. The app cannot
/// read that setting, so this uses the documented default and the segment's
/// real close time — it is only a heads-up. The server still decides, and a
/// refused order comes back as `expiry_cutoff_passed`.
///
/// [now] is the phone's clock (IST in practice) and [closeTime] is the
/// segment's `HH:mm` close (default `15:30`).
String? expiryDayNote({
  required String? expiry,
  required DateTime now,
  String? closeTime,
  int cutoffMinutes = 30,
}) {
  final date = DateTime.tryParse(expiry ?? '');
  if (date == null) return null;
  final isToday =
      date.year == now.year && date.month == now.month && date.day == now.day;
  if (!isToday) return null;

  final close = closeTime ?? '15:30';
  final parts = close.split(':');
  final hour = int.tryParse(parts.first) ?? 15;
  final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 30 : 30;
  final closeAt = DateTime(now.year, now.month, now.day, hour, minute);
  final cutoff = closeAt.subtract(Duration(minutes: cutoffMinutes));
  if (now.isBefore(cutoff)) return null;
  return 'Only closing orders until $close';
}
