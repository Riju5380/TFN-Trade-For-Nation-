# TFN — Architecture

## Approach: Feature-first folder structure

Instead of grouping files by *type* (all screens together, all models together),
we group by *feature*. This is easier to learn from because everything related
to "Auth" or "Watchlist" lives in one place — you don't hunt across folders.

```
lib/
├── main.dart                     # App entry point, sets up Riverpod ProviderScope
├── app.dart                      # MaterialApp/Router setup, theme wiring
│
├── core/                         # Shared stuff used by ALL features
│   ├── theme/                    # Light/dark theme definitions
│   ├── constants/                # App-wide constants (colors, strings, durations)
│   ├── widgets/                  # Reusable widgets (buttons, loaders, dialogs)
│   ├── utils/                    # Helper functions (formatters, validators)
│   └── router/                   # Navigation setup (go_router)
│
├── features/
│   ├── shell/                     # Bottom nav bar + dynamic top bar scaffold
│   │   ├── screens/              # main_shell_screen.dart (hosts the 5 tabs)
│   │   ├── widgets/               # bottom_nav_bar.dart, dynamic_top_bar.dart
│   │   └── providers/             # Tracks which tab is currently active
│   │
│   ├── home/                     # Bottom-nav tab 1 — quick-action launcher only
│   │   ├── screens/              # home_screen.dart
│   │   └── widgets/               # quick_action_block.dart
│   │
│   ├── auth/
│   │   ├── screens/              # login_screen.dart, signup_screen.dart, otp_screen.dart
│   │   ├── widgets/               # Feature-specific small widgets
│   │   ├── providers/             # Riverpod providers (state) for this feature
│   │   ├── models/                 # Data classes (User, AuthState)
│   │   └── repository/            # Talks to backend API (mocked in Phase 1)
│   │
│   ├── trading/                   # Shared engine for Market tab + Forex tab
│   │   ├── screens/
│   │   │   ├── market/            # equity_screen.dart, futures_screen.dart,
│   │   │   │                      # options_screen.dart (+ option_chain_screen.dart),
│   │   │   │                      # commodity_screen.dart
│   │   │   ├── forex/             # forex_screen.dart (own bottom-nav tab)
│   │   │   └── shared/            # watchlist_screen.dart (supports multiple lists),
│   │   │                          # order_screen.dart, order_book_screen.dart,
│   │   │                          # position_book_screen.dart, portfolio_screen.dart,
│   │   │                          # order_history_screen.dart, price_alerts_screen.dart
│   │   ├── widgets/               # order_type_selector.dart (market/limit/SL/CO/BO/GTT/AMO/OCO),
│   │   │                          # tradingview_chart.dart, option_chain_row.dart, etc.
│   │   ├── providers/             # One provider per segment + shared wallet-linked ones
│   │   ├── models/                 # Instrument, Order, Position, Holding, WatchlistGroup,
│   │   │                          # OptionChainEntry, PriceAlert (segment field: equity/futures/options/commodity/forex)
│   │   └── repository/
│   │
│   ├── wallet/                   # Real-money purchase of virtual trading balance
│   │   ├── screens/              # wallet_screen.dart, buy_virtual_money_screen.dart
│   │   ├── widgets/               # transaction_history_tile.dart
│   │   ├── providers/             # Wallet balance + real-money transaction list
│   │   ├── models/                 # WalletBalance, WalletTransaction
│   │   └── repository/            # Talks to payment gateway + backend
│   │
│   ├── courses/
│   │   ├── screens/
│   │   ├── widgets/
│   │   ├── providers/
│   │   ├── models/                 # Course, Module, Exam, Certificate
│   │   └── repository/
│   │
│   ├── news/
│   │   ├── screens/
│   │   ├── widgets/
│   │   ├── providers/
│   │   ├── models/
│   │   └── repository/
│   │
│   └── profile/
│       ├── screens/
│       ├── widgets/
│       ├── providers/
│       └── models/
│
└── mock_data/                    # Phase 1 ONLY — dummy JSON/lists.
                                   # DELETE this folder once real logic (Phase 2+) replaces it.
```

## Navigation structure (see REQUIREMENTS.md section 0 for full spec)

- `shell/` hosts the bottom nav bar (Home, Forex, Market, Courses, News) and
  the dynamic top bar. The top bar's Wallet and Profile icons are always
  present regardless of which tab is active, so they route to `wallet/` and
  `profile/` as top-level screens, not nested inside any one tab.
- The **Market** tab is itself internally tabbed: Equity, Futures, Options,
  Commodity — all built inside `trading/screens/market/`, sharing the same
  order-type widgets and providers as Forex.
- **Forex** is a full bottom-nav tab, not nested in Market, but reuses the
  same `trading/` feature code (segment field distinguishes it from the
  Market sub-sections).

## Why this structure?

- **Feature folders** mean you can build "Phase 1: screens" for one feature,
  fully understand it, then move to the next feature — instead of jumping
  between scattered files.
- **`repository/` layer** is the ONLY place that talks to the backend/API.
  This means when the real Laravel backend is ready, you only change the
  repository files — screens and providers don't need to know or care.
- **`providers/` (Riverpod)** hold the state — e.g., "is the user logged in,"
  "what's in the watchlist." Screens *read* providers, they don't hold state
  themselves. This separation is the core Riverpod learning concept.
- **`mock_data/`** is clearly separated so it's obvious what to delete once
  Phase 2+ wires up real logic — the AGENTS.md rule "remove dummy data after
  logic is built" is easy to follow because it's isolated, not scattered
  inside screen files.

## Data flow (how a screen gets data, once logic is wired in Phase 2+)

```
Screen  →  watches a Riverpod Provider  →  Provider calls Repository
                                              ↓
                                    Repository calls Laravel API
                                              ↓
                                    Response flows back up, screen rebuilds
```

In Phase 1, the Repository just returns data from `mock_data/` instead of
calling an API — so the screens are built exactly the same way they'll work
later. This is why Phase 1 → Phase 2+ is a smooth swap, not a rewrite.
