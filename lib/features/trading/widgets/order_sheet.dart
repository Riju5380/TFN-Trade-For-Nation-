import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/instrument_model.dart';
import '../providers/order_availability_provider.dart';
import '../providers/order_entry_provider.dart';

/// Modal bottom sheet widget for entering Buy/Sell orders for any instrument
/// (Equity, Futures, Options or Commodity — the order-type engine is shared
/// across all segments per REQUIREMENTS.md §2).
///
/// Uses [orderEntryProvider] to manage form state (order type, product type,
/// GTT toggle and conditional price fields) and [orderAvailabilityProvider]
/// to decide which order types / options the backend currently allows
/// (Market + Limit now; SL, SL-M and GTT only once Phase 6b is live).
class OrderSheet extends ConsumerStatefulWidget {
  /// Target instrument being traded.
  final Instrument instrument;

  /// True if initialized for Buy, false for Sell.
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
  final TextEditingController _quantityController =
      TextEditingController(text: '1');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(orderEntryProvider.notifier)
          .initialize(widget.instrument, widget.initialIsBuy);
    });
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  /// Builds the Order Type dropdown entries the backend currently allows.
  ///
  /// Market is always there; Limit is there unless the server switched it off;
  /// SL and SL-M appear only when [OrderAvailability.stopOrdersEnabled] is
  /// true (Phase 6b). Building the list from the provider keeps the "what is
  /// allowed" rule in one place instead of scattered `if`s in the layout.
  List<DropdownMenuItem<OrderType>> _orderTypeItems(
      OrderAvailability availability) {
    return [
      const DropdownMenuItem(
        value: OrderType.market,
        child: Text('Market (Instant LTP)'),
      ),
      if (availability.limitEnabled)
        const DropdownMenuItem(
          value: OrderType.limit,
          child: Text('Limit (Specified Price)'),
        ),
      if (availability.stopOrdersEnabled) ...const [
        DropdownMenuItem(
          value: OrderType.slLimit,
          child: Text('SL (Stop-Limit)'),
        ),
        DropdownMenuItem(
          value: OrderType.slMarket,
          child: Text('SL-M (Stop-Market)'),
        ),
      ],
    ];
  }

  /// Handles "Place Order" button tap.
  ///
  /// PHASE 1 NOTE: Order placement is simulated for UI preview. Real order
  /// execution engine and virtual wallet balance deduction will be implemented in Phase 5.
  void _onPlaceOrderPressed(OrderEntryState state) {
    final String actionText = state.isBuy ? 'BUY' : 'SELL';
    final String orderTypeName = state.orderType.name.toUpperCase();
    final String message =
        'Order Summary:\n$actionText ${state.quantity} lot(s) of ${widget.instrument.symbol}\nType: $orderTypeName | Product: ${state.productType.name.toUpperCase()}';

    Navigator.pop(context); // Close bottom sheet

    showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('$actionText Order Placed (Demo)'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(orderEntryProvider);
    final availability = ref.watch(orderAvailabilityProvider);
    final orderTypeItems = _orderTypeItems(availability);
    // If the selected type was just hidden (e.g. the server switched Limit
    // off), show Market instead — a DropdownButton must hold a value that is
    // in its list.
    final selectedType = orderTypeItems.any((i) => i.value == state.orderType)
        ? state.orderType
        : OrderType.market;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final primaryColor = state.isBuy ? colorScheme.primary : colorScheme.error;
    final onPrimaryColor =
        state.isBuy ? colorScheme.onPrimary : colorScheme.onError;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Header Row: Symbol & Current Price
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.instrument.symbol,
                          style: theme.textTheme.titleMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ]),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          widget.instrument.name,
                          style: theme.textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '₹${widget.instrument.price.toStringAsFixed(2)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Buy / Sell Toggle Segmented Buttons
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment<bool>(
                    value: true,
                    label: Text('BUY'),
                    icon: Icon(Icons.arrow_upward),
                  ),
                  ButtonSegment<bool>(
                    value: false,
                    label: Text('SELL'),
                    icon: Icon(Icons.arrow_downward),
                  ),
                ],
                selected: {state.isBuy},
                onSelectionChanged: (Set<bool> selection) {
                  ref
                      .read(orderEntryProvider.notifier)
                      .setBuySell(selection.first);
                },
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return state.isBuy
                          ? colorScheme.primary
                          : colorScheme.error;
                    }
                    return null;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return state.isBuy
                          ? colorScheme.onPrimary
                          : colorScheme.onError;
                    }
                    return null;
                  }),
                ),
              ),
              const SizedBox(height: 16),

              // Product Type (Intraday vs Delivery)
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text('Product: ', style: theme.textTheme.labelLarge),
                  ChoiceChip(
                    label: const Text('Intraday (MIS)'),
                    selected: state.productType == ProductType.intraday,
                    onSelected: (_) {
                      ref
                          .read(orderEntryProvider.notifier)
                          .setProductType(ProductType.intraday);
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Delivery (CNC)'),
                    selected: state.productType == ProductType.delivery,
                    onSelected: (_) {
                      ref
                          .read(orderEntryProvider.notifier)
                          .setProductType(ProductType.delivery);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Order Type Dropdown Selector
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Order Type',
                  border: OutlineInputBorder(),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<OrderType>(
                    value: selectedType,
                    isExpanded: true,
                    items: orderTypeItems,
                    onChanged: (OrderType? newType) {
                      if (newType != null) {
                        ref
                            .read(orderEntryProvider.notifier)
                            .setOrderType(newType);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Quantity / Lot Size Input
              TextField(
                controller: _quantityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Lot Size / Quantity',
                  hintText: 'Enter lots (e.g. 1)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (val) {
                  final intQty = int.tryParse(val) ?? 1;
                  ref.read(orderEntryProvider.notifier).setQuantity(intQty);
                },
              ),
              const SizedBox(height: 12),

              // Conditional Price Field (Limit, SL)
              if (state.showPriceField) ...[
                TextFormField(
                  initialValue: widget.instrument.price.toStringAsFixed(2),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Limit Price (₹)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Conditional Trigger Price Field (SL, SL-M)
              if (state.showTriggerPriceField) ...[
                TextFormField(
                  initialValue: widget.instrument.price.toStringAsFixed(2),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Trigger Price (₹)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // GTT validity — hidden until the backend's Phase 6b is live and
              // switched on (orderAvailabilityProvider.gttEnabled).
              if (availability.gttEnabled) ...[
                Row(
                  children: [
                    Checkbox(
                      value: state.isGtt,
                      onChanged: (val) {
                        ref
                            .read(orderEntryProvider.notifier)
                            .toggleGtt(val ?? false);
                      },
                    ),
                    Text('GTT (valid up to 30 days)',
                        style: theme.textTheme.bodyMedium),
                  ],
                ),
                const SizedBox(height: 16),
              ],

              // Place Order Button
              ElevatedButton(
                onPressed: () => _onPlaceOrderPressed(state),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: primaryColor,
                  foregroundColor: onPrimaryColor,
                ),
                child: Text('PLACE ${state.isBuy ? 'BUY' : 'SELL'} ORDER'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
