import '../models/instrument_model.dart';
import '../models/segment_status_model.dart';

/// Why Buy/Sell must be disabled for [instrument], or `null` when the user may
/// trade it (docs/paper-trading/PHASE_2 §6.2).
///
/// WHY one pure function: the detail screen, and later the watchlist and
/// positions screens, all need the same rule. Keeping it in one place (and
/// free of widgets) makes it easy to test and impossible for two screens to
/// disagree.
///
/// Order of checks matters — the first that applies is the reason shown:
/// no server record → not tradable/index → segment off → market closed →
/// prices paused/stale.
String? orderBlockReason(Instrument instrument, SegmentsInfo? segments) {
  // Mock futures/options/commodity rows have no server id: they cannot be
  // traded until their backend phase ships.
  if (instrument.id == null) return 'Trading opens soon';
  if (instrument.isIndex) return 'Indices cannot be traded';
  if (!instrument.isTradable) return 'This instrument cannot be traded';

  if (segments == null) return 'Checking market status…';
  final segment = segments.byKey(instrument.segment.name);
  if (segment == null || !segment.enabled) return 'Trading opens soon';

  if (!segment.isOpen) return closedReasonText(segment);
  if (segments.pricesPaused || instrument.isStale) return 'Prices paused';
  return null;
}

/// Plain-English text for a closed segment, built from the server's
/// `closed_reason` and opening time ("Market closed — opens 09:15").
String closedReasonText(SegmentStatus segment) {
  final opens = segment.openTime == null ? '' : ' — opens ${segment.openTime}';
  switch (segment.closedReason) {
    case 'weekend':
      return 'Market closed for the weekend';
    case 'holiday':
      return 'Market closed today (holiday)';
    case 'outside_hours':
      return 'Market closed$opens';
    default:
      return 'Market is closed';
  }
}
