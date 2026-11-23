import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/instrument_model.dart';
import '../models/order_preview_model.dart';
import '../models/order_rejection.dart';
import '../models/paper_order_model.dart';
import '../providers/order_availability_provider.dart';
import '../providers/order_ticket_provider.dart';
import '../providers/price_store_provider.dart';
import '../utils/money_format.dart';
import 'order_result_view.dart';

/// The order ticket: a bottom sheet to buy or sell a share at market or limit
/// price (docs/paper-trading/PHASE_2 §6.3 and §6.4).
///
/// All logic lives in [orderTicketProvider]; this widget only draws its state.
/// As the user changes side, quantity, type or limit price, the provider asks
/// the server for a preview (cost, margin, balance after) — the app never works
/// those numbers out itself. Confirm stays disabled until the preview is good.
/// After the server accepts the order the sheet switches to [OrderResultView].
class OrderSheet extends ConsumerStatefulWidget {
  /// The share being traded. Must have a server `id`.
  final Instrument instrument;

  /// True if opened from Buy, false from Sell.
  final bool initialIsBuy;

  /// Constructs an [OrderSheet] widget.
  const OrderSheet({
    super.key,
    required this.instrument,
    this.initialIsBuy = true,
  });

  @override
  ConsumerState<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends ConsumerState<OrderSheet> {
  late final TextEditingController _quantityController;
  late final TextEditingController _limitController;

  /// The provider key: this share plus the side that was tapped.
  late final OrderTicketArgs _args = (
    instrument: widget.instrument,
    side: widget.initialIsBuy ? OrderSide.buy : OrderSide.sell,
  );

  @override
  void initState() {
    super.initState();
    final initial = ref.read(orderTicketProvider(_args));
    _quantityController = TextEditingController(text: initial.quantityText);
    _limitController = TextEditingController(text: initial.limitPriceText);
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  /// Moves the limit price a tick and mirrors it into the text box (the
  /// provider owns the value; the box needs to be told).
  void _stepLimit(int direction) {
    final notifier = ref.read(orderTicketProvider(_args).notifier);
    notifier.stepLimitPrice(direction);
    _limitController.text = ref.read(orderTicketProvider(_args)).limitPriceText;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(orderTicketProvider(_args));
    // The price shown at the top follows the live feed.
    final shown = widget.instrument.withLive(
      ref.watch(livePriceProvider(widget.instrument.id)),
    );
    final notifier = ref.read(orderTicketProvider(_args).notifier);
    final limitEnabled = ref.watch(orderAvailabilityProvider).limitEnabled;

    // The server switched the segment off (or the subscription lapsed): close
    // quietly — no error toast, the Market tab updates itself.
    ref.listen(orderTicketProvider(_args), (previous, next) {
      if (next.segmentGone && !(previous?.segmentGone ?? false)) {
        Navigator.of(context).maybePop();
      }
    });

    final result = state.result;
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: result != null
              ? OrderResultView(
                  result: result,
                  isCancelling: state.isCancelling,
                  error: state.submitError,
                  onCancel: notifier.cancelPending,
                  onDone: () => Navigator.of(context).maybePop(),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(instrument: shown, side: state.side),
                    const Divider(height: 24),
                    _SideToggle(
                      side: state.side,
                      onChanged: notifier.setSide,
                    ),
                    const SizedBox(height: 16),
                    if (limitEnabled) ...[
                      _TypeToggle(
                        type: state.orderType,
                        onChanged: notifier.setOrderType,
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Quantity (shares)',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: notifier.setQuantity,
                    ),
                    if (state.orderType == OrderType.limit) ...[
                      const SizedBox(height: 12),
                      _LimitPriceField(
                        controller: _limitController,
                        onChanged: notifier.setLimitPrice,
                        onStep: _stepLimit,
                      ),
                    ],
                    const SizedBox(height: 16),
                    _PreviewPanel(
                        state: state, tickSize: widget.instrument.tickSize),
                    if (state.submitError != null) ...[
                      const SizedBox(height: 12),
                      _ErrorText(state.submitError!),
                    ],
                    const SizedBox(height: 16),
                    _ConfirmButton(
                      side: state.side,
                      enabled: state.canSubmit,
                      isSubmitting: state.isSubmitting,
                      onPressed: notifier.submit,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Top of the ticket: grab handle, symbol, name and the last price.
class _Header extends StatelessWidget {
  final Instrument instrument;
  final OrderSide side;

  const _Header({required this.instrument, required this.side});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sideColor = side == OrderSide.buy
        ? theme.colorScheme.primary
        : theme.colorScheme.error;
    return Column(
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(instrument.symbol,
                      style: theme.textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis),
                  Text(instrument.name,
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              instrument.isStale ? '—' : formatMoney(instrument.price),
              style: theme.textTheme.titleMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                color: sideColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// BUY / SELL switch, coloured by side.
class _SideToggle extends StatelessWidget {
  final OrderSide side;
  final ValueChanged<OrderSide> onChanged;

  const _SideToggle({required this.side, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isBuy = side == OrderSide.buy;
    Color? paint(Set<WidgetState> states, Color buy, Color sell) =>
        states.contains(WidgetState.selected) ? (isBuy ? buy : sell) : null;
    return SegmentedButton<OrderSide>(
      segments: const [
        ButtonSegment(
            value: OrderSide.buy, label: Text('BUY'), icon: Icon(Icons.north)),
        ButtonSegment(
            value: OrderSide.sell,
            label: Text('SELL'),
            icon: Icon(Icons.south)),
      ],
      selected: {side},
      onSelectionChanged: (selection) => onChanged(selection.first),
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => paint(s, scheme.primary, scheme.error)),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => paint(s, scheme.onPrimary, scheme.onError)),
      ),
    );
  }
}

/// Market / Limit switch. Only built when limit orders are available.
class _TypeToggle extends StatelessWidget {
  final OrderType type;
  final ValueChanged<OrderType> onChanged;

  const _TypeToggle({required this.type, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<OrderType>(
      segments: const [
        ButtonSegment(value: OrderType.market, label: Text('Market')),
        ButtonSegment(value: OrderType.limit, label: Text('Limit')),
      ],
      selected: {type},
      onSelectionChanged: (selection) => onChanged(selection.first),
    );
  }
}

/// Limit price box with − / + buttons that move it one tick.
class _LimitPriceField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<int> onStep;

  const _LimitPriceField({
    required this.controller,
    required this.onChanged,
    required this.onStep,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
      ],
      decoration: InputDecoration(
        labelText: 'Limit price (₹)',
        border: const OutlineInputBorder(),
        prefixIcon: IconButton(
          icon: const Icon(Icons.remove),
          tooltip: 'Decrease price',
          onPressed: () => onStep(-1),
        ),
        suffixIcon: IconButton(
          icon: const Icon(Icons.add),
          tooltip: 'Increase price',
          onPressed: () => onStep(1),
        ),
      ),
      onChanged: onChanged,
    );
  }
}

/// The server's preview: figures, short-sale and held-money notes, or the
/// reason an order would be refused.
class _PreviewPanel extends StatelessWidget {
  final OrderTicketState state;

  /// The share's tick size, used to explain an invalid limit price (the
  /// server's preview refusal carries no extra details).
  final String? tickSize;

  const _PreviewPanel({required this.state, this.tickSize});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = state.preview;

    if (!state.inputsValid) {
      return Text(
        state.orderType == OrderType.limit
            ? 'Enter a quantity and a limit price.'
            : 'Enter a quantity of at least 1.',
        style: theme.textTheme.bodySmall
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      );
    }
    if (state.previewError != null) return _ErrorText(state.previewError!);
    if (preview == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(8),
          child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!preview.ok)
            _ErrorText(OrderRejection.messageForReason(
                preview.reason, {'tick_size': tickSize})),
          _row('Price', formatMoney(preview.priceUsed), theme),
          _row('Order value', formatMoney(preview.contractValue), theme),
          _row('Charges', formatMoney(preview.charges), theme),
          if (preview.willOpenShort)
            _row('Margin blocked', formatMoney(preview.marginRequired), theme),
          _row('Available now', formatMoney(preview.availableBalance), theme),
          _row('Available after', formatMoney(preview.availableAfter), theme),
          ..._notes(preview, theme),
          if (state.isPreviewLoading)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(minHeight: 2),
            ),
        ],
      ),
    );
  }

  /// The two explanatory notes from PHASE_2 §6.3.
  List<Widget> _notes(OrderPreview preview, ThemeData theme) {
    final style = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return [
      if (preview.ok && preview.willOpenShort)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'This sell opens a short position; margin '
            '${formatMoney(preview.marginRequired)} will be blocked.',
            style: style,
          ),
        ),
      if (preview.ok && state.orderType == OrderType.limit)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            '${formatMoney(preview.heldAmount)} will be held until the order '
            'fills or is cancelled.',
            style: style,
          ),
        ),
    ];
  }

  Widget _row(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// A short red message used for refusals and failures.
class _ErrorText extends StatelessWidget {
  final String message;

  const _ErrorText(this.message);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        message,
        style:
            theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
      ),
    );
  }
}

/// The Confirm button. A null `onPressed` is how Flutter disables a button, so
/// it stays dead until the preview is good and while a request is in flight —
/// which is what makes a double tap place only one order.
class _ConfirmButton extends StatelessWidget {
  final OrderSide side;
  final bool enabled;
  final bool isSubmitting;
  final VoidCallback onPressed;

  const _ConfirmButton({
    required this.side,
    required this.enabled,
    required this.isSubmitting,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isBuy = side == OrderSide.buy;
    return ElevatedButton(
      onPressed: enabled ? onPressed : null,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        backgroundColor: isBuy ? scheme.primary : scheme.error,
        foregroundColor: isBuy ? scheme.onPrimary : scheme.onError,
      ),
      child: isSubmitting
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text('CONFIRM ${isBuy ? 'BUY' : 'SELL'}'),
    );
  }
}
