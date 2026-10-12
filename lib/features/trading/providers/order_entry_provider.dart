import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/instrument_model.dart';

/// Supported order types per REQUIREMENTS.md Appendix A feature specification.
enum OrderType {
  /// Executes immediately at current market price.
  market,

  /// Executes when price reaches user-specified limit price or better.
  limit,

  /// Triggers a market order when trigger price is hit.
  slMarket,

  /// Triggers a limit order when trigger price is hit.
  slLimit,

  /// Cover Order — compulsory stop loss placed with market/limit entry.
  coverOrder,

  /// Bracket Order (Robo) — entry order bundled with target and stop-loss orders.
  bracketOrder,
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

  /// Selected order type (Market, Limit, SL-Market, SL-Limit, Cover, Bracket).
  final OrderType orderType;

  /// Selected product holding type (Intraday vs Delivery).
  final ProductType productType;

  /// Flag indicating if Good Till Triggered (GTT) validity is enabled.
  final bool isGtt;

  /// Flag indicating if After Market Order (AMO) is enabled.
  final bool isAmo;

  /// Quantity or lot size to trade.
  final int quantity;

  /// User-specified limit price.
  final double price;

  /// User-specified trigger price for SL/CO/GTT orders.
  final double triggerPrice;

  /// User-specified target price for Bracket Orders (take profit).
  final double targetPrice;

  /// User-specified stop loss price for Bracket Orders.
  final double stopLossPrice;

  /// Constructs an [OrderEntryState] instance.
  const OrderEntryState({
    this.instrument,
    this.isBuy = true,
    this.orderType = OrderType.market,
    this.productType = ProductType.intraday,
    this.isGtt = false,
    this.isAmo = false,
    this.quantity = 1,
    this.price = 0.0,
    this.triggerPrice = 0.0,
    this.targetPrice = 0.0,
    this.stopLossPrice = 0.0,
  });

  /// Helper indicating whether limit price input field should be visible.
  bool get showPriceField =>
      orderType == OrderType.limit ||
      orderType == OrderType.slLimit ||
      orderType == OrderType.bracketOrder;

  /// Helper indicating whether trigger price input field should be visible.
  bool get showTriggerPriceField =>
      orderType == OrderType.slMarket ||
      orderType == OrderType.slLimit ||
      orderType == OrderType.coverOrder;

  /// Helper indicating whether Bracket Order target and stop-loss fields should be visible.
  bool get showBracketFields => orderType == OrderType.bracketOrder;

  /// Creates a copy of [OrderEntryState] with specified field updates.
  OrderEntryState copyWith({
    Instrument? instrument,
    bool? isBuy,
    OrderType? orderType,
    ProductType? productType,
    bool? isGtt,
    bool? isAmo,
    int? quantity,
    double? price,
    double? triggerPrice,
    double? targetPrice,
    double? stopLossPrice,
  }) {
    return OrderEntryState(
      instrument: instrument ?? this.instrument,
      isBuy: isBuy ?? this.isBuy,
      orderType: orderType ?? this.orderType,
      productType: productType ?? this.productType,
      isGtt: isGtt ?? this.isGtt,
      isAmo: isAmo ?? this.isAmo,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
      triggerPrice: triggerPrice ?? this.triggerPrice,
      targetPrice: targetPrice ?? this.targetPrice,
      stopLossPrice: stopLossPrice ?? this.stopLossPrice,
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
      targetPrice: instrument.price * (isBuy ? 1.02 : 0.98),
      stopLossPrice: instrument.price * (isBuy ? 0.98 : 1.02),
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

  /// Toggles GTT (Good Till Triggered) checkbox flag.
  void toggleGtt(bool value) {
    state = state.copyWith(isGtt: value);
  }

  /// Toggles AMO (After Market Order) checkbox flag.
  void toggleAmo(bool value) {
    state = state.copyWith(isAmo: value);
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
