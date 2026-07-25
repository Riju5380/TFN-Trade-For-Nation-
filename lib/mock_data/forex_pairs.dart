import '../features/trading/models/instrument_model.dart';

/// Phase 1 mock data listing major forex currency pairs.
///
/// Used by [ForexScreen] to display dummy currency watchlist data prior to
/// Phase 5 backend API integration.
const List<Instrument> mockForexPairs = [
  Instrument(
    symbol: 'USD/INR',
    name: 'US Dollar / Indian Rupee',
    price: 83.52,
    changeAmount: 0.18,
    changePercent: 0.22,
    high: 83.65,
    low: 83.40,
    prevClose: 83.34,
    segment: MarketSegment.forex,
  ),
  Instrument(
    symbol: 'EUR/USD',
    name: 'Euro / US Dollar',
    price: 1.0875,
    changeAmount: -0.0032,
    changePercent: -0.29,
    high: 1.0910,
    low: 1.0860,
    prevClose: 1.0907,
    segment: MarketSegment.forex,
  ),
  Instrument(
    symbol: 'GBP/USD',
    name: 'British Pound / US Dollar',
    price: 1.2940,
    changeAmount: 0.0045,
    changePercent: 0.35,
    high: 1.2965,
    low: 1.2890,
    prevClose: 1.2895,
    segment: MarketSegment.forex,
  ),
  Instrument(
    symbol: 'JPY/INR',
    name: 'Japanese Yen / Indian Rupee',
    price: 0.5340,
    changeAmount: -0.0025,
    changePercent: -0.47,
    high: 0.5380,
    low: 0.5320,
    prevClose: 0.5365,
    segment: MarketSegment.forex,
  ),
  Instrument(
    symbol: 'AUD/USD',
    name: 'Australian Dollar / US Dollar',
    price: 0.6685,
    changeAmount: 0.0015,
    changePercent: 0.22,
    high: 0.6710,
    low: 0.6660,
    prevClose: 0.6670,
    segment: MarketSegment.forex,
  ),
  Instrument(
    symbol: 'EUR/INR',
    name: 'Euro / Indian Rupee',
    price: 90.84,
    changeAmount: -0.12,
    changePercent: -0.13,
    high: 91.10,
    low: 90.70,
    prevClose: 90.96,
    segment: MarketSegment.forex,
  ),
];
