# TFN — Requirements

Status tags: `Not started` / `In progress` / `Done`
Phase tags tell the agent which build stage a feature belongs to.

---

## 0. Navigation Structure
**Phase: 1** — this is the skeleton every other screen sits inside, build this first.

### Bottom nav bar — 5 tabs
1. **Home** — quick-action blocks only (shortcuts to every other part of the
   app). No data/dashboard content here — keep it simple and fast.
2. **Community Chat** — a SINGLE GLOBAL public chat room, not private groups
   (see section 3 below — this changed significantly from the earlier design)
3. **Market** — paper trading for **Futures, Options, and Commodity**, plus
   **IPOs** (reinstated after a sudden further plan change — see section
   2a). Equity and Forex remain removed from scope by the client — see
   section 2's removal note (flagged for a client sanity-check before final).
   Below the shell's persistent top bar, Market now has its own internal
   header (search bar + pinned Orders/Portfolio buttons) — see section 2b.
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

- **Wallet** only appears on the **Market** tab
- **Profile** appears on every tab
- **Notification** appears on every tab EXCEPT Market

---

## 1. Authentication
**Phase: 1 (UI) → Phase 2 (logic)**

- Signup fields: mobile number (**with country code, required**), email
  (**no verification needed for email**), username, password
  - **Username must be unique** — app should suggest available alternatives
    if the entered username is already taken (like Instagram-style
    availability checking). Phase 1: just the input field. Phase 2: real
    uniqueness check + suggestions against the backend.
  - Phone OTP verification — **default OTP is `1111`** for now (mock, since backend isn't ready)
  - **Terms & Conditions checkbox required on BOTH the Signup page AND the
    Login page** (confirmed by client — not just Signup, both screens need it)
- Login: email OR phone number (with country code) + password
  - "Remember me" checkbox
  - Terms & Conditions checkbox (see above — required here too)
- Forgot password flow (reset via email or phone OTP):
  1. User enters email or phone number → submits reset request
  2. OTP verification screen (reuses the same OTP screen/component as
     signup — same mock OTP `1111`)
  3. Set New Password screen — New Password + Confirm Password, with a
     match check before allowing submission
  4. On success, user is returned to Login (with a confirmation message)
- Biometric login (fingerprint/Face ID) as a secondary login option after first successful login
- Status: `Not started`

---

## 2. Paper Trading (Market tab: Futures + Options + Commodity)
**Phase: 1 (UI) → Phase 5 (logic)**
Design reference: Angel One app. Full feature breakdown lives in
`PAPER_TRADING_FEATURES.md` (hand this file to the backend dev).

**Removed from scope (client discussion, 2026-08-03):** Equity and Forex
are no longer part of the app — not folded into another feature, genuinely
cut. Equity was a planning assumption (inferred from Angel One's typical
structure), never an explicit client requirement. Forex **was** an explicit
client requirement earlier in the project (it briefly had its own
bottom-nav tab before moving into Market) — its removal is a real scope
reduction, not a correction of an assumption.
**Flag: this needs a direct sanity-check with the client before being
treated as fully final.**

**IPOs reinstated (client discussion, 2026-08-03 — same day, a further
sudden plan change):** IPOs were cut in the removal note above, then added
back a short time later after another client plan change. IPOs are back
in scope as a sub-tab inside Market — see section 2a. Given IPOs have now
been added, removed, and re-added within the same short window, this area
is especially worth double-confirming directly with the client before
further build-out.

Segments (each needs its own instrument list + order flow, but share the same
order-type engine and virtual wallet), all inside the **Market** tab:
- **Futures**
- **Options**
- **Commodity**

Core features (apply across all 3 segments above) — full Angel One feature
parity, see `PAPER_TRADING_FEATURES.md` for complete detail:
- Order types: **Market, Limit, SL-Market, SL-Limit, Cover Order, Bracket
  Order (Robo), GTT, AMO, OCO**
- Product types: Intraday (MIS) and Delivery (CNC), with simulated leverage
  for intraday/cover orders
- Basket orders — place multiple instruments/orders in one go
- Chart view using **TradingView** charting for all segments
- Multiple, customizable watchlists per user
- Option chain view (Options segment) with Call/Put filter, strike prices, expiry selector
- Order Book + Position Book — separate from Portfolio/Holdings
- Portfolio/Holdings dashboard — shows virtual balance, current holdings, unrealized P&L
- Order history / trade book — full historical log
- Price alerts
- Real market graph & data via a market-data API (see Open Questions — this
  is a bigger open item than previously thought, see the cost-estimate
  conversation: Kite Connect cannot legally be used for this, a proper
  NSE/BSE-authorized data vendor is required instead)
- Status: `Not started`

**Confirmed order flow logic (from client's updated plan — backend-side,
but useful context for the app's expected behavior):**
- On buy: server checks the user has sufficient virtual balance before
  confirming the purchase; on success, balance updates and the trade is
  added to Portfolio/Orders
- Limit/Stop orders sit pending until the trading engine detects price has
  reached the specified level, then executes
- On sell: server checks the user actually holds the instrument and that
  any holding-period restriction has passed, calculates P&L based on
  original buy price vs. current/sell price, and updates balance + orders +
  portfolio accordingly

**Backlog (not part of the 6 build phases, discuss with team later):**
- Trade ideas / AI-based recommendations (Angel One's ARQ advisory equivalent)
- Option strategy builder (multi-leg strategies like straddles/spreads)

### 2a. IPOs (inside Market tab)
**Phase: 1 (UI) → Phase 5 (logic)** — confirmed as in-scope again by the
client ("there is ipos as well"), then briefly cut, then reinstated again
the same day (see the removal/reinstatement notes above) — no new detail
resolving the open questions below yet.

Unlike Futures/Options/Commodity, IPOs do **not** share the Buy/Sell
order-type engine (Market/Limit/SL/CO/BO/GTT/AMO) — applying for an IPO is
a separate "Apply" flow, not a trading order. It's grouped inside the
Market tab's sub-tabs (see section 2b) because that's where the client
placed it, not because it shares the trading engine.

**Open questions (resolve before building real logic):**
1. Does applying for an IPO use the same virtual wallet balance as other
   trading segments, or is it tracked separately?
2. Does TFN simulate the real IPO allotment process (oversubscription,
   lottery-based allotment), or simplify to "apply → guaranteed virtual shares"?
3. Is IPO data sourced from the same market-data API/vendor as regular
   instruments, or a separate feed?
4. Does a listed IPO instrument then behave like a regular tradeable
   holding afterward, or is it display-only?

For Phase 1, build IPOs as: a list of dummy IPOs (company name, price band,
lot size, open/close/listing dates, status: upcoming/open/closed/listed)
with a simple "Apply" UI.

---

### 2b. Market tab internal layout (confirmed structure)
Below the shell's persistent top bar (still Wallet + Profile), the Market
tab has its own internal header:
- A search bar (for finding instruments)
- Two round icon buttons beside the search bar: **"Orders"** and
  **"Portfolio"** — pinned/always-accessible, NOT part of the swipeable tabs
  below

Below that internal header, a horizontally swipeable slider tab selector
(same pattern as Courses' Explore/Purchased sub-tabs) switches between 5
sections, in this order: **Watchlist, Futures, Options, IPOs, Commodity**.

Watchlist only covers Futures/Options/Commodity instruments the user is
tracking — IPOs are not watchlist-able the same way (they aren't
continuously-traded instruments with a live price), and Equity/Forex are
gone entirely.

**Open question (needs client confirmation, do not assume an answer):** does
the "Orders" round button combine BOTH Order Book (pending/executed/
cancelled orders) AND Position Book (open intraday positions) into one
screen, or do they stay as two separate destinations?

---

## 3. Community Chat
**MAJOR CHANGE from the earlier design.** This is NOT private, user-created
groups with invite/accept anymore — it is a **single global public chat
room** that every eligible user posts into and sees the same feed.

**Phase: 1 (UI) → logic phase TBD**

Confirmed behavior:
- One global chat feed — not multiple groups, no invite system
- Every message shows the poster's name and timestamp, visible to everyone
  with access
- **Text only for now** — no images, stickers, or video attachments
- **Access is gated**: only users who have purchased a course get to post/
  view the live chat. Users without a course purchase see a prompt
  suggesting they purchase a course to unlock this feature instead of the
  chat itself
- **Admin moderation**: admin can delete any message and can block/unblock
  a specific user's access to the chat (a blocked user sees a "blocked"
  state instead of the chat)
- **Update mechanism**: this is simpler than true real-time — the client
  spec describes it as "a live chat but it is a simple form submission":
  posting a message is just a form submit to the backend/database, and the
  app polls/refreshes to pick up new messages "every second." This means
  the app-side implementation is much closer to **short-interval polling**
  than a WebSocket-based real-time system — worth confirming with the
  backend dev whether they'll build true real-time (WebSocket) or expect
  the app to poll on an interval, since this materially changes the Flutter
  implementation complexity.
- Status: `Not started`

**Previously-open questions — now resolved by the client's updated plan:**
- Group size limits → N/A, no groups anymore
- Leave/remove members → N/A, no groups anymore
- Media sharing → confirmed text-only for now
- Public vs private → confirmed global/public, not private groups
- Moderation → confirmed: admin can delete messages, block/unblock users

For Phase 1, build this as: a single scrollable message feed (dummy data,
sender name + timestamp + message text), a text input + send button, an
access-gated state showing an "unlock with a course purchase" prompt for
non-purchasers, and a "blocked" state UI (no real logic/backend polling yet).

---

## 4. Home
**Phase: 1 (UI only — this tab has no real logic beyond navigation)**

- Grid/list of 7 quick-action blocks: **Virtual Trading** (featured,
  full-width), **Courses**, **Live Calls**, **News**, **IPOs**, **Community
  Chat**, **Certifications** (the "IPOs" block was briefly removed, then
  restored the same day once IPOs were reinstated — see section 2's notes)
- Tap behavior:
  - Virtual Trading → switches to Market tab
  - Courses → switches to Courses tab
  - News → switches to News tab
  - Community Chat → switches to Community Chat tab
  - IPOs → switches to the Market tab and jumps straight to its IPOs
    sub-tab (see section 2b)
  - **Certifications → now fully scoped: navigates to a dedicated
    Certifications screen listing every course whose certificate has been
    admin-approved (see §6) — not the Purchased Courses sub-tab, and not
    every completed course, only ones actually cleared for download**
  - **Live Calls → now fully scoped (see new section 5a below) — should
    navigate to a real Live Calls screen, no longer a "Coming Soon" placeholder**
- No dashboards, balances, or data widgets here — keep it a pure launcher
- Status: `Not started`

---

## 5. Wallet
**Phase: 1 (UI) → Phase 5 (logic, same phase as paper trading since it feeds the virtual balance)**

- User pays a **nominal real-money amount** to purchase virtual trading
  money (this is how the virtual balance is funded)
- Payment via payment gateway (**Razorpay/Stripe**)
- Wallet screen shows:
  - Current virtual trading balance
  - Real-money transaction history (top-up purchases — separate from trade
    order history)
- Reachable from the Market tab's top bar only
- **New open question from client's updated plan:** when balance depletes,
  the app should suggest a top-up "with proper timing when it will be 0
  again (this time will also dynamic from the server, it can be updated)."
  This suggests the virtual balance may not be a simple one-time purchase —
  there may be a **recurring reset/cooldown mechanic** (e.g. balance resets
  to a baseline on a timer, configurable by admin) layered on top of the
  pay-to-top-up model. **This needs clarification before Phase 5**: does
  topped-up balance ever expire/reset on its own, or does the "timer" only
  refer to something else (e.g. a cooldown before a free/discounted top-up
  becomes available again)? Flag to client directly — this materially
  affects both the Wallet UI and the backend wallet logic.
- Status: `Not started`

---

## 5a. Live Calls (NEW — now fully scoped, no longer "Coming Soon")
**Phase: 1 (UI) → logic phase TBD**

- Admin posts business phone numbers under dynamic categories — e.g.
  Intraday, Short Term, Mid Term, Long Term, Forex, Commodity, Options
  (categories and numbers are both admin-editable/dynamic, not hardcoded)
- App displays these as a list/grid of cards, one per category, each with
  a "Call" button
- Tapping "Call" opens the phone's native dialer pre-filled with that
  category's number (does NOT place the call automatically — just opens
  the dialer, per standard phone-permission behavior)
- **Access gating**: only available to users who have an active course
  purchase, OR who have topped up their virtual wallet balance (exact
  threshold/condition unclear — flag to client: is ANY wallet top-up enough,
  or does it require a minimum balance/recent top-up?)
- For Phase 1: build with dummy categories + numbers, a "Call" button that
  actually does trigger the native dialer intent (this is fine to wire for
  real in Phase 1 since it's just a platform API call, not backend logic),
  and a locked/upsell state for non-eligible users
- Status: `Not started`

---

## 6. Courses
**Phase: 1 (UI) → Phase 3 (logic)**

- Browse/purchase courses (real money via payment gateway — **Razorpay/Stripe**)
- Course content types: video, text, document modules, and exams
- Multiple exams within a course
- Course progress tracking (% complete, module checklist)
- **Certificate generation requires ADMIN APPROVAL** — after a user
  completes a course, they do NOT immediately see/download a certificate;
  it only appears once the admin has approved it. Admin can also customize
  the certificate template.
- **Purchased courses are removed from the "Explore" tab entirely** and
  move to "Purchased Courses" — a bought course should not still appear in
  Explore alongside not-yet-purchased ones
- Ratings & reviews on courses
- Two sub-tabs: **Explore Courses**, **Purchased Courses**
- Status: `Not started`

---

## 7. News
**Phase: 1 (UI) → Phase 4 (logic)**

- News feed: video, image, or description-only posts
- News comes from TWO sources on the admin side: (1) a news API feed that
  admin reviews and approves, and (2) news the admin authors directly
  (video/image/text) — **this is an admin/backend distinction only; the
  app doesn't need to know or care which source a given news item came
  from, it just displays whatever the admin has approved/published**
- Search bar at the top of the News screen
- Below the search bar, dynamically-derived category shortcut chips + "All"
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
  chat activity (if applicable once real-time/polling is resolved)
- Notification icon in the top bar (Home, Community Chat, Courses, News —
  not Market, which has Wallet instead)
- Status: `Not started`

---

## 10. Admin CRM Panel (separate system — CONFIRMED out of scope for this project)
The client's updated plan revealed a full admin-side back-office panel
(admin login, course authoring, news approval, chat moderation, trading
oversight, Live Calls management). **Confirmed with Srijit: this is a
separate system, built by a different developer — NOT part of this
Flutter app's scope.**

Full detail is kept in `ADMIN_CRM_NOTES.md` purely as a **reference/
handoff document** — useful for understanding what the backend API needs
to support (e.g. certificate approval status, chat block/unban state,
course approval flags) since those admin actions affect what data the
Flutter app receives, even though the app never builds the admin UI itself.

---

## Open Questions (resolve before Phase 5 / before backend integration)
1. Market data vendor — Kite Connect cannot legally be used for public
   redistribution (confirmed via Zerodha's own FAQ). A licensed data vendor
   (e.g. TrueData, Global Datafeeds) is needed instead, which may require
   collecting PAN/KYC from every user — a real product decision, not just a
   cost line. Needs client discussion.
2. Are exams per-module or one final exam per course, or both?
3. Wallet package structure — fixed tiers or custom amount? Also now: does
   virtual balance reset/expire on a timer (see section 5)?
4. Can a user top up the wallet multiple times, or one-time only?
5. Live Calls access threshold — "purchased a course" OR "topped up wallet"
   — what exactly qualifies for the wallet-based path? (see section 5a)
6. Market tab's top bar has no Notification icon — confirm intentional.
7. Does the Market tab's "Orders" button combine Order Book + Position Book
   into one screen, or stay as two separate destinations? (see section 2b)
8. The Equity/Forex scope cut (see section 2) needs a direct sanity-check
   with the client before being treated as fully final.
9. IPO details — see section 2a.
