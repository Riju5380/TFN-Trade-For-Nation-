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
│   ├── widgets/                  # Reusable widgets (buttons, loaders, dialogs, ComingSoonScreen)
│   ├── utils/                    # Helper functions (formatters, validators)
│   └── router/                   # Navigation setup (go_router)
│
├── features/
│   ├── shell/                     # Bottom nav bar + PER-TAB dynamic top bar scaffold
│   │   ├── screens/              # main_shell_screen.dart (hosts the 5 tabs)
│   │   ├── widgets/               # bottom_nav_bar.dart, dynamic_top_bar.dart
│   │   ├── models/                 # TopBarConfig (which icons show for a given tab —
│   │   │                          # see "Per-tab top bar" section below)
│   │   └── providers/             # Tracks which tab is currently active
│   │
│   ├── home/                     # Bottom-nav tab 1 — quick-action launcher only
│   │   ├── screens/              # home_screen.dart
│   │   └── widgets/               # quick_action_block.dart
│   │
│   ├── auth/
│   │   ├── screens/              # login_screen.dart, signup_screen.dart, otp_screen.dart,
│   │   │                          # forgot_password_screen.dart, reset_password_screen.dart
│   │   ├── widgets/               # country_code_picker.dart, password_field.dart
│   │   ├── providers/             # Riverpod providers (state) for this feature
│   │   ├── models/                 # User, AuthState, otp_purpose_model.dart
│   │   └── repository/            # Talks to backend API (mocked in Phase 1)
│   │
│   ├── trading/                   # Engine for the Market tab (ALL segments now live here,
│   │   │                          # including Forex — it is no longer a separate bottom-nav tab)
│   │   ├── screens/
│   │   │   ├── market/            # equity_screen.dart, futures_screen.dart,
│   │   │   │                      # options_screen.dart (+ option_chain_screen.dart),
│   │   │   │                      # commodity_screen.dart, forex_screen.dart (MOVED here
│   │   │   │                      # from its old top-level forex/ folder), ipo_screen.dart
│   │   │   └── shared/            # watchlist_screen.dart (supports multiple lists),
│   │   │                          # order_screen.dart, order_book_screen.dart,
│   │   │                          # position_book_screen.dart, portfolio_screen.dart,
│   │   │                          # order_history_screen.dart, price_alerts_screen.dart
│   │   ├── widgets/               # order_type_selector.dart (market/limit/SL/CO/BO/GTT/AMO/OCO),
│   │   │                          # tradingview_chart.dart, option_chain_row.dart, etc.
│   │   ├── providers/             # One provider per segment + shared wallet-linked ones
│   │   ├── models/                 # Instrument, Order, Position, Holding, WatchlistGroup,
│   │   │                          # OptionChainEntry, PriceAlert, IpoListing
│   │   │                          # (segment field: equity/futures/options/commodity/forex)
│   │   └── repository/
│   │
│   ├── community_chat/            # NEW — bottom-nav tab 2 (replaces the old Forex tab slot)
│   │   ├── screens/              # groups_list_screen.dart, create_group_screen.dart,
│   │   │                          # chat_screen.dart (individual group's message thread)
│   │   ├── widgets/               # group_tile.dart, message_bubble.dart, invite_user_field.dart
│   │   ├── providers/             # Group list state, active chat messages (dummy in Phase 1)
│   │   ├── models/                 # ChatGroup, ChatMessage, GroupInvite
│   │   └── repository/            # Will talk to a real-time backend channel later —
│   │                              # most logic here is server-side per REQUIREMENTS.md section 3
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
│   │   ├── providers/             # news_filter_provider.dart (search + category state)
│   │   ├── models/                 # News, NewsType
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

- Bottom nav is now: **Home, Community Chat, Market, Courses, News** —
  Forex is no longer its own tab; it moved inside `trading/screens/market/`
  as a segment alongside Equity/Futures/Options/Commodity/IPOs.
- `shell/` hosts the bottom nav bar and the dynamic top bar. Unlike the
  earlier design, the top bar is **no longer "Wallet + Profile everywhere"**
  — see "Per-tab top bar" below.

## Per-tab top bar (changed from earlier universal Wallet+Profile design)

Each bottom-nav tab now declares its OWN set of top bar icons, rather than
every tab sharing the same fixed Wallet+Profile pair:

| Tab             | Icons        |
|------------------|--------------|
| Home             | Profile, Notification |
| Community Chat   | Profile, Notification |
| Market           | Wallet, Profile        |
| Courses          | Profile, Notification |
| News             | Profile, Notification |

Implementation approach: `dynamic_top_bar.dart` should read a small config
(e.g. a `TopBarConfig` model in `shell/models/`) keyed by the active tab
index, describing which icon set to render, rather than hardcoding
Wallet+Profile as always-present. This keeps `dynamic_top_bar.dart` a single
reusable widget that changes its icon set based on that config — not five
different hardcoded app bars.

Wallet and Profile remain top-level routes outside the shell (as before) —
only *which tabs show a shortcut to them* has changed, not where they live
in the routing tree.

## Why this structure?

- **Feature folders** mean you can build "Phase 1: screens" for one feature,
  fully understand it, then move to the next feature — instead of jumping
  between scattered files.
- **`repository/` layer** is the ONLY place that talks to the backend/API.
  This means when the real Laravel backend is ready, you only change the
  repository files — screens and providers don't need to know or care.
  This matters especially for `community_chat/repository/`, since that
  feature will need real-time backend integration later (WebSocket or
  similar) — isolating it here means the screens won't need rewriting when
  that arrives, only the repository layer.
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

**Exception: Community Chat.** Because group chat needs real-time message
delivery and invite/accept state that a static mock list can't meaningfully
simulate, expect this feature's Phase 1→later transition to be less of a
"smooth swap" than the others — the repository layer will likely need a
different underlying mechanism (WebSocket/streaming) rather than a simple
REST call swap. Flag this expectation to the backend dev early.
