# Project: TFN (Trade For Nation)

A Flutter app to learn stock trading risk-free. Users get **virtual money** and
trade against **real stock market data** (via API). A Laravel backend (built
separately) tracks virtual balances, calculates gains/losses against real
prices, and serves courses + admin-approved news.

The app has 3 pillars:
1. **Paper Trading** — virtual stock + forex trading, Angel One style
2. **Courses** — paid courses (video/document modules + exams + certificate)
3. **News** — video/image/description news, admin-approved

## Stack
- Flutter 3.x, Dart 3.x
- State management: **Riverpod** (see CONVENTIONS.md for why + how)
- Backend: Laravel REST API (built by another dev — not in this repo)
- Local/dummy data during Phase 1 (see below)

## Where to look (read only what you need — don't load everything every session)
| Need to know...                          | Read this file              |
|-------------------------------------------|------------------------------|
| What features exist / current scope       | docs/REQUIREMENTS.md         |
| Folder structure & why it's organized so  | docs/ARCHITECTURE.md         |
| Naming rules, comment style, code style   | docs/CONVENTIONS.md          |
| What's been built already / current phase | docs/PROGRESS.md             |
| Full paper-trading feature spec (for backend dev handoff) | docs/PAPER_TRADING_FEATURES.md |
| "Why did we do it this way" explanations  | docs/LEARNING_NOTES.md       |

## Build Phases (work ONE phase at a time — say which phase you're in!)
1. **All screens** — dummy/mock data only, no real logic
2. **Auth logic** — signup/login/OTP/forgot-password, replace dummy auth
3. **Courses logic** — purchase, progress, exams, certificates
4. **News logic** — fetch & display approved news
5. **Paper trading logic** — orders, virtual wallet, watchlist, portfolio
6. **Testing & polish** — real API wiring, deployment prep

⚠️ Always tell the agent which phase you're working in. Example prompt:
> "We are in Phase 1. Build only the Watchlist screen UI with dummy data.
> Do not add any state management or logic yet."

## Commands
- Run: `flutter run`
- Test: `flutter test`
- Analyze: `flutter analyze`
- Build APK: `flutter build apk`

## Golden rule for the agent
Every function/widget must have a `///` doc comment explaining **what it does
and why**, since Srijit is learning Flutter by reading this code. Prefer
simple, readable code over clever one-liners.
