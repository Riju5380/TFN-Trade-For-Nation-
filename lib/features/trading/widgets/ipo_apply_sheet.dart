import 'package:flutter/material.dart';
import '../models/ipo_model.dart';

/// Modal bottom sheet for applying to an open IPO (REQUIREMENTS.md §2a).
///
/// Phase 1: lets the user pick a number of lots and shows a demo
/// confirmation dialog — no real wallet deduction or allotment logic yet,
/// since both are open questions pending client confirmation.
class IpoApplySheet extends StatefulWidget {
  /// The IPO being applied to.
  final IpoListing ipo;

  /// Constructs an [IpoApplySheet] widget.
  const IpoApplySheet({super.key, required this.ipo});

  @override
  State<IpoApplySheet> createState() => _IpoApplySheetState();
}

class _IpoApplySheetState extends State<IpoApplySheet> {
  int _lots = 1;

  /// Estimated application amount at the price band's upper bound.
  double get _estimatedAmount =>
      widget.ipo.priceBandMax * widget.ipo.lotSize * _lots;

  /// Increments the number of lots applied for.
  void _incrementLots() => setState(() => _lots++);

  /// Decrements the number of lots applied for, floored at 1.
  void _decrementLots() {
    if (_lots > 1) setState(() => _lots--);
  }

  /// Handles "Submit Application" — shows a demo confirmation dialog.
  ///
  /// PHASE 1 NOTE: application submission is simulated for UI preview. Real
  /// wallet deduction and allotment logic is Phase 5 work, pending the open
  /// questions in REQUIREMENTS.md §2a.
  void _onSubmit() {
    Navigator.pop(context);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Application Submitted (Demo)'),
        content: Text(
          'Applied for $_lots lot(s) (${_lots * widget.ipo.lotSize} shares) of '
          '${widget.ipo.companyName} at an estimated ₹${_estimatedAmount.toStringAsFixed(0)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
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
              Text(widget.ipo.companyName, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                '₹${widget.ipo.priceBandMin.toStringAsFixed(0)} – ₹${widget.ipo.priceBandMax.toStringAsFixed(0)} per share · Lot size ${widget.ipo.lotSize}',
                style: theme.textTheme.bodySmall,
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Lots', style: theme.textTheme.labelLarge),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: _decrementLots,
                      ),
                      Text('$_lots', style: theme.textTheme.titleMedium),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: _incrementLots,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Estimated amount: ₹${_estimatedAmount.toStringAsFixed(0)} '
                '(${_lots * widget.ipo.lotSize} shares at upper price band)',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _onSubmit,
                style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16)),
                child: const Text('SUBMIT APPLICATION'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
