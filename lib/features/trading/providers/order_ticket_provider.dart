import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../../wallet/providers/paper_wallet_provider.dart';
import '../models/instrument_model.dart';
import '../models/order_preview_model.dart';
import '../models/order_rejection.dart';
import '../models/order_result_model.dart';
import '../models/paper_order_model.dart';
import '../repository/paper_trading_repository.dart';
import '../utils/client_order_id.dart';
import 'order_availability_provider.dart';
import 'paper_trading_refresh_provider.dart';
import 'segments_provider.dart';

/// How long to wait after the last change before asking the server for a
/// preview (PHASE_2 §6.3: "debounced ~400 ms").
const Duration orderPreviewDebounce = Duration(milliseconds: 400);

/// What the ticket needs to start: the share and which side was tapped.
typedef OrderTicketArgs = ({Instrument instrument, OrderSide side});

/// Everything the order ticket screen draws.
class OrderTicketState {
  /// Buy or sell.
  final OrderSide side;

  /// What the user typed in the quantity box (kept as text so a half-typed
  /// value is not rewritten under their finger).
  final String quantityText;

  /// Market or limit.
  final OrderType orderType;

  /// The limit price text (only used for limit orders).
  final String limitPriceText;

  /// The last preview the server gave, or `null` before the first / when the
  /// inputs are not valid yet. Kept while a new one loads so the figures do
  /// not flicker (PHASE_2 §6.3).
  final OrderPreview? preview;

  /// True while a preview request is waiting or in flight.
  final bool isPreviewLoading;

  /// A readable problem with the preview call itself (network, rate limit).
  final String? previewError;

  /// True from tapping Confirm until the server answers.
  final bool isSubmitting;

  /// A readable reason the last Confirm failed, shown under the button.
  final String? submitError;

  /// The server's answer once the order went through. When set, the ticket
  /// switches to the result view.
  final OrderResult? result;

  /// True when the server said the segment is switched off: the ticket closes
  /// itself with no error toast.
  final bool segmentGone;

  /// The idempotency key for this user action. Created when the ticket opens
  /// and after every input change; reused for a retry after a timeout.
  final String clientOrderId;

  /// True while a cancel of the pending result order is in flight.
  final bool isCancelling;

  /// Constructs an [OrderTicketState].
  const OrderTicketState({
    required this.side,
    required this.quantityText,
    required this.orderType,
    required this.limitPriceText,
    required this.clientOrderId,
    this.preview,
    this.isPreviewLoading = false,
    this.previewError,
    this.isSubmitting = false,
    this.submitError,
    this.result,
    this.segmentGone = false,
    this.isCancelling = false,
  });

  /// The quantity as a number, or `null` when the text is not a whole number
  /// of at least 1.
  int? get quantity {
    final value = int.tryParse(quantityText.trim());
    return value != null && value >= 1 ? value : null;
  }

  /// The limit price when it matches the server's format
  /// (`^\d{1,10}(\.\d{1,4})?$`, PHASE_2 §9) and is above zero, else `null`.
  String? get limitPrice {
    final text = limitPriceText.trim();
    final valid = RegExp(r'^\d{1,10}(\.\d{1,4})?$').hasMatch(text);
    return valid && (double.tryParse(text) ?? 0) > 0 ? text : null;
  }

  /// True when the inputs are complete enough to ask the server about.
  bool get inputsValid =>
      quantity != null && (orderType == OrderType.market || limitPrice != null);

  /// True when Confirm may be tapped: valid inputs, a good and up-to-date
  /// preview, and nothing already in flight.
  bool get canSubmit =>
      inputsValid &&
      !isSubmitting &&
      !isPreviewLoading &&
      (preview?.ok ?? false) &&
      result == null;

  /// Returns a copy with the given fields replaced. The `clear*` switches
  /// exist because passing `null` to a nullable argument means "keep".
  OrderTicketState copyWith({
    OrderSide? side,
    String? quantityText,
    OrderType? orderType,
    String? limitPriceText,
    String? clientOrderId,
    OrderPreview? preview,
    bool clearPreview = false,
    bool? isPreviewLoading,
    String? previewError,
    bool clearPreviewError = false,
    bool? isSubmitting,
    String? submitError,
    bool clearSubmitError = false,
    OrderResult? result,
    bool? segmentGone,
    bool? isCancelling,
  }) {
    return OrderTicketState(
      side: side ?? this.side,
      quantityText: quantityText ?? this.quantityText,
      orderType: orderType ?? this.orderType,
      limitPriceText: limitPriceText ?? this.limitPriceText,
      clientOrderId: clientOrderId ?? this.clientOrderId,
      preview: clearPreview ? null : (preview ?? this.preview),
      isPreviewLoading: isPreviewLoading ?? this.isPreviewLoading,
      previewError:
          clearPreviewError ? null : (previewError ?? this.previewError),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitError: clearSubmitError ? null : (submitError ?? this.submitError),
      result: result ?? this.result,
      segmentGone: segmentGone ?? this.segmentGone,
      isCancelling: isCancelling ?? this.isCancelling,
    );
  }
}

/// Runs the order ticket: previews the cost as the user types, places the
/// order exactly once per action, and turns every server refusal into a
/// readable message.
///
/// Key rules from docs/paper-trading/PHASE_2 §7:
///  - the device never computes price, charges or P&L — it only shows the
///    server's preview and result;
///  - one `client_order_id` per user action; a timeout is retried with the
///    SAME id so it cannot create a second order;
///  - Confirm is disabled until the server answers.
class OrderTicketNotifier extends StateNotifier<OrderTicketState> {
  final Ref _ref;
  final Instrument _instrument;
  Timer? _debounce;

  /// Counts preview requests so a slow, old answer can never overwrite a newer
  /// one.
  int _previewSequence = 0;

  /// Constructs the ticket for [instrument], starting on [side].
  OrderTicketNotifier(this._ref, this._instrument, OrderSide side)
      : super(OrderTicketState(
          side: side,
          quantityText: '1',
          orderType: OrderType.market,
          limitPriceText:
              _instrument.price > 0 ? _instrument.price.toStringAsFixed(2) : '',
          clientOrderId: newClientOrderId(),
        )) {
    _schedulePreview(immediate: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// True for a futures contract: its order size is counted in LOTS (one lot =
  /// `lotSize` units), so the quantity box means lots and the request sends
  /// `lots`. Equity stays in shares.
  bool get inLots => _instrument.segment == MarketSegment.futures;

  /// Moves the quantity by [delta] (the lots stepper). Never goes below 1.
  void stepQuantity(int delta) {
    final next = (state.quantity ?? 0) + delta;
    setQuantity('${next < 1 ? 1 : next}');
  }

  /// Switches between buy and sell.
  void setSide(OrderSide side) => _changeInput(state.copyWith(side: side));

  /// Updates the quantity text.
  void setQuantity(String text) =>
      _changeInput(state.copyWith(quantityText: text));

  /// Switches between market and limit.
  void setOrderType(OrderType type) =>
      _changeInput(state.copyWith(orderType: type));

  /// Updates the limit price text.
  void setLimitPrice(String text) =>
      _changeInput(state.copyWith(limitPriceText: text));

  /// Moves the limit price one tick up (+1) or down (-1), using the
  /// instrument's `tick_size`. Does nothing without a valid price or tick.
  void stepLimitPrice(int direction) {
    final tick = double.tryParse(_instrument.tickSize ?? '');
    final current = double.tryParse(state.limitPriceText.trim());
    if (tick == null || tick <= 0 || current == null) return;
    final next = current + direction * tick;
    if (next <= 0) return;
    setLimitPrice(next.toStringAsFixed(2));
  }

  /// Any input change is a NEW user action: it gets a fresh idempotency key,
  /// clears the old error, and asks for a fresh preview.
  void _changeInput(OrderTicketState next) {
    state = next.copyWith(
      clientOrderId: newClientOrderId(),
      clearSubmitError: true,
    );
    _schedulePreview();
  }

  /// Asks for a preview after the typing pause (or straight away on open).
  /// With incomplete inputs the old preview is dropped instead.
  void _schedulePreview({bool immediate = false}) {
    _debounce?.cancel();
    if (!state.inputsValid) {
      _previewSequence++;
      state = state.copyWith(
        clearPreview: true,
        clearPreviewError: true,
        isPreviewLoading: false,
      );
      return;
    }
    state = state.copyWith(isPreviewLoading: true, clearPreviewError: true);
    _debounce = Timer(
      immediate ? Duration.zero : orderPreviewDebounce,
      _runPreview,
    );
  }

  /// Calls `POST /orders/preview` and stores the answer, ignoring it if the
  /// user has changed something since.
  Future<void> _runPreview() async {
    final token = _ref.read(authProvider).token;
    final quantity = state.quantity;
    if (token == null || quantity == null) return;

    final sequence = ++_previewSequence;
    try {
      final preview =
          await _ref.read(paperTradingRepositoryProvider).previewOrder(
                token: token,
                instrumentId: _instrument.id!,
                side: state.side,
                quantity: quantity,
                orderType: state.orderType,
                limitPrice: state.limitPrice,
                inLots: inLots,
              );
      if (!mounted || sequence != _previewSequence) return;
      state = state.copyWith(preview: preview, isPreviewLoading: false);
    } on ApiException catch (e) {
      if (!mounted || sequence != _previewSequence) return;
      await _handleApiError(e, forPreview: true);
    } catch (_) {
      if (!mounted || sequence != _previewSequence) return;
      state = state.copyWith(
        isPreviewLoading: false,
        previewError: 'Could not reach the server. Check your connection.',
      );
    }
  }

  /// Places the order. Safe against double taps (ignored while a request is in
  /// flight) and against retries (the same `client_order_id` is reused until
  /// an input changes).
  Future<void> submit() async {
    if (!state.canSubmit) return;
    final token = _ref.read(authProvider).token;
    final quantity = state.quantity;
    if (token == null || quantity == null) return;

    state = state.copyWith(isSubmitting: true, clearSubmitError: true);
    try {
      final result = await _ref.read(paperTradingRepositoryProvider).placeOrder(
            token: token,
            instrumentId: _instrument.id!,
            side: state.side,
            quantity: quantity,
            orderType: state.orderType,
            limitPrice: state.limitPrice,
            clientOrderId: state.clientOrderId,
            inLots: inLots,
          );
      if (!mounted) return;
      // The header shows the new spendable money straight away.
      _ref.read(paperWalletProvider.notifier).applyBalances(result.wallet);
      _refreshLists();
      state = state.copyWith(isSubmitting: false, result: result);
    } on ApiException catch (e) {
      if (!mounted) return;
      await _handleApiError(e, forPreview: false);
    } catch (_) {
      if (!mounted) return;
      // The request may or may not have reached the server. Keep the SAME
      // clientOrderId so tapping Confirm again cannot place a second order.
      state = state.copyWith(
        isSubmitting: false,
        submitError: 'Could not confirm the order. Check your connection and '
            'tap Confirm again — you will not be charged twice.',
      );
    }
  }

  /// Re-reads the wallet quietly and asks every open list (orders, positions,
  /// trades, holdings, ledger) to reload in place after a trade or cancel.
  ///
  /// A list that is not open does nothing and loads fresh data the next time
  /// it is shown.
  void _refreshLists() {
    _ref.read(paperWalletProvider.notifier).load(silent: true);
    // Every open list reloads in place (no spinner flash).
    requestPaperTradingRefresh(_ref);
  }

  /// Cancels the pending limit order shown in the result view
  /// (`DELETE /orders/{id}`), releasing the held money.
  Future<void> cancelPending() async {
    final current = state.result;
    final token = _ref.read(authProvider).token;
    if (current == null || !current.order.isPending || token == null) return;
    if (state.isCancelling) return;

    state = state.copyWith(isCancelling: true, clearSubmitError: true);
    try {
      final cancelled = await _ref
          .read(paperTradingRepositoryProvider)
          .cancelOrder(token: token, orderId: current.order.id);
      if (!mounted) return;
      _ref.read(paperWalletProvider.notifier).applyBalances(cancelled.wallet);
      _refreshLists();
      state = state.copyWith(isCancelling: false, result: cancelled);
    } on ApiException catch (e) {
      if (!mounted) return;
      final rejection = OrderRejection.fromException(e);
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      state = state.copyWith(
        isCancelling: false,
        submitError: e.statusCode == 404
            ? 'This order no longer exists.'
            : rejection.message,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        isCancelling: false,
        submitError: 'Could not reach the server. Check your connection.',
      );
    }
  }

  /// Turns an [ApiException] from preview or place into state.
  ///
  /// 401 logs out; 403 `segment_disabled` closes the ticket silently and
  /// refreshes the segments; a missing subscription refreshes the wallet (the
  /// gate then shows Subscribe); `limit_orders_disabled` hides Limit; 429 asks
  /// the user to slow down; everything else becomes a readable message.
  Future<void> _handleApiError(
    ApiException e, {
    required bool forPreview,
  }) async {
    if (e.statusCode == 401) {
      await _ref.read(authProvider.notifier).logout();
      return;
    }
    final rejection = OrderRejection.fromException(e);

    if (rejection.isSegmentDisabled) {
      state = state.copyWith(
        segmentGone: true,
        isSubmitting: false,
        isPreviewLoading: false,
      );
      _ref.read(segmentsProvider.notifier).load();
      return;
    }
    if (e.body['required'] == 'paper_trading_subscription') {
      state = state.copyWith(
        segmentGone: true,
        isSubmitting: false,
        isPreviewLoading: false,
      );
      _ref.read(paperWalletProvider.notifier).load();
      return;
    }
    if (rejection.isLimitDisabled) {
      _ref.read(orderAvailabilityProvider.notifier).update(
            (a) => a.copyWith(limitEnabled: false),
          );
      state = state.copyWith(
        orderType: OrderType.market,
        isSubmitting: false,
        submitError: rejection.message,
      );
      _schedulePreview();
      return;
    }

    final message = e.statusCode == 429
        ? 'Too many orders. Please wait '
            '${e.retryAfterSeconds ?? 60} seconds and try again.'
        : (rejection.reason.isEmpty && e.statusCode == 422
            ? (e.fieldErrors.values.firstOrNull?.firstOrNull ?? e.message)
            : OrderRejection.messageForReason(
                rejection.reason,
                // A plain invalid_price has no details; fall back to the
                // share's own tick size so the message is still useful.
                {
                  'tick_size': _instrument.tickSize,
                  // Lets "largest order" be shown in lots for a future.
                  if (inLots) 'instrument_lot_size': _instrument.lotSize,
                  ...rejection.extras,
                },
                rejection.serverMessage,
              ));
    state = forPreview
        ? state.copyWith(isPreviewLoading: false, previewError: message)
        : state.copyWith(isSubmitting: false, submitError: message);
  }
}

/// Provider for one order ticket. `autoDispose` so closing the sheet throws the
/// state away; the family key is the share and the side that was tapped.
final orderTicketProvider = StateNotifierProvider.autoDispose
    .family<OrderTicketNotifier, OrderTicketState, OrderTicketArgs>(
  (ref, args) => OrderTicketNotifier(ref, args.instrument, args.side),
);
