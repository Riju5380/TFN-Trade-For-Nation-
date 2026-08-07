import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sub-tab indices for the Market screen's swipeable selector, per
/// REQUIREMENTS.md §2b: Watchlist, Futures, Options, IPOs, Commodity.
class MarketTab {
  static const int watchlist = 0;
  static const int futures = 1;
  static const int options = 2;
  static const int ipos = 3;
  static const int commodity = 4;
}

/// Holds a pending request to switch the Market tab's active sub-tab from
/// outside the Market screen — e.g. Home's "IPOs" quick action jumping
/// straight to the IPOs sub-tab. `null` means no pending request.
///
/// The Market screen consumes and clears this back to `null` after
/// animating to the requested tab, so tapping the same quick action twice
/// in a row still triggers a fresh jump — a `StateProvider` only notifies
/// listeners when the value actually changes.
final marketTabRequestProvider = StateProvider<int?>((ref) => null);
