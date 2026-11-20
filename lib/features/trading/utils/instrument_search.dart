import '../models/instrument_model.dart';

/// Filters [instruments] to those whose symbol or name contains [query]
/// (case-insensitive). Returns [instruments] unchanged when [query] is empty.
///
/// Shared by the Watchlist/Futures/Options/Commodity tabs so each one
/// filters against the Market tab's shared search bar the same way.
List<Instrument> filterInstrumentsBySearch(
    List<Instrument> instruments, String query) {
  if (query.trim().isEmpty) return instruments;

  final lowerQuery = query.toLowerCase();
  return instruments
      .where(
        (instrument) =>
            instrument.symbol.toLowerCase().contains(lowerQuery) ||
            instrument.name.toLowerCase().contains(lowerQuery),
      )
      .toList();
}
