# TFN — Progress Log

> The agent should append a new dated entry at the TOP of this file at the
> end of every session. This is the first file a new model/session should
> read (after AGENTS.md) to know exactly what exists and what's next.

## Current Phase: **Phase 1 — Screens (dummy data)**

## Overall Phase Status
| Phase | Description                          | Status       |
|-------|---------------------------------------|--------------|
| 1     | All screens, dummy data                | In progress  |
| 2     | Auth logic (signup/login/OTP/forgot)   | Not started  |
| 3     | Courses logic                          | Not started  |
| 4     | News logic                             | Not started  |
| 5     | Paper trading logic                    | Not started  |
| 6     | Testing, real API wiring, polish       | Not started  |

---

## Log

### [News tab search & dynamic category filtering] — 2026-07-27
- Created [news_filter_provider.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/providers/news_filter_provider.dart) with `NewsFilterState`, `NewsFilterNotifier`, `newsFilterProvider`, `newsCategoriesProvider`, and `filteredNewsProvider`.
- Dynamically extracted distinct news categories at runtime from `newsListProvider` (`mockNewsItems`), ensuring categories with no articles are never displayed as empty chips.
- Refactored [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart) into a `ConsumerStatefulWidget` to embed a search input bar (filtering headlines & descriptions case-insensitively as the user types) and a horizontally scrollable row of dynamic category `FilterChip` widgets with an "All" option.
- Configured composed search and category filtering so both filters apply simultaneously.
- Preserved existing `NewsCard` design, topic badges, and video play-icon corner overlays without modification.
- Updated [news_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/news_ui_test.dart) covering search text entry, category chip selection, composed filtering, filter clearing, empty states, and card detail navigation.
- Verification: Ran `flutter analyze` (0 issues) and `flutter test` (all 6 test suites passed).

### [Home quick-action launcher & Auth preview relocation] — 2026-07-27
- Replaced temporary Phase 1 debug section on [home_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/screens/home_screen.dart) with real launcher grid layout containing 7 quick-action blocks.
- Configured "Virtual Trading" as a featured full-width block spanning 2 columns at the top, maintaining standard block styling without extra highlighting, while placing the remaining 6 blocks (Courses, Live Calls, News, IPOs, Community Chat, Certifications) in a 2-column grid below.
- Created reusable tile widget [quick_action_block.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/widgets/quick_action_block.dart).
- Wired Home launcher tab switching for "Virtual Trading" (`context.go('/market')`), "Courses" (`context.go('/courses')`), and "News" (`context.go('/news')`).
- Created reusable placeholder screen [coming_soon_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/widgets/coming_soon_screen.dart) and registered top-level placeholder routes (`/live-calls`, `/ipos`, `/community-chat`, `/certifications`) in [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart) for 4 new feature areas surfaced on Home as placeholders pending a requirements update after a client discussion.
- Relocated the temporary Phase 1 Auth preview section (Login & Sign Up buttons) from Home screen to [profile_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/profile/screens/profile_screen.dart).
- Created [home_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/home_ui_test.dart) and updated [auth_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/auth_ui_test.dart), [shell_navigation_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/shell_navigation_test.dart), and [news_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/news_ui_test.dart).
- Verification: Ran `flutter analyze` (0 issues) and `flutter test` (all 6 test suites passed).

### [News card category badges refactored] — 2026-07-25
- Added `category` (`String`) field to [news_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/models/news_model.dart) to represent topic tags (e.g., "RBI Policy", "Stock Market", "Forex").
- Added realistic category tags to all 8 mock items in [news_items.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/mock_data/news_items.dart).
- Refactored [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart) to display topic categories as primary card badges instead of media format text labels.
- Replaced large format badges with a subtle, small play-icon corner overlay on video thumbnails only. Image and description cards have no format indicators.
- Updated [news_detail_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_detail_screen.dart) to display category topic tags.
- Updated [news_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/news_ui_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (all 5 test suites passed).


### [Phase 1 news tab UI built] — 2026-07-25
- Created [news_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/models/news_model.dart) defining `NewsType` enum (`video`, `image`, `description`) and `News` data class without an `approved` field.
- Created mock dataset [news_items.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/mock_data/news_items.dart) with 8 dummy articles covering video, image, and text formats.
- Created Riverpod provider [news_provider.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/providers/news_provider.dart) exposing the mock news list.
- Replaced placeholder [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart) with a news feed card list displaying media thumbnails, play icon overlay for video items, titles, description previews, and dates.
- Built [news_detail_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_detail_screen.dart) supporting video player placeholder, full image viewer, and text body.
- Registered `/news/detail` nested sub-route in [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart).
- What's mocked vs real: Static mock articles and video container placeholder; no real news feed API or video player package (wired in Phase 4).
- Verification: Created [news_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/news_ui_test.dart) and updated [shell_navigation_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/shell_navigation_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (all 5 test suites passed).
- Suggested next step: Build Phase 1 Market tab sub-sections UI (Equity, Futures, Options, Commodity) or Courses tab UI.

### [Forgot Password flow completed & model naming fixed] — 2026-07-24
- Renamed OTP model file to [otp_purpose_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/models/otp_purpose_model.dart) adhering to `CONVENTIONS.md` (`*_model.dart` naming rule).
- Updated [forgot_password_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/forgot_password_screen.dart) to navigate to `OtpScreen` with `OtpPurpose.passwordReset` upon tapping "Send Reset Request".
- Updated [otp_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/otp_screen.dart) to accept `OtpPurpose` parameter. When `OtpPurpose.passwordReset`, "Verify OTP" executes `context.push('/reset-password')`.
- Created [reset_password_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/reset_password_screen.dart) with New Password and Confirm Password fields, non-empty and matching validation. On success, executes `context.go('/login')` with a confirmation SnackBar.
- Registered `/reset-password` route in [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart).
- What's mocked vs real: Form navigation and UI validation only; no real backend reset API calls (wired in Phase 2).
- Verification: Updated [auth_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/auth_ui_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (4/4 test suites passed).

### [Phase 1 forex tab UI built] — 2026-07-24
- Created shared [instrument_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/models/instrument_model.dart) with `MarketSegment` enum (`equity`, `futures`, `options`, `commodity`, `forex`) and `Instrument` class.
- Added mock data in [forex_pairs.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/mock_data/forex_pairs.dart) containing 6 currency pairs (USD/INR, EUR/USD, GBP/USD, JPY/INR, AUD/USD, EUR/INR).
- Built Riverpod provider [order_entry_provider.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/providers/order_entry_provider.dart) to manage order entry form UI state (Buy/Sell, order type, product type, GTT/AMO toggles, conditional fields).
- Replaced placeholder [forex_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/forex/forex_screen.dart) with currency pair watchlist displaying prices and green/red daily change badges.
- Built [forex_detail_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/forex/forex_detail_screen.dart) with metrics header, TradingView chart placeholder container, and BUY/SELL bottom action bar.
- Built [forex_order_sheet.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/widgets/forex_order_sheet.dart) supporting Market, Limit, SL-Market, SL-Limit, Cover Order (CO), Bracket Order (BO), GTT, and AMO with conditional field rendering and order summary dialog.
- Registered `/forex/detail` sub-route in [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart).
- What's mocked vs real: Dummy watchlist data and simulated order summary dialog only; no real order engine or API calls (wired in Phase 5).
- Verification: Added [forex_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/forex_ui_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (all passed).
- Suggested next step: Build Phase 1 Market tab sub-sections UI (Equity, Futures, Options, Commodity).

### [Phase 1 auth screens UI built] — 2026-07-24
- Built reusable auth widgets in `features/auth/widgets/`:
  - [country_code_picker.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/widgets/country_code_picker.dart): Modal bottom-sheet country code selector defaulting to 🇮🇳 India (+91).
  - [password_field.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/widgets/password_field.dart): Password input widget with eye icon show/hide toggle.
- Created 4 Auth screens in `features/auth/screens/`:
  - [login_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/login_screen.dart): Tab toggle between Email and Phone login modes, password field, "Remember me" checkbox, "Forgot password?" link (`context.push`), Login button (`context.go('/home')`), and Signup link.
  - [signup_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/signup_screen.dart): Phone (with `CountryCodePicker`), Email, Username, Password, Sign Up button (`context.push('/otp')`), and Login link.
  - [otp_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/otp_screen.dart): 4-digit auto-advancing OTP boxes, 30s resend timer UI, and Verify button (`context.go('/home')`).
  - [forgot_password_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/forgot_password_screen.dart): Email or Phone reset request field with UI confirmation dialog.
- Registered top-level routes `/login`, `/signup`, `/otp`, and `/forgot-password` in [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart).
- Added temporary Phase 1 Auth preview section on [home_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/screens/home_screen.dart).
- What's mocked vs real: Static/dummy UI layout only; no real API calls or OTP verification ("1111" matching will be wired in Phase 2).
- Verification: Added [auth_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/auth_ui_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (3/3 test suites passed).
- Suggested next step: Build Phase 1 Home tab launcher UI or Market tab sub-sections UI (Equity, Futures, Options, Commodity).

### [Phase 1 navigation shell built] — 2026-07-24
- Built `features/shell/` navigation skeleton: [main_shell_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/shell/screens/main_shell_screen.dart), [bottom_nav_bar.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/shell/widgets/bottom_nav_bar.dart) (5 tabs: Home, Forex, Market, Courses, News), and [dynamic_top_bar.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/shell/widgets/dynamic_top_bar.dart) (dynamic title + persistent Wallet & Profile icon actions).
- Configured [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart) with `StatefulShellRoute.indexedStack` using 5 independent branches (`/home`, `/forex`, `/market`, `/courses`, `/news`) to maintain independent navigation stacks per tab. Added header doc comment explaining the decision.
- Created 7 placeholder screens:
  - Home tab: [home_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/screens/home_screen.dart)
  - Forex tab: [forex_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/forex/forex_screen.dart)
  - Market tab: [market_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/market/market_screen.dart)
  - Courses tab: [courses_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/courses_screen.dart)
  - News tab: [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart)
  - Wallet: [wallet_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/wallet/screens/wallet_screen.dart)
  - Profile: [profile_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/profile/screens/profile_screen.dart)
- Setup app root in [main.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/main.dart) and [app.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/app.dart) with Riverpod `ProviderScope`.
- What's mocked vs real: Navigation skeleton and placeholder UI screens only.
- Verification: Added [shell_navigation_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/shell_navigation_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (all passed).
- Suggested next step: Build Phase 1 Auth screens UI or Home tab launcher UI.

### [Full Angel One trading feature parity added] — YYYY-MM-DD
- Expanded order types: Market, Limit, SL-Market, SL-Limit, Cover Order,
  Bracket Order (Robo), GTT, AMO, OCO — plus Intraday (MIS) vs Delivery (CNC)
  product types and Basket Orders
- Added Order Book + Position Book as distinct views from Portfolio/Holdings
- Watchlist upgraded to support multiple, named, customizable lists
- Added Option Chain view (Call/Put filter, strikes, expiry) for Options segment
- Added Price Alerts feature
- Flagged Trade Ideas/AI advisory and Option Strategy Builder as backlog
  (not part of the 6 build phases)
- Updated: REQUIREMENTS.md (trading section), PAPER_TRADING_FEATURES.md
  (major rewrite — sections 2–8 restructured, endpoint table expanded),
  ARCHITECTURE.md (new screens for order book, position book, option chain, alerts)
- Still no code written — nav shell is still the recommended Phase 1 starting point

### [Navigation & wallet design locked in] — YYYY-MM-DD
- Bottom nav finalized: Home, Forex, Market (Equity/Futures/Options/Commodity
  sub-tabs), Courses (Explore/Purchased), News
- Top bar finalized as dynamic per-tab, with persistent Wallet + Profile icons
- Wallet redefined: virtual balance is funded by a **real-money purchase**
  (nominal amount → fixed virtual money), not a free starting balance
- Updated: REQUIREMENTS.md (new Nav, Home, Wallet sections; Market/Forex
  segment split), ARCHITECTURE.md (shell/home/wallet feature folders, trading
  restructured into market sub-segments), PAPER_TRADING_FEATURES.md (wallet
  purchase endpoints, per-segment order fields, TradingView chart note)
- Still no code written — next step is Phase 1, starting with the nav shell
  (bottom nav + dynamic top bar) since every screen depends on it

### [Project created] — YYYY-MM-DD
- Repo scaffolded per ARCHITECTURE.md
- Docs created: AGENTS.md, REQUIREMENTS.md, ARCHITECTURE.md, CONVENTIONS.md,
  PROGRESS.md, LEARNING_NOTES.md, PAPER_TRADING_FEATURES.md
- No code written yet — next step is Phase 1, starting with Auth screens
  (Login, Signup, OTP, Forgot Password)

<!--
Template for future entries — copy this block and fill in:

### [Short title of what was done] — YYYY-MM-DD
- What was built (be specific: file paths, screen/feature names)
- What's mocked vs real
- What's broken/incomplete
- Suggested next step
-->
