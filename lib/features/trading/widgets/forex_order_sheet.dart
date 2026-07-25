import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/instrument_model.dart';
import '../providers/order_entry_provider.dart';

/// Modal bottom sheet widget for entering Buy/Sell orders for a Forex pair.
///
/// Uses [orderEntryProvider] to manage form state (order type, product type,
/// GTT/AMO toggles, and conditional fields) in compliance with CONVENTIONS.md.
class ForexOrderSheet extends ConsumerStatefulWidget {
  /// Target currency pair instrument.
  final Instrument instrument;

  /// True if initialized for Buy, false for Sell.
  final bool initialIsBuy;

  /// Constructs a [ForexOrderSheet] widget.
  const ForexOrderSheet({
    super.key,
    required this.instrument,
    this.initialIsBuy = true,
  });

  @override
  ConsumerState<ForexOrderSheet> createState() => _ForexOrderSheetState();
}

class _ForexOrderSheetState extends ConsumerState<ForexOrderSheet> {
  final TextEditingController _quantityController = TextEditingController(text: '1');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(orderEntryProvider.notifier).initialize(widget.instrument, widget.initialIsBuy);
    });
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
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
    final theme = Theme.of(context);
    final primaryColor = state.isBuy ? Colors.green : Colors.red;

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
              // Header Row: Symbol & Current Price
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.instrument.symbol,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        widget.instrument.name,
                        style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                      ),
                    ],
                  ),
                  Text(
                    '₹${widget.instrument.price.toStringAsFixed(4)}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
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
                  ref.read(orderEntryProvider.notifier).setBuySell(selection.first);
                },
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return state.isBuy ? Colors.green : Colors.red;
                    }
                    return null;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return Colors.white;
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
                  const Text('Product: ', style: TextStyle(fontWeight: FontWeight.w600)),
                  ChoiceChip(
                    label: const Text('Intraday (MIS)'),
                    selected: state.productType == ProductType.intraday,
                    onSelected: (_) {
                      ref.read(orderEntryProvider.notifier).setProductType(ProductType.intraday);
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Delivery (CNC)'),
                    selected: state.productType == ProductType.delivery,
                    onSelected: (_) {
                      ref.read(orderEntryProvider.notifier).setProductType(ProductType.delivery);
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
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<OrderType>(
                    value: state.orderType,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(
                        value: OrderType.market,
                        child: Text('Market (Instant LTP)'),
                      ),
                      DropdownMenuItem(
                        value: OrderType.limit,
                        child: Text('Limit (Specified Price)'),
                      ),
                      DropdownMenuItem(
                        value: OrderType.slMarket,
                        child: Text('SL-Market (Stop-Loss Market)'),
                      ),
                      DropdownMenuItem(
                        value: OrderType.slLimit,
                        child: Text('SL-Limit (Stop-Loss Limit)'),
                      ),
                      DropdownMenuItem(
                        value: OrderType.coverOrder,
                        child: Text('Cover Order (CO)'),
                      ),
                      DropdownMenuItem(
                        value: OrderType.bracketOrder,
                        child: Text('Bracket Order (BO / Robo)'),
                      ),
                    ],
                    onChanged: (OrderType? newType) {
                      if (newType != null) {
                        ref.read(orderEntryProvider.notifier).setOrderType(newType);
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

              // Conditional Price Field (Limit, SL-Limit, Bracket)
              if (state.showPriceField) ...[
                TextFormField(
                  initialValue: widget.instrument.price.toStringAsFixed(4),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Limit Price (₹)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Conditional Trigger Price Field (SL-Market, SL-Limit, Cover)
              if (state.showTriggerPriceField) ...[
                TextFormField(
                  initialValue: widget.instrument.price.toStringAsFixed(4),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Trigger Price (₹)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Conditional Bracket Order Target & Stop-Loss Fields
              if (state.showBracketFields) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: (widget.instrument.price * (state.isBuy ? 1.02 : 0.98))
                            .toStringAsFixed(4),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Target Price (₹)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        initialValue: (widget.instrument.price * (state.isBuy ? 0.98 : 1.02))
                            .toStringAsFixed(4),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Stop Loss (₹)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              // Validity Checkboxes (GTT & AMO) in Wrap layout to prevent overflow
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: state.isGtt,
                        onChanged: (val) {
                          ref.read(orderEntryProvider.notifier).toggleGtt(val ?? false);
                        },
                      ),
                      const Text('GTT (Good Till Triggered)'),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: state.isAmo,
                        onChanged: (val) {
                          ref.read(orderEntryProvider.notifier).toggleAmo(val ?? false);
                        },
                      ),
                      const Text('AMO (After Market)'),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Place Order Button
              ElevatedButton(
                onPressed: () => _onPlaceOrderPressed(state),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'PLACE ${state.isBuy ? 'BUY' : 'SELL'} ORDER',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
