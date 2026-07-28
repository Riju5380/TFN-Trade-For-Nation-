# TFN — Requirements

Status tags: `Not started` / `In progress` / `Done`
Phase tags tell the agent which build stage a feature belongs to.

---

## 0. Navigation Structure
**Phase: 1** — this is the skeleton every other screen sits inside, build this first.

### Bottom nav bar — 5 tabs
1. **Home** — quick-action blocks only (shortcuts to every other part of the
   app). No data/dashboard content here — keep it simple and fast.
2. **Community Chat** — group chat between users (see section 3 below)
3. **Market** — contains ALL trading segments, following Angel One's layout
   as closely as possible:
   - Equity (cash) trading — buy/sell real listed stocks with virtual money
   - Futures trading
   - Options trading
   - Commodity trading
   - **Forex trading** — now a segment inside Market, not its own bottom-nav tab
   - **IPOs** — see section 2 for details
4. **Courses** — two sub-tabs: **Explore Courses** and **Purchased Courses**
5. **News** — news feed

### Top bar — dynamic per section (icons differ per tab, not universal anymore)
| Tab             | Icons shown                        |
|------------------|-------------------------------------|
| Home             | Profile, Notification, tab name    |
| Community Chat   | Profile, Notification, tab name    |
| Market           | **Wallet**, Profile, tab name       |
| Courses          | Profile, Notification, tab name    |
| News             | Profile, Notification, tab name    |

**This is a change from the earlier design** — Wallet and Profile were
previously both universal on every tab. Now:
- **Wallet** only appears on the **Market** tab (makes sense — it's the
  screen most tied to virtual trading funds)
- **Profile** appears on every tab
- **Notification** is new, appears on every tab EXCEPT Market

Note: Market's top bar has no Notification icon per this spec — flagged
here in case that was an oversight rather than intentional; worth a quick
double-check, since price alerts (a Market feature) would logically want a
notification entry point too. Not blocking — just confirm before Phase 5.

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
  3. **Set New Password screen** — New Password field + Confirm Password
     field, with a match check before allowing submission
  4. On success, user is returned to the Login screen (with a confirmation
     message), not into the app directly — a password reset should always
     end with the user logging in fresh, not auto-logging them in
- Biometric login (fingerprint/Face ID) as a secondary login option after first successful login
- Status: `Not started`

---

## 2. Paper Trading (Market tab: Equity + Futures + Options + Commodity + Forex + IPOs)
**Phase: 1 (UI) → Phase 5 (logic)**
Design reference: Angel One app. Full feature breakdown lives in
`docs/PAPER_TRADING_FEATURES.md` (hand this file to the backend dev).

Segments (each needs its own instrument list + order flow, but share the same
order-type engine and virtual wallet), all now inside the **Market** tab:
- **Equity** (cash stock buy/sell)
- **Futures**
- **Options**
- **Commodity**
- **Forex** — moved from its own bottom-nav tab into Market as a segment

Core features (apply across all 5 segments above) — full Angel One feature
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

### 2a. IPOs (new — inside Market tab)
**Phase: 1 (UI) → Phase 5 (logic)** — details still light, flagged for
client discussion. What's confirmed so far: IPOs live inside the Market tab.
**Open questions (resolve before building real logic):**
1. Does applying for an IPO use the same virtual wallet balance as other
   trading segments, or is it tracked separately?
2. Does TFN simulate the real IPO allotment process (oversubscription,
   lottery-based allotment) for educational realism, or is it simplified to
   "apply → guaranteed virtual shares at listing"?
3. Is IPO data (upcoming/ongoing/listed IPOs, price band, lot size) sourced
   from the same market-data API as regular instruments, or a separate feed?
4. Does a listed IPO instrument then behave like a regular Equity holding
   afterward (tradeable via the same order engine), or is it display-only?

For Phase 1, build IPOs as: a list of dummy IPOs (name, price band, open/close
dates, status: upcoming/open/closed/listed) with a simple "Apply" UI (no real
logic) — enough to demo the concept without committing to the above answers yet.

---

## 3. Community Chat
**Phase: 1 (UI) → logic phase TBD (this is a new feature, not yet assigned
to one of the original 6 phases — revisit phase numbering after the client
meeting, since this adds real scope)**

- Users can create **multiple chat groups**
- Users can invite other users to a group **by username**
- An invited user must **accept the invite** before the group chat is
  created / before they're added — this is a request/accept flow, not an
  instant add
- Real-time messaging between group members
- Since this involves real-time delivery, group membership, and invite
  state, **most of the logic lives server-side** — the Flutter app is
  largely a client for whatever the backend defines (confirm with backend
  dev what's needed: WebSocket/real-time channel, message history API,
  invite/accept endpoints, etc.)
- Status: `Not started`

**Open questions (mark as "discuss further" — Srijit noted more detail to come):**
1. Group size limits?
2. Can users leave a group / remove members? Who can (any member, or only
   the creator/admin)?
3. Media sharing in chat (images, links) or text-only for Phase 1 scope?
4. Is there a global/public chat in addition to private groups, or private
   groups only?
5. Moderation — can admin-side moderation remove messages/users, given this
   is a public-facing learning app?

For Phase 1, build this as: a list of the user's groups (dummy data), a
"Create Group" flow (name + invite by username, UI only), and a basic chat
screen (message bubbles, text input) with dummy messages — no real-time
logic, no actual invite/accept backend calls yet.

---

## 4. Home
**Phase: 1 (UI only — this tab has no real logic beyond navigation)**

- Grid/list of 7 quick-action blocks: **Virtual Trading** (featured,
  full-width), **Courses**, **Live Calls**, **News**, **IPOs**, **Community
  Chat**, **Certifications**
- Tap behavior:
  - Virtual Trading → switches to Market tab
  - Courses → switches to Courses tab
  - News → switches to News tab
  - Community Chat → switches to Community Chat tab (previously pointed to
    a placeholder "Coming Soon" route — now that Community Chat is a real
    bottom-nav tab, this should switch tabs like the others above, not push
    a separate route)
  - IPOs → now that IPOs live inside the Market tab, this should navigate to
    the Market tab's IPOs segment specifically (not the old "Coming Soon"
    placeholder)
  - **Certifications → navigates to Courses tab's "Purchased Courses"
    sub-tab** (previously pointed to a placeholder "Coming Soon" route —
    now resolved, since certificates are tied to purchased/completed courses)
  - Live Calls → still unresolved/not yet scoped, stays pointed at the
    shared "Coming Soon" placeholder screen for now
- No dashboards, balances, or data widgets here — keep it a pure launcher
- Status: `Not started`

---

## 5. Wallet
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
- **Reachable from the Market tab's top bar only** (this changed — Wallet
  is no longer a universal icon on every tab, see section 0)
- Status: `Not started`

---

## 6. Courses
**Phase: 1 (UI) → Phase 3 (logic)**

- Browse/purchase courses (real money via payment gateway — **Razorpay/Stripe**)
- Course content types: video modules, document modules
- Multiple exams within a course (per-module or final exam — confirm with backend dev)
- Course progress tracking (% complete, module checklist)
- Certificate generated + downloadable on course completion
- Ratings & reviews on courses
- Two sub-tabs: **Explore Courses**, **Purchased Courses** (Purchased
  Courses is also the destination for the Home screen's "Certifications"
  quick action — see section 4)
- Status: `Not started`

---

## 7. News
**Phase: 1 (UI) → Phase 4 (logic)**

- News feed: video, image, or description-only posts
- Only shows admin-approved news (approval happens server-side, app just displays)
- Search bar at the top of the News screen — filters the feed by
  title/description as the user types
- Below the search bar, a horizontally scrollable row of category shortcut
  chips (e.g. "RBI Policy", "IPO", "Forex"...) plus an "All" chip
- Categories are NOT a fixed/hardcoded list — they are dynamically derived
  from whatever categories are actually present in the current set of news
  returned by the server
- Push notifications for major/breaking news (optional toggle in profile settings)
- Status: `Not started`

---

## 8. Profile / Settings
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

## 9. Global App Features
- Dark/light theme (app-wide, toggle lives in Profile)
- Push notifications: price alerts, order execution, news alerts, community
  chat invites/messages
- Notification icon in the top bar (Home, Community Chat, Courses, News —
  not Market, which has Wallet instead) — opens a notifications list/inbox
- Status: `Not started`

---

## Open Questions (resolve before Phase 5 / before backend integration)
1. Which real market data API will be used? (e.g., Alpha Vantage, Twelve Data,
   Yahoo Finance API) — affects how PAPER_TRADING_FEATURES.md is finalized
   for the backend dev, and needs to cover equity + futures + options +
   commodity + forex + IPO data.
2. Are exams per-module or one final exam per course, or both?
3. **Wallet package structure** — are there fixed tiers (e.g., pay ₹99 → get
   ₹1,00,000 virtual money) or can the user enter a custom real-money amount?
   Assumed fixed tiers for now (easier for a learner-first payment flow) —
   confirm with the team.
4. Does Forex use the same virtual wallet balance as Equity/Futures/Options/
   Commodity, or a separate balance? Assumed **same wallet** across all
   segments for now — confirm this is correct.
5. Can a user top up the wallet multiple times (stacking virtual balance), or
   is it a single one-time purchase per package?
6. **IPO details** — see section 2a open questions above.
7. **Community Chat details** — see section 3 open questions above. This is
   the least-specified feature right now and likely needs the most
   discussion time in the upcoming client meeting.
8. Market tab's top bar has no Notification icon per current spec — confirm
   this is intentional (see section 0 note).
