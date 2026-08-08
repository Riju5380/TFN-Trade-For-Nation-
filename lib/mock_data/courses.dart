/// Phase 1 mock data for the Courses tab.
///
/// Stands in for the real course catalog (fetched via the Laravel API once
/// Phase 3 logic is wired) until then — see REQUIREMENTS.md §6.
library;

import '../features/courses/models/course_model.dart';

/// Dummy list of courses used for Phase 1 UI presentation.
///
/// `course_1` starts pre-purchased with every module complete but its
/// certificate NOT yet admin-approved, so the Purchased Courses tab and the
/// certificate-pending state can both be demoed without extra setup.
final List<Course> mockCourses = [
  // The 3 courses below come from the client-provided "TRADE FOR NATION —
  // Professional Course Routine" syllabus: one course per semester, with
  // each semester's classes mapped to a module in order.
  const Course(
    id: 'course_5',
    title: 'Semester I – Foundation of Stock Market',
    instructor: 'TFN Faculty',
    category: 'Foundation',
    thumbnailUrl: 'https://picsum.photos/seed/course_5/400/225',
    price: 2999,
    rating: 4.7,
    reviewCount: 41,
    description:
        'The first semester of TFN\'s official course routine — price action '
        'trading basics, support & resistance, market structure, candlestick '
        'reading, chart patterns, and market indicators, building up to '
        'multi-parameter market prediction.',
    modules: [
      CourseModule(
          id: 'c5_m1',
          title:
              'Class 1: Overview of Stock Market — Price Action, Trading Mindset',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m2',
          title:
              'Class 2: Support & Resistance — Types, Reversal & Breakout Psychology',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m3',
          title:
              'Class 3: Market Structure — Trending & Ranging Market, Trend Lines',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m4',
          title: 'Class 4: Revision — Complete Recap',
          type: ModuleType.text),
      CourseModule(
          id: 'c5_m5',
          title:
              'Class 5: Candlestick Basics — Candle Information, Market Psychology',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m6',
          title: 'Class 6: Candlestick Patterns — Single & Double Patterns',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m7',
          title:
              'Class 7: Chart Patterns — Triple Candlestick & Continuation Patterns',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m8',
          title: 'Class 8: Reversal Patterns — Market Reversal Structures',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m9',
          title: 'Class 9: Revision — Full Practice',
          type: ModuleType.text),
      CourseModule(
          id: 'c5_m10',
          title: 'Class 10: Market Indicators — India VIX, PCR',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m11',
          title: 'Class 11: Pre-Market Analysis — Strategy Planning',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m12',
          title: 'Class 12: Options Analysis — Basics of Options Use',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m13',
          title: 'Class 13: Market Prediction — Multi-Parameter Analysis',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m14',
          title: 'Class 14: Market Activity — FII/DII, Global News',
          type: ModuleType.video),
      CourseModule(
          id: 'c5_m15',
          title: 'Class 15: Revision — Final Preparation of Market Prediction',
          type: ModuleType.text),
    ],
    exams: [
      CourseExam(
          id: 'c5_e1',
          title: 'Semester I Exam (Sunday only)',
          questionCount: 25),
    ],
    reviews: [],
  ),
  const Course(
    id: 'course_6',
    title: 'Semester II – Trading in Stocks with Proper Execution & Strategy',
    instructor: 'TFN Faculty',
    category: 'Strategy',
    thumbnailUrl: 'https://picsum.photos/seed/course_6/400/225',
    price: 2999,
    rating: 4.6,
    reviewCount: 27,
    description:
        'The second semester of TFN\'s official course routine — entry & buy '
        'side strategy, exit & sell side strategy (stop-loss, hedging), and '
        'stock analysis via financial ratios and fundamentals, applied '
        'through virtual trades.',
    modules: [
      CourseModule(
          id: 'c6_m1',
          title: 'Class 1: Entry Points — Support Buying',
          type: ModuleType.video),
      CourseModule(
          id: 'c6_m2',
          title:
              'Class 2: Breakout Strategy — Trend Following (50/200 MA), RSI Oversold',
          type: ModuleType.video),
      CourseModule(
          id: 'c6_m3',
          title: 'Class 3: Advanced Entry — Pullback & Deep Reversal',
          type: ModuleType.video),
      CourseModule(
          id: 'c6_m4',
          title: 'Class 4: Revision — Practical Examples',
          type: ModuleType.text),
      CourseModule(
          id: 'c6_m5',
          title:
              'Class 5: Exit Strategy — Take Profit, Stop Loss, Trailing SL, Risk Reward Ratio',
          type: ModuleType.video),
      CourseModule(
          id: 'c6_m6',
          title:
              'Class 6: Signals — Overbought, MA Crossover, Fundamental Shift',
          type: ModuleType.video),
      CourseModule(
          id: 'c6_m7',
          title: 'Class 7: Hedging Basics — Protective Calls & Puts',
          type: ModuleType.video),
      CourseModule(
          id: 'c6_m8',
          title: 'Class 8: Futures Hedging — Purpose & Cost',
          type: ModuleType.video),
      CourseModule(
          id: 'c6_m9',
          title: 'Class 9: Revision — Practice Session',
          type: ModuleType.text),
      CourseModule(
          id: 'c6_m10',
          title: 'Class 10: Stock Buying — Angles, Strategy, Slopes',
          type: ModuleType.video),
      CourseModule(
          id: 'c6_m11',
          title: 'Class 11: Trend Analysis — Drawing Trends',
          type: ModuleType.video),
      CourseModule(
          id: 'c6_m12',
          title: 'Class 12: Financial Ratios — EPS, P/E, P/B, D/E',
          type: ModuleType.document),
      CourseModule(
          id: 'c6_m13',
          title: 'Class 13: Fundamentals — ROE, ROCE, GDP, Inflation, Interest',
          type: ModuleType.document),
      CourseModule(
          id: 'c6_m14',
          title:
              'Class 14: Stock Selection — Watchlist, Indicators, S/R Trades, Swings',
          type: ModuleType.video),
      CourseModule(
          id: 'c6_m15',
          title: 'Class 15: Application — Virtual Trades, Hedging Stocks',
          type: ModuleType.video),
    ],
    exams: [
      CourseExam(
          id: 'c6_e1',
          title: 'Semester II Exam (Sunday only)',
          questionCount: 25),
    ],
    reviews: [],
  ),
  const Course(
    id: 'course_7',
    title: 'Semester III – Advanced Trading & Derivatives',
    instructor: 'TFN Faculty',
    category: 'Derivatives',
    thumbnailUrl: 'https://picsum.photos/seed/course_7/400/225',
    price: 3499,
    rating: 4.5,
    reviewCount: 18,
    description:
        'The third and final semester of TFN\'s official course routine — '
        'IPOs, Option Greeks, Futures & Options mechanics, hedging, DTR, '
        'portfolio diversification, and commodity market basics, leading up '
        'to the FI Programme practical implementation and final certification.',
    modules: [
      CourseModule(
          id: 'c7_m1', title: 'Class 1: IPO — Basics', type: ModuleType.video),
      CourseModule(
          id: 'c7_m2',
          title: 'Class 2: Option Greeks — Use in Buy/Sell',
          type: ModuleType.video),
      CourseModule(
          id: 'c7_m3',
          title: 'Class 3: Revision — Concept Clarity',
          type: ModuleType.text),
      CourseModule(
          id: 'c7_m4',
          title: 'Class 4: Futures & Options — Working Mechanism',
          type: ModuleType.video),
      CourseModule(
          id: 'c7_m5',
          title: 'Class 5: Options Trading — Entry, Exit, Scalping',
          type: ModuleType.video),
      CourseModule(
          id: 'c7_m6',
          title: 'Class 6: Revision — Practice',
          type: ModuleType.text),
      CourseModule(
          id: 'c7_m7',
          title: 'Class 7: Hedging — Options Hedging',
          type: ModuleType.video),
      CourseModule(
          id: 'c7_m8',
          title: 'Class 8: Strategy — Hero/Zero Trades + Back Testing',
          type: ModuleType.video),
      CourseModule(
          id: 'c7_m9', title: 'Class 9: DTR — Usage', type: ModuleType.video),
      CourseModule(
          id: 'c7_m10',
          title: 'Class 10: Portfolio — Diversification',
          type: ModuleType.video),
      CourseModule(
          id: 'c7_m11',
          title: 'Class 11: Commodity Market — Basics',
          type: ModuleType.video),
      CourseModule(
          id: 'c7_m12',
          title: 'Class 12: Revision — Full Coverage',
          type: ModuleType.text),
      CourseModule(
          id: 'c7_m13',
          title: 'Class 13–16: FI Programme — Practical Implementation',
          type: ModuleType.video),
    ],
    exams: [
      CourseExam(
          id: 'c7_e1',
          title: 'Semester III Exam (Sunday only)',
          questionCount: 25),
    ],
    reviews: [],
  ),

  const Course(
    id: 'course_1',
    title: 'Equity Trading Fundamentals',
    instructor: 'Ananya Rao',
    category: 'Equity',
    thumbnailUrl: 'https://picsum.photos/seed/course_1/400/225',
    price: 999,
    rating: 4.6,
    reviewCount: 128,
    description:
        'Learn the fundamentals of equity markets — how order books work, '
        'reading candlestick charts, and building a disciplined trading plan '
        'using TFN\'s virtual money before risking real capital.',
    modules: [
      CourseModule(
          id: 'c1_m1',
          title: 'Introduction to Equity Markets',
          type: ModuleType.video,
          completed: true),
      CourseModule(
          id: 'c1_m2',
          title: 'Reading Candlestick Charts',
          type: ModuleType.video,
          completed: true),
      CourseModule(
          id: 'c1_m3',
          title: 'Order Types Explained',
          type: ModuleType.document,
          completed: true),
      CourseModule(
          id: 'c1_m4',
          title: 'Building a Trading Plan',
          type: ModuleType.text,
          completed: true),
    ],
    exams: [
      CourseExam(
          id: 'c1_e1',
          title: 'Equity Basics Quiz',
          questionCount: 10,
          passed: true),
    ],
    reviews: [
      CourseReview(
          reviewerName: 'Rohit M.',
          rating: 5,
          comment: 'Clear and beginner-friendly!'),
      CourseReview(
          reviewerName: 'Priya S.',
          rating: 4,
          comment: 'Good pace, wish there were more examples.'),
    ],
    isPurchased: true,
    certificateApproved: false,
  ),
  const Course(
    id: 'course_2',
    title: 'Options Trading Masterclass',
    instructor: 'Karthik Iyer',
    category: 'Options',
    thumbnailUrl: 'https://picsum.photos/seed/course_2/400/225',
    price: 1999,
    rating: 4.4,
    reviewCount: 76,
    description:
        'A deep dive into option chains, Call/Put strategies, and risk '
        'management for options traders, with hands-on virtual practice.',
    modules: [
      CourseModule(
          id: 'c2_m1', title: 'Option Chain Basics', type: ModuleType.video),
      CourseModule(
          id: 'c2_m2', title: 'Call vs Put Strategies', type: ModuleType.video),
      CourseModule(
          id: 'c2_m3',
          title: 'Managing Option Risk',
          type: ModuleType.document),
    ],
    exams: [
      CourseExam(id: 'c2_e1', title: 'Options Basics Quiz', questionCount: 12),
      CourseExam(
          id: 'c2_e2', title: 'Options Strategy Final', questionCount: 20),
    ],
    reviews: [
      CourseReview(
          reviewerName: 'Vikram D.',
          rating: 4,
          comment: 'Solid strategy breakdowns.'),
    ],
  ),
  const Course(
    id: 'course_3',
    title: 'Forex Trading for Beginners',
    instructor: 'Meera Nair',
    category: 'Forex',
    thumbnailUrl: 'https://picsum.photos/seed/course_3/400/225',
    price: 799,
    rating: 4.2,
    reviewCount: 54,
    description:
        'Understand currency pairs, pip movements, and how global events '
        'affect forex prices — with virtual USD/INR, EUR/USD, and GBP/USD trades.',
    modules: [
      CourseModule(
          id: 'c3_m1',
          title: 'What Moves Currency Pairs',
          type: ModuleType.video),
      CourseModule(
          id: 'c3_m2', title: 'Reading Pip Movements', type: ModuleType.text),
    ],
    exams: [
      CourseExam(id: 'c3_e1', title: 'Forex Basics Quiz', questionCount: 8),
    ],
    reviews: [],
  ),
  const Course(
    id: 'course_4',
    title: 'Risk Management with Stop-Loss Orders',
    instructor: 'Ananya Rao',
    category: 'Risk Management',
    thumbnailUrl: 'https://picsum.photos/seed/course_4/400/225',
    price: 599,
    rating: 4.8,
    reviewCount: 203,
    description:
        'Master Stop-Loss, SL-Market, and SL-Limit orders to protect virtual '
        'capital and trade with discipline instead of emotion.',
    modules: [
      CourseModule(
          id: 'c4_m1',
          title: 'Why Stop-Loss Orders Matter',
          type: ModuleType.video),
      CourseModule(
          id: 'c4_m2',
          title: 'SL-Market vs SL-Limit',
          type: ModuleType.document),
      CourseModule(
          id: 'c4_m3', title: 'Position Sizing Basics', type: ModuleType.text),
    ],
    exams: [
      CourseExam(id: 'c4_e1', title: 'Risk Management Quiz', questionCount: 10),
    ],
    reviews: [
      CourseReview(
          reviewerName: 'Karthik V.',
          rating: 5,
          comment: 'Changed how I think about position sizing.'),
    ],
  ),
];
