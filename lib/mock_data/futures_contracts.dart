import '../features/trading/models/instrument_model.dart';

/// Phase 1 mock data listing index & stock futures contracts.
///
/// Used by [FuturesScreen] to display dummy futures watchlist data prior to
/// Phase 5 backend API integration.
const List<Instrument> mockFuturesContracts = [
  Instrument(
    symbol: 'NIFTY24DECFUT',
    name: 'Nifty 50 Futures — Dec Expiry',
    price: 24186.50,
    changeAmount: 112.30,
    changePercent: 0.47,
    high: 24240.00,
    low: 24050.75,
    prevClose: 24074.20,
    segment: MarketSegment.futures,
  ),
  Instrument(
    symbol: 'BANKNIFTY24DECFUT',
    name: 'Bank Nifty Futures — Dec Expiry',
    price: 51420.75,
    changeAmount: -184.40,
    changePercent: -0.36,
    high: 51720.00,
    low: 51380.10,
    prevClose: 51605.15,
    segment: MarketSegment.futures,
  ),
  Instrument(
    symbol: 'RELIANCE24DECFUT',
    name: 'Reliance Industries Futures — Dec Expiry',
    price: 2938.20,
    changeAmount: 24.60,
    changePercent: 0.84,
    high: 2951.00,
    low: 2905.50,
    prevClose: 2913.60,
    segment: MarketSegment.futures,
  ),
  Instrument(
    symbol: 'SBIN24DECFUT',
    name: 'State Bank of India Futures — Dec Expiry',
    price: 812.35,
    changeAmount: -6.15,
    changePercent: -0.75,
    high: 821.00,
    low: 808.40,
    prevClose: 818.50,
    segment: MarketSegment.futures,
  ),
  Instrument(
    symbol: 'TCS24DECFUT',
    name: 'Tata Consultancy Services Futures — Dec Expiry',
    price: 4152.80,
    changeAmount: 18.90,
    changePercent: 0.46,
    high: 4168.00,
    low: 4110.25,
    prevClose: 4133.90,
    segment: MarketSegment.futures,
  ),
];
