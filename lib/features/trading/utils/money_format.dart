import '../../courses/course_format.dart';

/// Formats a money amount with Indian digit grouping and two decimals, e.g.
/// `₹1,00,000.00`. Returns "—" for `null` (a figure the server did not send,
/// such as a stale price) so the screen never shows a fake zero.
///
/// WHY not `formatRupees` alone: that one rounds to whole rupees, fine for the
/// wallet header but wrong for share prices, where paise matter.
///
/// With [signed] true a leading `+` is added to positive values — used for
/// profit/loss figures.
String formatMoney(double? amount, {bool signed = false}) {
  if (amount == null) return '—';
  final negative = amount < 0;
  final absolute = amount.abs();
  // Work in whole paise so rounding can never show "₹9.100" or "₹10.00" wrongly.
  final paise = (absolute * 100).round();
  final whole = paise ~/ 100;
  final fraction = (paise % 100).toString().padLeft(2, '0');
  final grouped = formatRupees(whole.toDouble());
  final sign = negative && paise != 0 ? '-' : (signed && paise != 0 ? '+' : '');
  return '$sign$grouped.$fraction';
}
