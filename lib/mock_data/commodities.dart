import '../features/trading/models/instrument_model.dart';

/// Phase 1 mock data listing MCX commodity contracts.
///
/// Used by [CommodityScreen] to display dummy commodity watchlist data prior
/// to Phase 5 backend API integration.
const List<Instrument> mockCommodities = [
  Instrument(
    symbol: 'GOLD24DECFUT',
    name: 'Gold Futures (10g) — Dec Expiry',
    price: 78450.00,
    changeAmount: 320.00,
    changePercent: 0.41,
    high: 78620.00,
    low: 78050.00,
    prevClose: 78130.00,
    segment: MarketSegment.commodity,
  ),
  Instrument(
    symbol: 'SILVER24DECFUT',
    name: 'Silver Futures (30kg) — Dec Expiry',
    price: 92340.00,
    changeAmount: -540.00,
    changePercent: -0.58,
    high: 93200.00,
    low: 92100.00,
    prevClose: 92880.00,
    segment: MarketSegment.commodity,
  ),
  Instrument(
    symbol: 'CRUDEOIL24DECFUT',
    name: 'Crude Oil Futures (100 bbl) — Dec Expiry',
    price: 6215.00,
    changeAmount: 48.00,
    changePercent: 0.78,
    high: 6248.00,
    low: 6142.00,
    prevClose: 6167.00,
    segment: MarketSegment.commodity,
  ),
  Instrument(
    symbol: 'NATURALGAS24DECFUT',
    name: 'Natural Gas Futures (1250 mmBtu) — Dec Expiry',
    price: 244.30,
    changeAmount: -6.10,
    changePercent: -2.44,
    high: 251.90,
    low: 242.00,
    prevClose: 250.40,
    segment: MarketSegment.commodity,
  ),
  Instrument(
    symbol: 'COPPER24DECFUT',
    name: 'Copper Futures (2500kg) — Dec Expiry',
    price: 812.40,
    changeAmount: 9.80,
    changePercent: 1.22,
    high: 816.00,
    low: 800.10,
    prevClose: 802.60,
    segment: MarketSegment.commodity,
  ),
];
