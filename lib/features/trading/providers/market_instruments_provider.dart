import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../mock_data/commodities.dart';
import '../../../mock_data/equities.dart';
import '../../../mock_data/futures_contracts.dart';
import '../../../mock_data/options_contracts.dart';
import '../models/instrument_model.dart';

/// Read-only provider exposing the Equity segment's mock instrument list.
final equityInstrumentsProvider =
    Provider<List<Instrument>>((ref) => mockEquities);

/// Read-only provider exposing the Futures segment's mock instrument list.
final futuresInstrumentsProvider =
    Provider<List<Instrument>>((ref) => mockFuturesContracts);

/// Read-only provider exposing the Options segment's mock instrument list.
final optionsInstrumentsProvider =
    Provider<List<Instrument>>((ref) => mockOptionsContracts);

/// Read-only provider exposing the Commodity segment's mock instrument list.
final commodityInstrumentsProvider =
    Provider<List<Instrument>>((ref) => mockCommodities);

/// Derived provider combining every segment's instruments into one list.
///
/// Used by the Watchlist tab to resolve full [Instrument] objects for the
/// symbols currently starred in `watchlistProvider`, since the watchlist
/// itself only stores symbols, not full instrument data.
final allInstrumentsProvider = Provider<List<Instrument>>((ref) {
  return [
    ...ref.watch(equityInstrumentsProvider),
    ...ref.watch(futuresInstrumentsProvider),
    ...ref.watch(optionsInstrumentsProvider),
    ...ref.watch(commodityInstrumentsProvider),
  ];
});
