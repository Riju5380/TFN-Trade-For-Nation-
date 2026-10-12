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
│   ├── network/                   # api_config.dart (base URL), api_client.dart (http
│   │                              # wrapper), api_exception.dart — the ONLY code that
│   │                              # speaks HTTP; every feature's repository/ goes through this
│   ├── storage/                   # session_storage.dart, theme_storage.dart, and
│   │                              # haptics_storage.dart — secure on-device settings storage
│   ├── haptics/                   # haptics_provider.dart — HapticsNotifier<HapticsMode>
│   │                              # (System/On/Off, defaults System) plus a derived
│   │                              # hapticsEnabledProvider<bool> (true unless Off) that
│   │                              # bottom_nav_bar.dart reads before every tab-switch
│   │                              # HapticFeedback.selectionClick() call; picked from
│   │                              # Profile via a System/On/Off SegmentedButton (see
│   │                              # features/profile/ below)
│   ├── realtime/                  # reverb_config.dart (Reverb/Pusher-protocol connection
│   │                              # settings, same --dart-define override pattern as
│   │                              # api_config.dart) + reverb_socket_service.dart (wraps
│   │                              # pusher_client_socket as a Stream). Generic, not
│   │                              # Live-Calls-specific — Community Chat's real backend
│   │                              # contract confirms it reuses this same Reverb server
│   │                              # (docs/COMMUNITY_CHAT_GUIDE.md §4, docs/FLUTTER_APP_API_GUIDE.md §11)
│   └── router/                   # Navigation setup (go_router); routerProvider gates
│                                  # every route on auth_provider's session status
│
├── features/
│   ├── shell/                     # Bottom nav bar + PER-TAB dynamic top bar scaffold
│   │   ├── screens/              # main_shell_screen.dart (hosts the 5 tabs)
│   │   ├── widgets/               # bottom_nav_bar.dart (plays a light haptic per tab
│   │   │                          # switch via core/haptics/, see REQUIREMENTS.md section 9),
│   │   │                          # dynamic_top_bar.dart (shows a Badge on the Market tab's
│   │   │                          # Live Calls shortcut when a call arrives unseen)
│   │   ├── models/                 # TopBarConfig (which icons show for a given tab —
│   │   │                          # see "Per-tab top bar" section below)
│   │   └── providers/             # Tracks which tab is currently active
│   │
│   ├── home/                     # Bottom-nav tab 1 — quick-action launcher only
│   │   ├── screens/              # home_screen.dart
│   │   └── widgets/               # quick_action_block.dart (showBadge param — a small
│   │                              # notification dot, used by the Live Calls tile when a
│   │                              # call has arrived unseen)
│   │
│   ├── live_calls/                # reachable via Home's "Live Calls" quick action. Real
│   │   │                          # logic (see docs/LIVE_CALLS_GUIDE.md, REQUIREMENTS.md
│   │   │                          # section 5a) — no client-side lock/upsell screen; the
│   │   │                          # backend's per-call `audience` field means an
│   │   │                          # ineligible user's feed is just whatever the server sends.
│   │   ├── screens/              # live_calls_screen.dart — loading/error/empty/list states
│   │   ├── widgets/               # live_call_card.dart (full structured detail: BUY/SELL
│   │   │                          # badge, segment/time-frame/strike/expiry tags,
│   │   │                          # entry/target/stop-loss, risk level, chart image, status)
│   │   ├── providers/             # live_calls_provider.dart — fetches the REST backlog once,
│   │   │                          # then prepends anything the Reverb socket delivers
│   │   ├── models/                 # LiveCall (~19 fields — symbol/segment/action/entry/
│   │   │                          # target/stop-loss/etc.) with fixed-list enums for
│   │   │                          # segment/time_frame/action/audience/validity_type/status
│   │   │                          # (risk_level stays a plain String — admin-managed, not fixed)
│   │   └── repository/            # combines a one-shot GET /live-calls fetch with a
│   │                              # persistent core/realtime/ socket subscription — a
│   │                              # different shape from every other feature's repository
│   │                              # (all others are plain REST via ApiClient)
│   │
│   ├── auth/
│   │   ├── screens/              # login_screen.dart, signup_screen.dart, otp_screen.dart,
│   │   │                          # forgot_password_screen.dart, reset_password_screen.dart,
│   │   │                          # splash_screen.dart (session restore on launch)
│   │   ├── widgets/               # country_code_picker.dart, password_field.dart
│   │   ├── providers/             # auth_provider.dart (session state),
│   │   │                          # username_availability_provider.dart (live check-username)
│   │   ├── models/                 # user_model.dart, signup_payload_model.dart,
│   │   │                          # otp_purpose_model.dart, otp_screen_args_model.dart,
│   │   │                          # reset_password_args_model.dart
│   │   └── repository/            # auth_repository.dart — real calls to the Laravel API
│   │                              # per docs/FLUTTER_APP_API_GUIDE.md; swapped for a fake in tests
│   │
│   ├── trading/                   # Engine for the Market tab — scope cut to
│   │   │                          # Futures/Options/Commodity, plus IPOs (removed then
│   │   │                          # reinstated the same day — see REQUIREMENTS.md section 2)
│   │   ├── screens/
│   │   │   ├── market/            # market_screen.dart (tab shell: internal search bar +
│   │   │   │                      # pinned Orders/Portfolio buttons + swipeable
│   │   │   │                      # Watchlist/Futures/Options/IPOs/Commodity selector, see
│   │   │   │                      # REQUIREMENTS.md section 2b), futures_screen.dart,
│   │   │   │                      # options_screen.dart (+ option_chain_screen.dart),
│   │   │   │                      # ipo_screen.dart (Apply flow, NOT the Buy/Sell order
│   │   │   │                      # engine — see REQUIREMENTS.md section 2a),
│   │   │   │                      # commodity_screen.dart
│   │   │   └── shared/            # watchlist_screen.dart (supports multiple lists),
│   │   │                          # order_screen.dart, order_book_screen.dart,
│   │   │                          # position_book_screen.dart, portfolio_screen.dart,
│   │   │                          # order_history_screen.dart, price_alerts_screen.dart
│   │   │                          # (whether the Market tab's "Orders" button merges
│   │   │                          # order_book_screen.dart + position_book_screen.dart
│   │   │                          # into one destination is open — see REQUIREMENTS.md 2b)
│   │   ├── widgets/               # order_type_selector.dart (market/limit/SL/CO/BO/GTT/AMO/OCO),
│   │   │                          # tradingview_chart.dart, option_chain_row.dart, etc.
│   │   ├── providers/             # One provider per segment + shared wallet-linked ones
│   │   ├── models/                 # Instrument, Order, Position, Holding, WatchlistGroup,
│   │   │                          # OptionChainEntry, PriceAlert, IpoListing (separate
│   │   │                          # model — IPOs don't fit Instrument's price/change shape)
│   │   │                          # (segment field: futures/options/commodity)
│   │   └── repository/
│   │
│   ├── community_chat/            # Bottom-nav tab 2 — a SINGLE GLOBAL chat feed,
│   │   │                          # NOT private groups (see REQUIREMENTS.md section 3
│   │   │                          # — this changed from the earlier groups-based design)
│   │   ├── screens/              # chat_feed_screen.dart (the one global feed),
│   │   │                          # locked_state_screen.dart or a widget state for
│   │   │                          # non-purchasers / blocked users
│   │   ├── widgets/               # message_bubble.dart, message_input_bar.dart,
│   │   │                          # unlock_prompt.dart (shown to non-course-purchasers)
│   │   ├── providers/             # Chat feed state (dummy in Phase 1; the real backend
│   │   │                          # contract — docs/COMMUNITY_CHAT_GUIDE.md — confirms
│   │   │                          # this will be REST backlog + a PRIVATE per-user Reverb
│   │   │                          # channel, the exact same shape live_calls/ already uses
│   │   │                          # — not polling, and not a public channel either)
│   │   ├── models/                 # ChatMessage (sender name, timestamp, text)
│   │   └── repository/            # Will follow the Live Calls precedent literally — REST
│   │                              # backlog fetch + subscribe to a private per-user channel
│   │                              # via core/realtime/'s existing Reverb service + the same
│   │                              # /broadcasting/auth setup, per docs/COMMUNITY_CHAT_GUIDE.md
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
│   ├── news/                       # Real API — see docs/NEWS_GUIDE.md
│   │   ├── screens/
│   │   ├── widgets/                # news_card.dart, news_category_chips.dart
│   │   ├── providers/              # news_provider.dart (paginated feed StateNotifier),
│   │   │                          # news_categories_provider.dart (FutureProvider),
│   │   │                          # news_filter_provider.dart (search text only — category
│   │   │                          # selection lives in the feed provider, always a re-fetch)
│   │   ├── models/                 # News, NewsCategory, NewsPage
│   │   └── repository/             # news_repository.dart — real calls to the Laravel API
│   │
│   ├── support/                    # Lead-capture support tickets — NOT a chat, no reply
│   │   │                          # endpoint by design (REQUIREMENTS.md section 10 +
│   │   │                          # docs/FLUTTER_APP_API_GUIDE.md §5.31-5.34). Real API,
│   │   │                          # built the same day the backend arrived (no dummy step).
│   │   ├── screens/               # contact_support_form_screen.dart (one screen, handles
│   │   │                          # BOTH the logged-in and guest flows, branching on
│   │   │                          # authProvider's status), ticket_list_screen.dart,
│   │   │                          # ticket_detail_screen.dart (fields only — subject/
│   │   │                          # description/status/channel/number, never a message
│   │   │                          # thread)
│   │   ├── widgets/                # support_ticket_tile.dart
│   │   ├── providers/              # support_tickets_provider.dart (ticket list StateNotifier)
│   │   ├── models/                 # support_ticket_model.dart — SupportTicket (id, channel,
│   │   │                          # subject, description, status, contactPhoneNumber,
│   │   │                          # createdAt, updatedAt)
│   │   └── repository/             # support_repository.dart — the 4 endpoints in
│   │                              # docs/FLUTTER_APP_API_GUIDE.md §5.31-5.34 — 3 authenticated,
│   │                              # 1 guest/unauthenticated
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
  Market's paper-trading scope is **Futures/Options/Commodity**, plus
  **IPOs** (Equity and Forex removed entirely; IPOs were removed then
  reinstated the same day — see REQUIREMENTS.md section 2, flagged for a
  client sanity-check before final). Inside Market, `trading/screens/market/`
  hosts an internal search bar + pinned Orders/Portfolio buttons, with a
  swipeable **Watchlist/Futures/Options/IPOs/Commodity** tab selector below
  (see REQUIREMENTS.md section 2b) — Watchlist is a swipeable section here,
  not a trading segment itself, and IPOs uses a separate "Apply" flow
  rather than the shared Buy/Sell order engine.
- `shell/` hosts the bottom nav bar and the dynamic top bar. Unlike the
  earlier design, the top bar is **no longer "Wallet + Profile everywhere"**
  — see "Per-tab top bar" below.

## Per-tab top bar (changed from earlier universal Wallet+Profile design)

Each bottom-nav tab now declares its OWN set of top bar icons, rather than
every tab sharing the same fixed Wallet+Profile pair:

| Tab             | Icons        |
|------------------|--------------|
| Home             | Profile, Support, Notification |
| Community Chat   | Profile, Support, Notification |
| Market           | Live Calls shortcut, Wallet, Profile |
| Courses          | Profile, Support, Notification |
| News             | Profile, Support, Notification |

Support sits immediately to the left of the Notification icon (added 21
Aug 2026, see REQUIREMENTS.md section 10) — same 4 tabs as Notification,
not on Market.

Implementation approach: `dynamic_top_bar.dart` should read a small config
(e.g. a `TopBarConfig` model in `shell/models/`) keyed by the active tab
index, describing which icon set to render, rather than hardcoding
Wallet+Profile as always-present. This keeps `dynamic_top_bar.dart` a single
reusable widget that changes its icon set based on that config — not five
different hardcoded app bars. `TopBarConfig` gains a `showSupport` bool
alongside `showNotification`, rendered just before it.

Wallet and Profile remain top-level routes outside the shell (as before) —
only *which tabs show a shortcut to them* has changed, not where they live
in the routing tree.

Note: Market's internal header (search bar + pinned Orders/Portfolio
buttons, see REQUIREMENTS.md section 2b) is *additional* to this shell top
bar, not a replacement — the shell's Wallet + Profile icons still render
above it.

## Why this structure?

- **Feature folders** mean you can build "Phase 1: screens" for one feature,
  fully understand it, then move to the next feature — instead of jumping
  between scattered files.
- **`repository/` layer** is the ONLY place that talks to the backend/API.
  This means when the real Laravel backend is ready, you only change the
  repository files — screens and providers don't need to know or care.
  This matters especially for `community_chat/repository/`, since that
  feature's real backend contract (`docs/COMMUNITY_CHAT_GUIDE.md`) turned out
  to need a REST backlog fetch plus a **private per-user** Reverb realtime
  subscription — the exact same shape as `live_calls/repository/`, right down
  to needing the same `/broadcasting/auth` handshake — isolating it here
  means the screens won't need rewriting when that logic lands, only the
  repository layer.
- **`providers/` (Riverpod)** hold the state — e.g., "is the user logged in,"
  "what's in the watchlist." Screens *read* providers, they don't hold state
  themselves. This separation is the core Riverpod learning concept.
- **`mock_data/`** is clearly separated so it's obvious what to delete once
  Phase 2+ wires up real logic — the CLAUDE.md rule "remove dummy data after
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

**Exception: Community Chat.** Even though the delivery mechanism question is
resolved (`docs/COMMUNITY_CHAT_GUIDE.md` confirms REST backlog + a private
per-user Reverb channel, the identical pattern Live Calls already uses — not
polling, and not a public channel either, since 19 Aug 2026's revision made
viewing gated too), the admin-side moderation state (mute/ban, hidden/unhidden
messages, block/redact word lists) still isn't something a static mock list
can meaningfully simulate. Expect this feature's Phase 1→logic transition to
be a real repository build — following the `live_calls/repository/` pattern
rather than a simple one-shot REST call swap — not because the transport was
ever in doubt, but because the moderation
states genuinely need real backend state to exist.
Confirm polling vs. real-time with the backend dev early.

---

## Learning notes ("why we did it this way")

> This section collects "why we did it this way" explanations as the app is
> built, so you're learning concepts, not just copying code. The agent
> should add a short note here whenever it introduces a new concept for
> the first time (a new Riverpod provider type, a new package, a design
> pattern, etc).

### Riverpod basics (add detail here once Phase 1/2 introduces it)
- What a `Provider` is vs a `StateNotifierProvider`
- Why screens "watch" providers instead of managing their own state

### Feature-first architecture (see the top of this file)
- Why grouping by feature (not by file type) is easier to navigate and learn from
- Why the `repository/` layer isolates backend/API calls from UI code

### Mock data strategy
- Why Phase 1 uses `lib/mock_data/` instead of hardcoding dummy values inside
  widgets — this makes it a one-place swap when real logic comes in
