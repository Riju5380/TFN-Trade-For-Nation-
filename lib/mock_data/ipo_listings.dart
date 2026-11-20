import '../features/trading/models/ipo_model.dart';

/// Phase 1 mock data listing dummy IPOs across every status.
///
/// Used by [IpoScreen] to display a dummy IPO list prior to Phase 5 backend
/// API integration (REQUIREMENTS.md §2a).
const List<IpoListing> mockIpoListings = [
  IpoListing(
    companyName: 'Northgate Renewables Ltd.',
    priceBandMin: 210.0,
    priceBandMax: 225.0,
    lotSize: 60,
    openDate: '12 Aug 2026',
    closeDate: '14 Aug 2026',
    listingDate: '19 Aug 2026',
    status: IpoStatus.open,
  ),
  IpoListing(
    companyName: 'Bluewave Logistics Ltd.',
    priceBandMin: 88.0,
    priceBandMax: 92.0,
    lotSize: 150,
    openDate: '25 Aug 2026',
    closeDate: '27 Aug 2026',
    listingDate: '1 Sep 2026',
    status: IpoStatus.upcoming,
  ),
  IpoListing(
    companyName: 'Sundari Textiles Ltd.',
    priceBandMin: 340.0,
    priceBandMax: 356.0,
    lotSize: 40,
    openDate: '2 Sep 2026',
    closeDate: '4 Sep 2026',
    listingDate: '9 Sep 2026',
    status: IpoStatus.upcoming,
  ),
  IpoListing(
    companyName: 'Veltrix Semiconductors Ltd.',
    priceBandMin: 610.0,
    priceBandMax: 640.0,
    lotSize: 23,
    openDate: '22 Jul 2026',
    closeDate: '24 Jul 2026',
    listingDate: '29 Jul 2026',
    status: IpoStatus.closed,
  ),
  IpoListing(
    companyName: 'Harborline Foods Ltd.',
    priceBandMin: 128.0,
    priceBandMax: 135.0,
    lotSize: 110,
    openDate: '8 Jul 2026',
    closeDate: '10 Jul 2026',
    listingDate: '15 Jul 2026',
    status: IpoStatus.listed,
  ),
];
