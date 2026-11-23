import 'package:flutter/material.dart';

/// Formats a timestamp as "23 Nov, 11:46 AM" in the phone's local time (IST in
/// practice — the server sends UTC and the device clock converts it, README
/// rule 12). Returns "—" for a missing time.
///
/// WHY by hand: the project does not depend on the `intl` package, and this is
/// the only date format the trading screens need.
String formatDateTime(DateTime? time) {
  if (time == null) return '—';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  final suffix = time.hour < 12 ? 'AM' : 'PM';
  return '${time.day} ${months[time.month - 1]}, $hour12:$minute $suffix';
}

/// Formats a date as "23 Nov 2026" (used by the trades date filter).
String formatDate(DateTime time) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${time.day} ${months[time.month - 1]} ${time.year}';
}

/// Badge text for an order or trade that the system (not the user) created, or
/// `null` for the user's own. Shown so the user is not surprised by a trade
/// they did not place (PHASE_2 §6.5 / §6.8).
String? systemSourceLabel(String source) {
  switch (source) {
    case 'user':
      return null;
    case 'quarter_end':
      return 'Quarter end';
    case 'auto_square_off':
      return 'Auto square-off';
    case 'expiry':
      return 'Expiry';
    case 'ipo_allotment':
      return 'IPO';
    default:
      return 'System';
  }
}

/// Readable label for an order status ("executed" → "Executed").
String orderStatusLabel(String status) {
  if (status.isEmpty) return '—';
  return status[0].toUpperCase() + status.substring(1);
}

/// The colour for an order status chip: green when filled, amber while
/// waiting, red when refused, grey otherwise.
Color orderStatusColor(String status, ColorScheme scheme) {
  switch (status) {
    case 'executed':
      return scheme.primary;
    case 'pending':
      return scheme.tertiary;
    case 'rejected':
      return scheme.error;
    default:
      return scheme.onSurfaceVariant;
  }
}

/// Green for a gain, red for a loss, neutral for zero or an unknown value
/// (`null`, shown as "—").
Color pnlColor(double? value, ColorScheme scheme) {
  if (value == null || value == 0) return scheme.onSurfaceVariant;
  return value > 0 ? scheme.primary : scheme.error;
}
