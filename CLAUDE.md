# Project: TFN (Trade For Nation)

A Flutter app to learn stock trading risk-free. Users get **virtual money** and
trade against **real stock market data** (via API). A Laravel backend (built
separately, not in this repo) tracks virtual balances, calculates gains/losses
against real prices, and serves courses, news, live calls and chat.

The app's pillars:
1. **Paper Trading** — virtual equity, futures, options, commodity and IPO
   trading, Angel One style. Forex stays removed. Equity is **back in scope**
   (decided 2026-11-21, after the backend built it) and **Market is a
   bottom-nav tab again** (centre slot: Home, Chat, Market, Courses, News).
   The backend plan is in `docs/paper-trading/` (7 phases; only Phase 1 is
   live). Build each phase against fixtures first, then switch to the live API.
   See REQUIREMENTS.md §2 and `docs/handoff/PAPER_TRADING_FEATURES.md`.
2. **Courses** — free and paid courses (video/document modules, exams,
   certificates), Razorpay payments. Real backend.
3. **News** — admin-approved image/description news. Real backend.
4. **Community Chat** — one global chat room gated by an admin access rule,
   realtime over Reverb. Real backend. See REQUIREMENTS.md §3.
Plus Live Calls (admin trading calls, realtime), Support tickets, Profile,
My Notes and a study streak.

## Stack
- Flutter 3.50.1, Dart 3.x (Android: Gradle 9.5, AGP 9.3.1, NDK pinned to 27)
- State management: **Riverpod** (see Conventions below)
- Backend: Laravel REST API + Reverb WebSocket (built by another developer)

## Where to look (read only what you need)

| Need to know...                                | Read this                                  |
|------------------------------------------------|--------------------------------------------|
| What features exist / current scope            | REQUIREMENTS.md                            |
| Folder structure and why                       | ARCHITECTURE.md                            |
| What's built, current status, history          | PROGRESS.md                                |
| The current redesign: steps and decisions      | REBUILD_PLAN.md                            |
| What the new design looks like                 | design_reference/README.md (+ screenshots) |
| Backend API — current, checked against the code | docs/backend/BACKEND_API_STATUS.md        |
| Backend API — full original guide (older)      | docs/backend/FLUTTER_APP_API_GUIDE.md      |
| Paper-trading backend plan (current, by phase) | docs/paper-trading/README.md (+ API_INDEX.md, PHASE_N files) |
| Paper-trading spec for the backend developer   | docs/handoff/PAPER_TRADING_FEATURES.md (older) |
| Admin panel (out of scope, reference only)     | docs/handoff/ADMIN_CRM_NOTES.md            |

When the two backend docs disagree, **BACKEND_API_STATUS.md wins** (its §12
lists the differences).

## Build Phases (say which phase you're in)
1. **All screens** — dummy/mock data only, no real logic
2. **Auth logic** — signup/login/OTP/forgot-password
3. **Courses logic** — purchase, progress, exams, certificates
4. **News logic** — fetch & display approved news
5. **Paper trading logic** — orders, virtual wallet, watchlist, portfolio
6. **Testing & polish** — real API wiring, deployment prep

Phases 2–4, Live Calls, Community Chat and Support are built against the real
backend. Paper trading is still UI-only. The redesign in REBUILD_PLAN.md is
polish on top of all of this, not a new phase.

## Commands
- Run: `flutter run`
- Test: `flutter test`
- Analyze: `flutter analyze`
- Build APK: `flutter build apk`

## Golden rule
Every function/widget must have a `///` doc comment explaining **what it does
and why**, since Srijit is learning Flutter by reading this code. Prefer
simple, readable code over clever one-liners.

## Conventions

### Why Riverpod
- Compile-time safe — mistakes get caught before running the app.
- No `BuildContext` needed to read state — fewer beginner bugs.
- Scales cleanly across many independent features without deeply nested widgets.

### Naming
- Files: lowercase with underscores (`login_screen.dart`). Screens end in
  `_screen.dart`, providers in `_provider.dart`, models in `_model.dart`,
  repositories in `_repository.dart`.
- Classes: PascalCase (`LoginScreen`, `StockModel`). Widgets shared across
  features go in `core/widgets/` and are prefixed `App` (`AppButton`).

### Comments
- Every function, widget and provider gets a `///` doc comment (what + why).
- For trickier logic (P&L maths, OTP checks), add an inline comment explaining
  the *reasoning*, not just what the line does.

### State (Riverpod)
- One provider file per logical piece of state — don't mix unrelated state.
- `NotifierProvider`/`StateNotifierProvider` for state that changes over time;
  plain `Provider` for read-only or derived values.
- Screens **watch** providers; they don't keep feature data in `setState`.

### Mock data
- Dummy data lives in `lib/mock_data/`, returned by repositories, so screens
  work the same way they will with the real API.
- When a feature gets real logic, remove its mock usage — no dummy fallbacks
  in production code.

### Formatting
- Run `flutter analyze` and `dart format .` before committing.
- Keep widgets small — if `build()` is over ~40 lines, extract a widget.

## Learning notes
When you introduce a concept for the first time (a new provider type, a new
package, a design pattern), explain it in that code's doc comment and in the
PROGRESS.md entry, so Srijit learns the *why*, not just the code. Covered so
far: Riverpod providers and why screens watch them; feature-first folders
(see ARCHITECTURE.md); the repository layer that keeps API calls out of the
UI; mock data in one place so swapping in the real API is a one-place change.
