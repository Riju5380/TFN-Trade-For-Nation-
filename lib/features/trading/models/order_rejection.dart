import '../../../core/network/api_exception.dart';
import '../../courses/course_format.dart';

/// Turns the backend's order refusals into friendly text
/// (docs/paper-trading/API_INDEX.md §5).
///
/// WHY key on `reason`, not the server `message`: the backend itself says
/// "Key on reason, not the text" — the wording can change, the machine reason
/// cannot. Server text is only a last-resort fallback for a reason we do not
/// know yet.
class OrderRejection {
  /// Machine reason, e.g. `insufficient_funds`. Empty when the error had none
  /// (a plain validation error, 404, 429…).
  final String reason;

  /// The server's own message, used only as a fallback.
  final String serverMessage;

  /// HTTP status of the failed call.
  final int statusCode;

  /// Extra keys that came with the reason (`required`, `available`,
  /// `lowest`, `highest`, `tick_size`, `lot_size`, `max_quantity`).
  final Map<String, dynamic> extras;

  /// Constructs an [OrderRejection].
  const OrderRejection({
    required this.reason,
    required this.serverMessage,
    required this.statusCode,
    this.extras = const {},
  });

  /// Reads the refusal out of an [ApiException]'s JSON body.
  factory OrderRejection.fromException(ApiException e) {
    return OrderRejection(
      reason: e.body['reason'] as String? ?? '',
      serverMessage: e.message,
      statusCode: e.statusCode,
      extras: e.body,
    );
  }

  /// True for `403 segment_disabled`: the ticket should close and the
  /// segments be refreshed — NO error toast (the segment simply vanished).
  bool get isSegmentDisabled => reason == 'segment_disabled';

  /// True when the Limit option should be hidden from now on.
  bool get isLimitDisabled => reason == 'limit_orders_disabled';

  /// True for `422 cancel_not_allowed`: the order already filled or closed.
  bool get isCancelNotAllowed => reason == 'cancel_not_allowed';

  /// Plain-English text for the user, built from [reason] and [extras].
  String get message => messageForReason(reason, extras, serverMessage);

  /// Maps a machine [reason] to readable text. Also used for the preview,
  /// which sends a reason with no message and no extras (so [extras] may be
  /// empty and the figures are simply left out).
  static String messageForReason(
    String? reason, [
    Map<String, dynamic> extras = const {},
    String fallback = 'This order could not be placed.',
  ]) {
    String? money(String key) {
      final value = double.tryParse('${extras[key] ?? ''}');
      return value == null ? null : formatRupees(value);
    }

    switch (reason) {
      case 'wallet_inactive':
        return 'Your Paper Trading subscription is not active.';
      case 'segment_disabled':
        return 'This market is not available right now.';
      case 'instrument_unavailable':
        return 'This instrument cannot be traded right now.';
      case 'market_closed':
        return 'The market is closed right now.';
      case 'price_unavailable':
        return 'No live price is available for this instrument.';
      case 'stale_price':
        return 'Live prices are paused. Please try again shortly.';
      case 'invalid_quantity':
        final lot = extras['lot_size'];
        return lot == null
            ? 'That quantity is not allowed for this instrument.'
            : 'Quantity must be a multiple of $lot.';
      case 'exceeds_freeze_quantity':
      case 'exceeds_max_order_size':
        final max = extras['max_quantity'];
        if (max == null) {
          return 'That quantity is above the largest order allowed.';
        }
        // A future is ordered in lots: say the limit in lots too
        // (max_quantity is in contracts, PHASE_3 §3).
        final lot = int.tryParse('${extras['instrument_lot_size'] ?? ''}');
        final contracts = int.tryParse('$max');
        if (lot != null && lot > 1 && contracts != null) {
          return 'The largest order allowed is ${contracts ~/ lot} lots '
              '($contracts contracts).';
        }
        return 'The largest order allowed is $max.';
      case 'invalid_price':
        final lowest = money('lowest');
        final highest = money('highest');
        if (lowest != null && highest != null) {
          return 'Limit price must be between $lowest and $highest.';
        }
        final tick = extras['tick_size'];
        return tick == null
            ? 'That limit price is not allowed.'
            : 'Limit price must be in steps of ₹$tick.';
      case 'limit_orders_disabled':
        return 'Limit orders are switched off. Place a market order instead.';
      case 'insufficient_funds':
        final required = money('required');
        final available = money('available');
        if (required != null && available != null) {
          return 'Not enough balance. You need $required but have '
              '$available available.';
        }
        return 'Not enough available balance for this order.';
      case 'short_selling_not_allowed':
        return 'Selling more than you hold is not allowed.';
      case 'cash_negative_lock':
        return 'Your account is limited to closing positions only.';
      case 'cancel_not_allowed':
        return 'Already filled or closed, so it cannot be cancelled.';
      case 'contract_expired':
        return 'This contract has expired.';
      case 'expiry_cutoff_passed':
        return 'This contract expires today, so new positions can no longer '
            'be opened. You can still close an existing one.';
      case 'spec_unverified':
        return 'This contract is not open for trading yet.';
      default:
        return fallback;
    }
  }
}
