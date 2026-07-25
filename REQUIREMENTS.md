# TFN — Requirements

Status tags: `Not started` / `In progress` / `Done`
Phase tags tell the agent which build stage a feature belongs to.

---

## 0. Navigation Structure
**Phase: 1** — this is the skeleton every other screen sits inside, build this first.

### Bottom nav bar — 5 tabs (Angel One style)
1. **Home** — quick-action blocks only (shortcuts to every other part of the
   app). No data/dashboard content here — keep it simple and fast.
2. **Forex** — full forex trading section (its own nav tab since it's a
   distinct market from equities).
3. **Market** — contains three sub-sections, each following Angel One's
   layout as closely as possible:
   - Equity (cash) trading — buy/sell real listed stocks with virtual money
   - Futures trading
   - Options trading
   - Commodity trading
4. **Courses** — two sub-tabs: **Explore Courses** and **Purchased Courses**
5. **News** — news feed

### Top bar — dynamic per section
The top bar's content changes depending on which bottom-nav tab is active,
but two icons are **always present** on every tab:
- **Wallet** icon — opens the Wallet screen (balance + real-money transaction history)
- **Profile** icon — opens Profile/Settings

Since Wallet and Profile are reachable from every screen, they live outside
the 5 bottom-nav tabs as their own top-level routes.

---

## 1. Authentication
**Phase: 1 (UI) → Phase 2 (logic)**

- Signup: phone number (required) + email + username + password
  - Country code picker required for phone number
  - Phone OTP verification — **default OTP is `1111`** for now (mock, since backend isn't ready)
- Login: email OR phone number + password
  - Country code picker if logging in with phone
  - "Remember me" checkbox
- Forgot password flow (reset via email or phone OTP):
  1. User enters email or phone number → submits reset request
  2. OTP verification screen (reuses the same OTP screen/component as
     signup, since the UI is identical — same mock OTP `1111`)
  3. Set New Password screen — New Password field + Confirm Password
     field, with a match check before allowing submission
  4. On success, user is returned to the Login screen (with a confirmation
     message), not into the app directly — a password reset should always
     end with the user logging in fresh, not auto-logging them in
- Biometric login (fingerprint/Face ID) as a secondary login option after first successful login
- Status: `Not started`

---

## 2. Paper Trading (Market tab: Equity + Futures + Options + Commodity, plus separate Forex tab)
**Phase: 1 (UI) → Phase 5 (logic)**
Design reference: Angel One app. Full feature breakdown lives in
`docs/PAPER_TRADING_FEATURES.md` (hand this file to the backend dev).

Segments (each needs its own instrument list + order flow, but share the same
order-type engine and virtual wallet):
- **Equity** (cash stock buy/sell) — inside Market tab
- **Futures** — inside Market tab
- **Options** — inside Market tab
- **Commodity** — inside Market tab
- **Forex** — own bottom-nav tab (separate top-level section, same order
  engine as the segments above)

Core features (apply across all segments above) — full Angel One feature
parity, see `docs/PAPER_TRADING_FEATURES.md` for complete detail:
- Order types: **Market, Limit, SL-Market, SL-Limit, Cover Order, Bracket
  Order (Robo), GTT, AMO, OCO**
- Product types: Intraday (MIS) and Delivery (CNC), with simulated leverage
  for intraday/cover orders
- Basket orders — place multiple instruments/orders in one go
- Chart view using **TradingView** charting for all segments
- Multiple, customizable watchlists per user — not just one default list
- Option chain view (Options segment) with Call/Put filter, strike prices, expiry selector
- Order Book + Position Book (today's orders / open intraday positions) —
  separate from Portfolio/Holdings (delivery positions)
- Portfolio/Holdings dashboard — shows virtual balance, current holdings, unrealized P&L
- Order history / trade book — full historical log, not just today's
- Price alerts — notify when an instrument crosses a set price
- Real market graph & data via a market-data API (to be chosen — see Open Questions)
- Status: `Not started`

**Backlog (not part of the 6 build phases, discuss with team later):**
- Trade ideas / AI-based recommendations (Angel One's ARQ advisory equivalent)
- Option strategy builder (multi-leg strategies like straddles/spreads)

---

## 3. Home
**Phase: 1 (UI only — this tab has no real logic beyond navigation)**

- Grid/list of quick-action blocks that deep-link into every major part of
  the app (e.g., "Buy Stocks", "Forex", "Explore Courses", "News", "Wallet")
- No dashboards, balances, or data widgets here — keep it a pure launcher
- Status: `Not started`

---

## 4. Wallet
**Phase: 1 (UI) → Phase 5 (logic, same phase as paper trading since it feeds the virtual balance)**

- User pays a **nominal real-money amount** to purchase virtual trading
  money (this is how the virtual balance is funded — there is no free
  starting balance; see Open Questions for package structure)
- Payment via payment gateway (**Razorpay/Stripe** — same gateway used for
  course purchases)
- Wallet screen shows:
  - Current virtual trading balance
  - **Real-money transaction history** — every wallet top-up purchase (amount
    paid, virtual money received, date, payment status)
  - This is separate from the **trade order history** (see Paper Trading
    section) — one tracks real-money purchases, the other tracks virtual
    trades made with that money
- Reachable from the top bar (Wallet icon) on every screen
- Status: `Not started`

---

## 5. Courses
**Phase: 1 (UI) → Phase 3 (logic)**

- Browse/purchase courses (real money via payment gateway — **Razorpay/Stripe**)
- Course content types: video modules, document modules
- Multiple exams within a course (per-module or final exam — confirm with backend dev)
- Course progress tracking (% complete, module checklist)
- Certificate generated + downloadable on course completion
- Ratings & reviews on courses
- Status: `Not started`

---

## 6. News
**Phase: 1 (UI) → Phase 4 (logic)**

- News feed: video, image, or description-only posts
- Only shows admin-approved news (approval happens server-side, app just displays)
- Push notifications for major/breaking news (optional toggle in profile settings)
- Status: `Not started`

---

## 7. Profile / Settings
**Phase: 1 (UI) → spread across Phase 2–5 as each feature's settings get wired**

- Edit profile info
- Change password
- Biometric login toggle
- Push notification preferences (price alerts, order fills, news)
- Dark/light theme toggle
- Purchased courses / certificates list
- Logout
- Status: `Not started`

---

## 8. Global App Features
- Dark/light theme (app-wide, toggle lives in Profile)
- Push notifications: price alerts, order execution, news alerts
- Status: `Not started`

---

## Open Questions (resolve before Phase 5 / before backend integration)
1. Which real market data API will be used? (e.g., Alpha Vantage, Twelve Data,
   Yahoo Finance API) — affects how PAPER_TRADING_FEATURES.md is finalized
   for the backend dev, and needs to cover equity + futures + options +
   commodity + forex data.
2. Are exams per-module or one final exam per course, or both?
3. **Wallet package structure** — are there fixed tiers (e.g., pay ₹99 → get
   ₹1,00,000 virtual money) or can the user enter a custom real-money amount?
   Assumed fixed tiers for now (easier for a learner-first payment flow) —
   confirm with the team.
4. Does Forex use the same virtual wallet balance as Equity/Futures/Options/
   Commodity, or a separate balance? Assumed **same wallet** across all
   segments for now, since there's only one Wallet section in the nav —
   confirm this is correct.
5. Can a user top up the wallet multiple times (stacking virtual balance), or
   is it a single one-time purchase per package?
