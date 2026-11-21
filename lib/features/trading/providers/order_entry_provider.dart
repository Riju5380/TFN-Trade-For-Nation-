import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/instrument_model.dart';

/// Order types the backend supports (docs/paper-trading + backend reply
/// 2026-11-21). Cover Order, Bracket Order, AMO and OCO are NOT supported and
/// have no plans to be, so they do not exist here.
///
/// Which of these the user actually sees is decided by
/// `orderAvailabilityProvider` — SL and SL-M stay hidden until Phase 6b is live.
enum OrderType {
  /// Executes immediately at the current market price. Always available.
  market,

  /// Executes at the user's limit price or better. Sent as `limit_price`,
  /// a string in tick-size steps.
  limit,

  /// Stop-limit ("SL", Phase 6b): needs `trigger_price` and `limit_price`.
  slLimit,

  /// Stop-market ("SL-M", Phase 6b): needs `trigger_price` only.
  slMarket,
}

/// Product type / position holding convention.
enum ProductType {
  /// Intraday position (squared off before market close).
  intraday,

  /// Delivery / Margin position (carried beyond current trading session).
  delivery,
}

/// State data class holding order placement form parameters.
class OrderEntryState {
  /// Target instrument being traded.
  final Instrument? instrument;

  /// True for Buy order, false for Sell order.
  final bool isBuy;

  /// Selected order type (Market, Limit, SL, SL-M).
  final OrderType orderType;

  /// Selected product holding type (Intraday vs Delivery).
  final ProductType productType;

  /// Whether the GTT validity option (`validity: "gtt"`, open up to 30 days)
  /// is ticked. Only offered once Phase 6b is live.
  final bool isGtt;

  /// Quantity or lot size to trade.
  final int quantity;

  /// User-specified limit price.
  final double price;

  /// User-specified trigger price for SL / SL-M orders.
  final double triggerPrice;

  /// Constructs an [OrderEntryState] instance.
  const OrderEntryState({
    this.instrument,
    this.isBuy = true,
    this.orderType = OrderType.market,
    this.productType = ProductType.intraday,
    this.isGtt = false,
    this.quantity = 1,
    this.price = 0.0,
    this.triggerPrice = 0.0,
  });

  /// Whether the limit price field is shown (Limit and SL need `limit_price`).
  bool get showPriceField =>
      orderType == OrderType.limit || orderType == OrderType.slLimit;

  /// Whether the trigger price field is shown (SL and SL-M need
  /// `trigger_price`).
  bool get showTriggerPriceField =>
      orderType == OrderType.slMarket || orderType == OrderType.slLimit;

  /// Creates a copy of [OrderEntryState] with specified field updates.
  OrderEntryState copyWith({
    Instrument? instrument,
    bool? isBuy,
    OrderType? orderType,
    ProductType? productType,
    bool? isGtt,
    int? quantity,
    double? price,
    double? triggerPrice,
  }) {
    return OrderEntryState(
      instrument: instrument ?? this.instrument,
      isBuy: isBuy ?? this.isBuy,
      orderType: orderType ?? this.orderType,
      productType: productType ?? this.productType,
      isGtt: isGtt ?? this.isGtt,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
      triggerPrice: triggerPrice ?? this.triggerPrice,
    );
  }
}

/// Riverpod [StateNotifier] managing order entry form state and interactions.
class OrderEntryNotifier extends StateNotifier<OrderEntryState> {
  /// Constructs an [OrderEntryNotifier] initialized with default state.
  OrderEntryNotifier() : super(const OrderEntryState());

  /// Initializes order entry form for a specific [instrument] and action [isBuy].
  void initialize(Instrument instrument, bool isBuy) {
    state = OrderEntryState(
      instrument: instrument,
      isBuy: isBuy,
      price: instrument.price,
      triggerPrice: instrument.price,
    );
  }

  /// Sets Buy (`true`) or Sell (`false`) action.
  void setBuySell(bool isBuy) {
    state = state.copyWith(isBuy: isBuy);
  }

  /// Sets selected [orderType].
  void setOrderType(OrderType orderType) {
    state = state.copyWith(orderType: orderType);
  }

  /// Sets selected [productType].
  void setProductType(ProductType productType) {
    state = state.copyWith(productType: productType);
  }

  /// Toggles the GTT validity flag.
  void toggleGtt(bool value) {
    state = state.copyWith(isGtt: value);
  }

  /// Updates quantity lot size.
  void setQuantity(int quantity) {
    state = state.copyWith(quantity: quantity);
  }
}

/// Riverpod provider for managing order entry UI state in trading forms.
final orderEntryProvider =
    StateNotifierProvider.autoDispose<OrderEntryNotifier, OrderEntryState>(
        (ref) {
  return OrderEntryNotifier();
});
