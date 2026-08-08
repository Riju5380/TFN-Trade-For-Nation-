/// Phase 1 mock data for the News tab.
///
/// Contains dummy financial and stock market news articles across video,
/// image, and description-only formats with topic categories.
library;

import '../features/news/models/news_model.dart';

/// Dummy list of news items used for Phase 1 UI presentation.
final List<News> mockNewsItems = [
  News(
    id: 'news_1',
    title: 'RBI Keeps Repo Rate Unchanged at 6.5%: What It Means for Traders',
    type: NewsType.video,
    category: 'RBI Policy',
    thumbnailUrl: 'https://picsum.photos/seed/news_1/400/225',
    description:
        'The Reserve Bank of India (RBI) Monetary Policy Committee has decided to keep the benchmark repo rate unchanged at 6.5% for the seventh consecutive time. Governor Shaktikanta Das highlighted that food price inflation remains a key risk to headline inflation. Financial analysts suggest equity markets may maintain range-bound movement in the near term while banking stocks show resilient momentum.',
    publishedDate: DateTime.now().subtract(const Duration(hours: 2)),
  ),
  News(
    id: 'news_2',
    title: 'Nifty 50 Hits New Record High Driven by IT and Banking Rally',
    type: NewsType.image,
    category: 'Stock Market',
    thumbnailUrl: 'https://picsum.photos/seed/news_2/400/225',
    description:
        'Benchmark indices scaled fresh historic highs today as heavyweights in the IT and Banking sectors witnessed aggressive buying by Foreign Institutional Investors (FIIs). The Nifty 50 breached the crucial resistance level of 24,500 during early trade, backed by strong quarterly earnings reports from leading tech companies.',
    publishedDate: DateTime.now().subtract(const Duration(hours: 5)),
  ),
  News(
    id: 'news_3',
    title: 'Market Alert: SEBI Revises F&O Expiry Rules for Index Derivatives',
    type: NewsType.description,
    category: 'Regulatory',
    description:
        'The Securities and Exchange Board of India (SEBI) has released a new circular outlining revised regulations for Futures & Options (F&O) contract expirations. Key changes include mandatory minimum contract sizing, standardized weekly options expiration schedules, and heightened margin rules for intraday positions aimed at protecting retail market participants.',
    publishedDate: DateTime.now().subtract(const Duration(hours: 9)),
  ),
  News(
    id: 'news_4',
    title:
        'USD/INR Forex Outlook: Rupee Holds Firm Ahead of US Fed Rate Decision',
    type: NewsType.video,
    category: 'Forex',
    thumbnailUrl: 'https://picsum.photos/seed/news_4/400/225',
    description:
        'The Indian Rupee traded steadily against the US Dollar in morning forex sessions as currency traders awaited the upcoming US Federal Reserve interest rate decision. Market expectations lean towards a dovish stance, which could provide further strength to emerging market currencies in the coming weeks.',
    publishedDate: DateTime.now().subtract(const Duration(days: 1)),
  ),
  News(
    id: 'news_5',
    title: 'Crude Oil Prices Ease Below \$80 Per Barrel Amid Supply Growth',
    type: NewsType.image,
    category: 'Commodities',
    thumbnailUrl: 'https://picsum.photos/seed/news_5/400/225',
    description:
        'Brent Crude prices dipped below \$80 a barrel following reports of increasing crude oil inventory levels in global reserves and steady non-OPEC production output. Lower crude oil prices are expected to reduce input cost pressures for domestic paint, auto, and logistics companies.',
    publishedDate: DateTime.now().subtract(const Duration(days: 1, hours: 4)),
  ),
  News(
    id: 'news_6',
    title: 'Beginner Trader Tip: How to Manage Risk with Stop-Loss Orders',
    type: NewsType.video,
    category: 'Trading Education',
    thumbnailUrl: 'https://picsum.photos/seed/news_6/400/225',
    description:
        'Risk management is the single most important skill for long-term trading survival. In this module preview, we explore how setting strict Stop-Loss Limit orders protects virtual capital against unexpected market volatility and prevents emotionally driven trading decisions.',
    publishedDate: DateTime.now().subtract(const Duration(days: 2)),
  ),
  News(
    id: 'news_7',
    title: 'Gold Touches Multi-Week Highs as Haven Demand Rebounds',
    type: NewsType.image,
    category: 'Global Markets',
    thumbnailUrl: 'https://picsum.photos/seed/news_7/400/225',
    description:
        'Spot gold prices advanced past key resistance levels as global macroeconomic uncertainty bolstered safe-haven asset demand. Bullion traders are closely monitoring bond yield movements and central bank gold accumulation trends for potential breakouts.',
    publishedDate: DateTime.now().subtract(const Duration(days: 2, hours: 8)),
  ),
  News(
    id: 'news_8',
    title:
        'Quarterly Earnings Summary: Auto Sector Reports Robust Margin Growth',
    type: NewsType.description,
    category: 'Corporate Earnings',
    description:
        'Automobile manufacturers reported strong Q1 revenue growth supported by premium vehicle sales and lower raw material input costs. Electric vehicle (EV) segment sales also saw a 18% year-over-year increase, signaling sustained consumer interest in green mobility.',
    publishedDate: DateTime.now().subtract(const Duration(days: 3)),
  ),
];
