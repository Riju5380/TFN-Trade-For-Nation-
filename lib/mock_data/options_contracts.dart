import '../features/trading/models/instrument_model.dart';

/// Phase 1 mock data listing index options contracts (Call & Put).
///
/// Used by [OptionsScreen] to display dummy options watchlist data prior to
/// Phase 5 backend API integration. A full option-chain view (Call/Put
/// filter, strike ladder, expiry selector) is a separate REQUIREMENTS.md
/// Appendix A.6 feature for a later pass — this is a flat contract list for now.
const List<Instrument> mockOptionsContracts = [
  Instrument(
    symbol: 'NIFTY24DEC24000CE',
    name: 'Nifty 50 24000 Call — Dec Expiry',
    price: 186.45,
    changeAmount: 22.10,
    changePercent: 13.44,
    high: 198.90,
    low: 160.00,
    prevClose: 164.35,
    segment: MarketSegment.options,
  ),
  Instrument(
    symbol: 'NIFTY24DEC24000PE',
    name: 'Nifty 50 24000 Put — Dec Expiry',
    price: 142.10,
    changeAmount: -18.35,
    changePercent: -11.44,
    high: 164.00,
    low: 138.50,
    prevClose: 160.45,
    segment: MarketSegment.options,
  ),
  Instrument(
    symbol: 'BANKNIFTY24DEC48000CE',
    name: 'Bank Nifty 48000 Call — Dec Expiry',
    price: 312.75,
    changeAmount: 28.50,
    changePercent: 10.03,
    high: 330.00,
    low: 280.00,
    prevClose: 284.25,
    segment: MarketSegment.options,
  ),
  Instrument(
    symbol: 'BANKNIFTY24DEC48000PE',
    name: 'Bank Nifty 48000 Put — Dec Expiry',
    price: 268.90,
    changeAmount: -14.60,
    changePercent: -5.15,
    high: 292.00,
    low: 260.10,
    prevClose: 283.50,
    segment: MarketSegment.options,
  ),
  Instrument(
    symbol: 'RELIANCE24DEC3000CE',
    name: 'Reliance Industries 3000 Call — Dec Expiry',
    price: 45.60,
    changeAmount: 5.20,
    changePercent: 12.87,
    high: 48.90,
    low: 38.10,
    prevClose: 40.40,
    segment: MarketSegment.options,
  ),
];
