# Project: TFN (Trade For Nation)

> The single entry point for this repo, for humans and AI agents alike.
> Claude Code loads this file automatically at the start of every session.

A Flutter app to learn stock trading risk-free. Users get **virtual money** and
trade against **real stock market data** (via API). A Laravel backend (built
separately) tracks virtual balances, calculates gains/losses against real
prices, and serves courses + admin-approved news.

The app has 4 pillars:
1. **Paper Trading** — virtual futures, options, commodity, and IPO
   trading (all inside the Market tab), Angel One style. Equity and Forex
   were removed from scope by the client; IPOs were removed then
   reinstated the same day — flagged pending a sanity-check, see
   REQUIREMENTS.md section 2.
2. **Courses** — paid courses (video/document modules + exams + certificate)
3. **News** — video/image/description news, admin-approved
4. **Community Chat** — a single global chat room, access-gated by an
   Admin-set rule, wired to the real backend (see REQUIREMENTS.md section 3)

Also built outside the 6 phases below: **Live Calls** (admin trading-call
feed, realtime) and **Support** (lead-capture tickets).

## Stack
- Flutter 3.x, Dart 3.x
- State management: **Riverpod** (see "Coding conventions" below for why + how)
- Backend: Laravel REST API (built by another dev — not in this repo)
- Local/dummy data during Phase 1 (see below)

## Where to look (read only what you need — don't load everything every session)
Core project docs live at the repo root; feature/API guides from the backend
live in `docs/`.

| Need to know...                                   | Read this file                     |
|---------------------------------------------------|------------------------------------|
| What features exist / current scope               | REQUIREMENTS.md                    |
| Paper-trading backend spec (for backend handoff)  | REQUIREMENTS.md → Appendix A       |
| Admin CRM panel notes (out of scope, reference)   | REQUIREMENTS.md → §11              |
| Folder structure & why it's organized so          | ARCHITECTURE.md                    |
| "Why did we do it this way" learning notes        | ARCHITECTURE.md → Learning notes   |
| Naming rules, comment style, code style           | this file → Coding conventions (below) |
| What's been built already / current phase         | PROGRESS.md                        |
| Full backend API contract (every endpoint)        | docs/FLUTTER_APP_API_GUIDE.md      |
| Courses / exams / certificates                    | docs/COURSES_GUIDE.md              |
| Payments (Razorpay)                               | docs/RAZORPAY_PAYMENT_GATEWAY_GUIDE.md |
| News                                              | docs/NEWS_GUIDE.md                 |
| Live Calls (API + app implementation)             | docs/LIVE_CALLS_GUIDE.md           |
| Community Chat (API + app implementation)         | docs/COMMUNITY_CHAT_GUIDE.md       |

## Build Phases (work ONE phase at a time — say which phase you're in!)
1. **All screens** — dummy/mock data only, no real logic
2. **Auth logic** — signup/login/OTP/forgot-password, replace dummy auth
3. **Courses logic** — purchase, progress, exams, certificates
4. **News logic** — fetch & display approved news
5. **Paper trading logic** — orders, virtual wallet, watchlist, portfolio
6. **Testing & polish** — real API wiring, deployment prep

Note: Community Chat, Live Calls and Support were never given a phase
number — each was built as soon as its backend contract arrived. See
PROGRESS.md for the current status of every phase.

⚠️ Always tell the agent which phase you're working in. Example prompt:
> "We are in Phase 1. Build only the Watchlist screen UI with dummy data.
> Do not add any state management or logic yet."

## Commands
- Install packages: `flutter pub get`
- Run: `flutter run --dart-define-from-file=otp_secrets.json` (MSG91 OTP keys;
  copy `otp_secrets.example.json` to create it)
- Test: `flutter test`
- Analyze: `flutter analyze`
- Build APK: `flutter build apk`

## Golden rule for the agent
Every function/widget must have a `///` doc comment explaining **what it does
and why**, since Srijit is learning Flutter by reading this code. Prefer
simple, readable code over clever one-liners.

## Coding conventions

### Why Riverpod (for context)
- Compile-time safe — mistakes get caught before running the app.
- No `BuildContext` needed to read state — fewer beginner bugs.
- Scales cleanly across many independent features (auth, wallet, courses, news)
  without deeply nested widgets, which is exactly what TFN needs.

### File naming
- All lowercase, words separated by underscores: `login_screen.dart`, `watchlist_provider.dart`
- Screens end in `_screen.dart`
- Riverpod providers end in `_provider.dart`
- Data models end in `_model.dart` (e.g., `stock_model.dart`)
- Repositories end in `_repository.dart`

### Class naming
- PascalCase: `LoginScreen`, `WatchlistProvider`, `StockModel`
- Widgets that are reusable across features go in `core/widgets/` and are
  prefixed `App` (e.g., `AppButton`, `AppLoader`) so it's obvious they're shared.

### Comments — REQUIRED for learning
Every function, widget, and Riverpod provider must have a `///` doc comment:

```dart
/// Builds the login form.
///
/// Shows email/phone + password fields based on [loginMethod].
/// Calls [onSubmit] when the user taps the login button.
Widget buildLoginForm(LoginMethod loginMethod, VoidCallback onSubmit) {
  // ...
}
```

For trickier logic (e.g. P&L calculation, OTP validation), add an inline
comment explaining the *reasoning*, not just what the line does:

```dart
// We check length == 4 here because OTP is currently mocked as "1111".
// This will be replaced by real OTP verification against the backend in Phase 2.
if (otp == '1111') {
  // ...
}
```

### State management rules (Riverpod)
- One provider file per logical piece of state (e.g., `auth_provider.dart`,
  `watchlist_provider.dart`) — don't cram unrelated state into one provider.
- Prefer `StateNotifierProvider` or `NotifierProvider` for state that changes
  over time (auth status, wallet balance, watchlist list).
- Prefer plain `Provider` for read-only/derived values (e.g., "total portfolio
  value" derived from holdings + prices).
- Screens should only ever **watch** providers, never hold their own
  `setState` for data that belongs to a feature.

### Mock data rule (Phase 1)
- All dummy data lives in `lib/mock_data/`.
- Repository classes return mock data in Phase 1, so screens are built the
  same way they'll work later.
- When a phase's real logic is implemented, delete the corresponding mock
  data usage in that repository — do NOT leave dummy fallbacks in production
  code.

### Formatting
- Run `flutter analyze` and `dart format .` before committing.
- Keep widgets small — if a `build()` method is over ~40 lines, extract a
  private widget or a separate file.
