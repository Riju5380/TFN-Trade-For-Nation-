/// Formats [amount] as Indian rupees with Indian digit grouping, no decimals:
/// `₹999`, `₹50,000`, `₹1,25,000`.
///
/// Indian grouping puts the first comma after the last three digits and then
/// one every two digits, so large course prices stay easy to read.
String formatRupees(double amount) {
  final digits = amount.round().abs().toString();
  final sign = amount.round() < 0 ? '-' : '';
  if (digits.length <= 3) return '$sign₹$digits';

  final lastThree = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '$sign₹${groups.join(',')},$lastThree';
}
