import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which order types and options the backend currently allows.
///
/// WHY this exists: the backend ships some order features switched OFF and the
/// admin turns them on later (docs/paper-trading, backend reply 2026-11-21):
///  - Market is always available.
///  - Limit is available unless an order is answered with the
///    `limit_orders_disabled` rejection (Phase 2) — then we hide Limit.
///  - SL (stop-limit), SL-M (stop-market) and the GTT validity option arrive
///    with Phase 6b and are hidden until the server accepts them; a
///    `stop_orders_disabled` / `gtt_disabled` rejection hides them again.
///
/// The order sheet reads this to decide what to show, so when a phase goes
/// live only this provider's value changes — not the screen.
class OrderAvailability {
  /// Whether the Limit order type is offered.
  final bool limitEnabled;

  /// Whether SL (stop-limit) and SL-M (stop-market) are offered (Phase 6b).
  final bool stopOrdersEnabled;

  /// Whether the GTT ("good till triggered", up to 30 days) option is offered
  /// (Phase 6b).
  final bool gttEnabled;

  /// Constructs an [OrderAvailability]. Defaults match "Phase 1 is live":
  /// Market + Limit only, no stop orders and no GTT.
  const OrderAvailability({
    this.limitEnabled = true,
    this.stopOrdersEnabled = false,
    this.gttEnabled = false,
  });

  /// Returns a copy with the given fields replaced.
  OrderAvailability copyWith({
    bool? limitEnabled,
    bool? stopOrdersEnabled,
    bool? gttEnabled,
  }) {
    return OrderAvailability(
      limitEnabled: limitEnabled ?? this.limitEnabled,
      stopOrdersEnabled: stopOrdersEnabled ?? this.stopOrdersEnabled,
      gttEnabled: gttEnabled ?? this.gttEnabled,
    );
  }
}

/// Holds the current [OrderAvailability]. A [StateProvider] is enough because
/// it is one small value that gets replaced whole (e.g. after a rejection).
final orderAvailabilityProvider =
    StateProvider<OrderAvailability>((ref) => const OrderAvailability());
