/// Status of an IPO's application window, per REQUIREMENTS.md §2a.
enum IpoStatus {
  /// Not yet open for applications.
  upcoming,

  /// Currently accepting applications.
  open,

  /// Application window has closed, not yet listed.
  closed,

  /// Shares have been allotted and are now listed/tradable.
  listed,
}

/// Data model representing one IPO listing.
///
/// IPOs don't fit the [Instrument] model (no live price/change — they're
/// display-only until listed) and don't use the shared Buy/Sell order
/// engine, so they get their own model and "Apply" flow (REQUIREMENTS.md
/// §2a). The open questions there (wallet source, allotment simulation,
/// data source, post-listing behavior) are unresolved, so this model only
/// carries what's needed for the dummy list + Apply UI.
class IpoListing {
  /// Company / issuer name.
  final String companyName;

  /// Minimum price in the price band (₹ per share).
  final double priceBandMin;

  /// Maximum price in the price band (₹ per share).
  final double priceBandMax;

  /// Number of shares per lot.
  final int lotSize;

  /// Display date the application window opens.
  final String openDate;

  /// Display date the application window closes.
  final String closeDate;

  /// Display date shares are listed/tradable.
  final String listingDate;

  /// Current status of this IPO.
  final IpoStatus status;

  /// Constructs an [IpoListing] instance.
  const IpoListing({
    required this.companyName,
    required this.priceBandMin,
    required this.priceBandMax,
    required this.lotSize,
    required this.openDate,
    required this.closeDate,
    required this.listingDate,
    required this.status,
  });
}
