import 'package:flutter/material.dart';
import '../models/ipo_model.dart';

/// Short badge label per [IpoStatus], shown on [IpoCard].
extension _IpoStatusLabel on IpoStatus {
  String get label {
    switch (this) {
      case IpoStatus.upcoming:
        return 'UPCOMING';
      case IpoStatus.open:
        return 'OPEN';
      case IpoStatus.closed:
        return 'CLOSED';
      case IpoStatus.listed:
        return 'LISTED';
    }
  }
}

/// Card showing one [IpoListing]'s company name, status, price band, lot
/// size, and key dates, with an "Apply" button enabled only while the IPO's
/// application window is open (REQUIREMENTS.md §2a).
class IpoCard extends StatelessWidget {
  /// The IPO listing this card represents.
  final IpoListing ipo;

  /// Called when the user taps "Apply" — only enabled while [ipo]'s status
  /// is [IpoStatus.open].
  final VoidCallback onApply;

  /// Constructs an [IpoCard] widget.
  const IpoCard({
    super.key,
    required this.ipo,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final statusColor = switch (ipo.status) {
      IpoStatus.upcoming => colorScheme.secondary,
      IpoStatus.open => colorScheme.primary,
      IpoStatus.closed => colorScheme.onSurfaceVariant,
      IpoStatus.listed => colorScheme.tertiary,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ipo.companyName,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  ipo.status.label,
                  style:
                      theme.textTheme.labelSmall?.copyWith(color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '₹${ipo.priceBandMin.toStringAsFixed(0)} – ₹${ipo.priceBandMax.toStringAsFixed(0)} · Lot size ${ipo.lotSize}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Open ${ipo.openDate}  ·  Close ${ipo.closeDate}  ·  Listing ${ipo.listingDate}',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: ipo.status == IpoStatus.open ? onApply : null,
              child: Text(_buttonLabel(ipo.status)),
            ),
          ),
        ],
      ),
    );
  }

  /// Button label reflecting why "Apply" is, or isn't, available yet.
  String _buttonLabel(IpoStatus status) {
    switch (status) {
      case IpoStatus.upcoming:
        return 'Opens ${ipo.openDate}';
      case IpoStatus.open:
        return 'Apply';
      case IpoStatus.closed:
        return 'Application Closed';
      case IpoStatus.listed:
        return 'Listed';
    }
  }
}
