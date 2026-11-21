/// The Razorpay order created by `POST /paper-trading/subscribe`
/// (docs/paper-trading/PHASE_1_Foundation.md §9).
///
/// Everything Razorpay Checkout needs to open, plus the backend's own
/// `payment_id`, which the later verify call needs in its URL.
class SubscriptionOrder {
  /// The backend's payment row id — used in
  /// `POST /paper-trading/subscriptions/{paymentId}/verify`.
  final int paymentId;

  /// Razorpay order id (`order_...`, or `stub_order_...` while the backend's
  /// gateway is in stub mode).
  final String orderId;

  /// Amount in **rupees**. A JSON number, possibly without a decimal point.
  /// Razorpay Checkout wants paise — see [amountInPaise].
  final num amount;

  /// Currency code, `INR`.
  final String currency;

  /// Razorpay public key id to open Checkout with.
  final String key;

  /// Constructs a [SubscriptionOrder].
  const SubscriptionOrder({
    required this.paymentId,
    required this.orderId,
    required this.amount,
    required this.currency,
    required this.key,
  });

  /// Builds an order from the API response body.
  factory SubscriptionOrder.fromJson(Map<String, dynamic> json) {
    return SubscriptionOrder(
      paymentId: (json['payment_id'] as num).toInt(),
      orderId: json['order_id'] as String,
      amount: json['amount'] as num,
      currency: json['currency'] as String? ?? 'INR',
      key: json['key'] as String,
    );
  }

  /// [amount] converted to paise (Razorpay's unit). `round()` guards against
  /// floating-point noise such as 999.00000001 * 100.
  int get amountInPaise => (amount * 100).round();
}
