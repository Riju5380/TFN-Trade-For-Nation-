import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../mock_data/commodities.dart';
import '../../../mock_data/futures_contracts.dart';
import '../../../mock_data/options_contracts.dart';
import '../models/instrument_model.dart';

/// Read-only provider exposing the Futures segment's mock instrument list.
final futuresInstrumentsProvider =
    Provider<List<Instrument>>((ref) => mockFuturesContracts);

/// Read-only provider exposing the Options segment's mock instrument list.
final optionsInstrumentsProvider =
    Provider<List<Instrument>>((ref) => mockOptionsContracts);

/// Read-only provider exposing the Commodity segment's mock instrument list.
final commodityInstrumentsProvider =
    Provider<List<Instrument>>((ref) => mockCommodities);
