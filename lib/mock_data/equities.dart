import '../features/trading/models/instrument_model.dart';

/// Mock data listing a few large-cap NSE shares for the Equity tab.
///
/// Used by [EquityScreen] until the real instruments API
/// (`GET /paper-trading/instruments?segment=equity`) is wired in. Prices are
/// made up — they only exist so the screen has something to show.
const List<Instrument> mockEquities = [
  Instrument(
    symbol: 'RELIANCE',
    name: 'Reliance Industries',
    price: 2874.30,
    changeAmount: 12.10,
    changePercent: 0.42,
    high: 2880.50,
    low: 2858.10,
    prevClose: 2862.20,
    segment: MarketSegment.equity,
  ),
  Instrument(
    symbol: 'TCS',
    name: 'Tata Consultancy Services',
    price: 4100.00,
    changeAmount: 10.00,
    changePercent: 0.24,
    high: 4112.40,
    low: 4081.15,
    prevClose: 4090.00,
    segment: MarketSegment.equity,
  ),
  Instrument(
    symbol: 'INFY',
    name: 'Infosys',
    price: 1822.65,
    changeAmount: -14.35,
    changePercent: -0.78,
    high: 1841.00,
    low: 1815.20,
    prevClose: 1837.00,
    segment: MarketSegment.equity,
  ),
  Instrument(
    symbol: 'HDFCBANK',
    name: 'HDFC Bank',
    price: 1688.90,
    changeAmount: 6.70,
    changePercent: 0.40,
    high: 1695.00,
    low: 1676.45,
    prevClose: 1682.20,
    segment: MarketSegment.equity,
  ),
  Instrument(
    symbol: 'SBIN',
    name: 'State Bank of India',
    price: 812.35,
    changeAmount: -6.15,
    changePercent: -0.75,
    high: 821.00,
    low: 809.90,
    prevClose: 818.50,
    segment: MarketSegment.equity,
  ),
];
