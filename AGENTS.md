# Project: TFN (Trade For Nation)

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
4. **Community Chat** — user-created group chats, invite-by-username with 
   accept flow, mostly server-side logic (see REQUIREMENTS.md section 3 
   — still being scoped, several open questions pending)

## Stack
- Flutter 3.x, Dart 3.x
- State management: **Riverpod** (see CONVENTIONS.md for why + how)
- Backend: Laravel REST API (built by another dev — not in this repo)
- Local/dummy data during Phase 1 (see below)

## Where to look (read only what you need — don't load everything every session)
All of these live at the repo root, not under a `docs/` folder.

| Need to know...                          | Read this file              |
|-------------------------------------------|------------------------------|
| What features exist / current scope       | REQUIREMENTS.md              |
| Folder structure & why it's organized so  | ARCHITECTURE.md              |
| Naming rules, comment style, code style   | CONVENTIONS.md               |
| What's been built already / current phase | PROGRESS.md                  |
| Full paper-trading feature spec (for backend dev handoff) | PAPER_TRADING_FEATURES.md |
| "Why did we do it this way" explanations  | LEARNING_NOTES.md            |

## Build Phases (work ONE phase at a time — say which phase you're in!)
1. **All screens** — dummy/mock data only, no real logic
2. **Auth logic** — signup/login/OTP/forgot-password, replace dummy auth
3. **Courses logic** — purchase, progress, exams, certificates
4. **News logic** — fetch & display approved news
5. **Paper trading logic** — orders, virtual wallet, watchlist, portfolio
6. **Testing & polish** — real API wiring, deployment prep

Note: Community Chat is a newer feature not yet assigned to one of the 6 
phases above — its logic work will need a phase decision once open 
questions in REQUIREMENTS.md section 3 are resolved (post client 
discussion). For now, treat it as Phase 1 (UI only) like everything else.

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
