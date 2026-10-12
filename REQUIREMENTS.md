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
| Market           | **Live Calls shortcut**, **Wallet**, Profile, tab name |
| Courses          | Profile, Notification, tab name    |
| News             | Profile, Notification, tab name    |

- **Live Calls shortcut** (added 17 Aug 2026) only appears on the **Market**
  tab, immediately to the left of Wallet — a quick way to jump to Live Calls
  (see section 5a) while looking at the market
- **Wallet** only appears on the **Market** tab
- **Profile** appears on every tab
- **Notification** appears on every tab EXCEPT Market

---

## 1. Authentication
**Phase: 1 (UI) → Phase 2 (logic) — signup/login/OTP/forgot/reset now wired to the
real backend per `docs/FLUTTER_APP_API_GUIDE.md`; biometric login still not built.**

- Signup fields: mobile number (**with country code, required**), email
  (**no verification needed for email**), username, password
  - **Username must be unique** — checked live against the backend's
    `GET /check-username` as the user types. That endpoint only returns
    available/taken (no suggestions), so the app generates its own 2–3
    `<username><digits>` alternates and checks each one, to still deliver
    the Instagram-style "suggest an alternative" behavior.
  - Phone OTP verification — verified for real against
    `POST /register/verify-otp`. The backend doesn't send OTPs by SMS yet
    (a `StubOtpProvider` writes them to its own server log instead — see
    `docs/FLUTTER_APP_API_GUIDE.md` §3), so during dev/testing the code must be
    read from the backend dev's log, not typed as a fixed mock value.
  - **Terms & Conditions checkbox required on BOTH the Signup page AND the
    Login page** (confirmed by client — not just Signup, both screens need
    it). Signup's checkbox maps to `POST /register`'s required
    `terms_accepted` field; Login's has no backend field to match — it's a
    client-side-only gate.
- Login: email OR phone number (with country code) + password
  - "Remember me" checkbox — controls whether the session survives an app
    restart (checked) or lasts only the current run (unchecked); the
    backend separately uses this same flag to pick a 90-day vs 3-day token
    lifetime (`POST /login`, see the API doc §4)
  - Terms & Conditions checkbox (see above — required here too)
- Forgot password flow (reset via email or phone OTP):
  1. User enters email or phone number → submits reset request
     (`POST /forgot-password/otp`)
  2. OTP verification screen (reuses the same OTP screen/component as
     signup) — there's no separate "verify code" endpoint for this flow, so
     the code is only actually checked in step 3, together with the new password
  3. Set New Password screen — New Password + Confirm Password, with a
     match check before allowing submission, then
     `POST /forgot-password/reset` (code + new password together)
  4. On success, user is returned to Login (with a confirmation message) —
     not automatically logged in
- Biometric login (fingerprint/Face ID) as a secondary login option after
  first successful login — deferred, not part of this pass
- **"Contact support" entry point on both the Login and Signup screens**
  (added 21 Aug 2026, see section 10) — reachable *before* the user can log
  in, e.g. "can't receive the signup OTP." Posts to the unauthenticated
  guest ticket endpoint; not tied to any account.
- Status: `In progress` — real API wired for signup/login/OTP/forgot/reset;
  biometric login `Not started`

---

## 2. Paper Trading (Market tab: Futures + Options + Commodity)
**Phase: 1 (UI) → Phase 5 (logic)**
Design reference: Angel One app. Full feature breakdown lives in
**Appendix A** at the end of this file (hand it to the backend dev).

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
parity, see Appendix A for complete detail:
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

## 3. Community Chat (UPDATED 20 Aug 2026 — real backend contract delivered, revised the
same day, then the app rebuilt against it — first time this section has been end-to-end `Done`)
This is a **single global public chat room** — not private, user-created groups with invite/
accept. Backend status: **✅ Complete**, fully documented in `docs/COMMUNITY_CHAT_GUIDE.md`
(also folded into `docs/FLUTTER_APP_API_GUIDE.md` §5.28–5.30 + §11). App status: **✅ Done** —
`lib/features/community_chat/` is wired to the real backend (REST backlog with cursor
pagination + the private per-user Reverb channel), replacing the Phase 1 dummy build; see
`docs/COMMUNITY_CHAT_GUIDE.md` Part B for the full implementation write-up and PROGRESS.md's
2026-08-20 entries for the changelog. No phase number was ever assigned — pulled forward and
built directly once the backend contract arrived, same precedent as Live Calls (§5a).

Confirmed behavior, per the real backend contract:
- One global chat feed — not multiple groups, no invite system. Every message shows the
  poster's name and timestamp.
- **Text only for now** — no images, stickers, or video attachments. Max 1000 characters/message.
- **Viewing and sending are gated by the same Admin-configurable rule** — if a user can't write
  to the chat, they can't view it either. The rule can require an active Course purchase and/or
  an active Paper Trading subscription, but it **defaults to "any logged-in user"** — so unless
  an Admin actively changes it, both viewing and sending are open. A user who doesn't currently
  meet the active rule gets a `403` on both `GET /chat/messages` and `POST /chat/messages`, with
  no field telling them which specific requirement they're missing.
- **Admin moderation** is mute/ban + hide/unhide, not delete/block-unblock:
  - Admin can **mute or ban** a specific user from *sending* (temporary with an expiry
    timestamp, or permanent) — a restricted user gets a `403` on send with no separate
    structured field for type/expiry, just status code + message text. Viewing is unaffected
    even while muted/banned.
  - Admin can **hide** a message (excluded from history and from every client going forward)
    and **unhide** it later — this replaces the old "delete" framing; a hidden message isn't
    destroyed, it's suppressed.
  - Admin maintains **block-word** (message rejected outright, `422`, never saved/broadcast)
    and **redact-word** (message sent normally but the matched word(s) come back as asterisks,
    no error, no flag) lists.
  - Users can **report** a message (`reason`, max 500 chars) — one-directional from the app's
    side, no status field; a report may or may not result in an Admin hiding the message. A
    user can't report their own message, the shared "TFN" system account's messages, or the
    same message twice.
- **Delivery is genuine real-time**, not polling: Laravel Reverb (Pusher-protocol), the exact
  same connection Live Calls (§5a) already uses. The realtime channel is **private, per-user**
  (`community-chat.user.{id}`, the same `/broadcasting/auth` handshake as Live Calls' private
  channel) — it started out as a public `community-chat.global` channel when only sending was
  gated, but had to move to a private per-user channel the moment viewing became gated too,
  since a public channel can't stop an ineligible client from just connecting to it directly.
  `GET /chat/messages` is the startup/reconnect backlog fetch (also `403` if excluded);
  `.chat.message.sent` / `.chat.message.hidden` / `.chat.message.unhidden` are the live events,
  delivered only to eligible users' channels. This resolves the polling-vs-WebSocket question
  the original ask below left open.

<details>
<summary>Superseded — original client ask, before the backend contract existed (kept for history)</summary>

**MAJOR CHANGE from the earlier design.** This is NOT private, user-created
groups with invite/accept anymore — it is a **single global public chat
room** that every eligible user posts into and sees the same feed.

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

**Previously-open questions — now resolved by the client's updated plan (at the time):**
- Group size limits → N/A, no groups anymore
- Leave/remove members → N/A, no groups anymore
- Media sharing → confirmed text-only for now
- Public vs private → confirmed global/public, not private groups
- Moderation → confirmed: admin can delete messages, block/unblock users

</details>

**Rebuilt 20 Aug 2026** — `lib/features/community_chat/` now matches the confirmed behavior
above: one admin-configurable rule gates view and send identically (via a real
`ChatEligibility` state, not a hardcoded course-purchase check), mute/ban and the access rule
are modeled as two independent states rather than one conflated "blocked" state, reporting is a
real long-press-to-report flow, and delivery is the real REST-backlog-plus-private-Reverb-
channel pattern (with cursor-based "load older" pagination and a 60s polling fallback while
disconnected). Full write-up in `docs/COMMUNITY_CHAT_GUIDE.md` Part B.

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

## 5a. Live Calls (UPDATED 17 Aug 2026 — backend rebuilt this as a structured trading-call feed, replacing the earlier admin message design; app-side logic now built the same day)
**Phase: not one of the 6 numbered phases — pulled forward and built directly
once the backend guide arrived, same as Auth/Courses/News were.**

Backend status: **✅ Complete** as of 14–15 Aug 2026, fully documented in
`docs/LIVE_CALLS_GUIDE.md` (also folded into `docs/FLUTTER_APP_API_GUIDE.md` §5.27 +
§10). App status: **✅ Complete** — `lib/features/live_calls/` is wired to the
real `GET /live-calls` backlog and the Reverb realtime socket (see
PROGRESS.md's 2026-08-17 entry). This is now a genuinely different feature
from the 08 Aug 2026 pivot described below the line — not just a wording
change:

- Admin posts a **Live Call**: a structured trading recommendation — symbol,
  exchange, segment (Equity/Futures/Options/Commodity/Currency), time frame
  (Intraday/Swing/Positional/Long Term), Buy/Sell action, entry/target/
  stop-loss prices, an optional risk level, description, and chart image —
  plus Options/Futures-only fields (strike price, option type, expiry date)
  and a validity window (today, or through a specific date). Posted either
  immediately or scheduled for later.
- Each call has a lifecycle: `active` → one of `target_hit` / `stop_loss_hit`
  / `expired` (auto, once validity passes) / `closed` / `cancelled` (both
  admin-only manual outcomes).
- **Delivery is two-part**: a REST backlog (`GET /live-calls`, fetched once
  on app start/resume) plus this app's **first real-time WebSocket
  connection** (Laravel Reverb, Pusher-protocol) for anything posted while
  the app is open — no polling once connected, with a documented reconnect/
  fallback-polling flow if the socket can't be reached (see
  `docs/LIVE_CALLS_GUIDE.md` §6).
- **Access gating is now formally server-computed** via each call's
  `audience` field — `all` / `paper_trading` (active Paper Trading
  subscription) / `course` (access to at least one course) /
  `paper_trading_or_course`. Eligibility is decided once, server-side, at
  the moment a call is published — the app never filters client-side, and
  never needs to re-check a call already delivered even if the user's
  access later lapses.
- **Built in the Flutter app** (17 Aug 2026): `lib/features/live_calls/`
  now has a `LiveCall` model matching the fields above, a repository
  combining the REST backlog with a Reverb socket subscription
  (`pusher_client_socket` — the official `pusher_channels_flutter` package
  turned out not to support a self-hosted host/port, only Pusher Cloud's
  `cluster`), and a card UI showing the full structured detail. There's no
  client-side lock/upsell screen anymore — an ineligible user's feed is
  just whatever the server actually sends them (possibly empty).
- Status: `Done` (both backend and Flutter side) — production Reverb
  connection values (key/host/port) are still the guide's local-dev
  defaults, pending the real values from the backend team (see
  PROGRESS.md's 2026-08-17 entry).

<details>
<summary>Superseded 08 Aug 2026 pivot (kept for history — no longer the design)</summary>

- Admin posts a message — a short **header** (title) plus a small
  **description** — to the Live Calls feed (previously this section
  described admin-managed phone-number categories with a "Call" button;
  the client changed the plan, and that phone-dial approach has been
  removed entirely, including the `url_launcher` dependency it needed)
- App displays these messages as a list, newest first, each showing the
  header, description, and the time it was published
- Access gating: only available to users who have an active course
  purchase, OR who have topped up their virtual wallet balance (exact
  threshold/condition unclear at the time — see the resolved note above:
  the backend's actual `audience` model has no wallet-top-up condition at
  all, only Paper Trading subscription and/or course access)
- For Phase 1: build with a handful of dummy messages (dummy header,
  description, published timestamp) and the existing locked/upsell state
  for non-eligible users — no real backend call yet

</details>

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
- **Selected category-chip text color fixed 17 Aug 2026** — same
  `onSurface` → `onPrimaryContainer` contrast fix as News' category chips;
  see §7 for the full explanation.
- **A module's "mark complete" checkbox is gated on actually consuming its
  content (added 17 Aug 2026, Done)** — previously it was tappable the
  instant the screen loaded, with no requirement to have opened a single
  video/PDF/note inside that module. Now the checkbox (and the "Mark
  module complete" button shown inside the video/PDF viewer screens) stays
  disabled until every openable content item in the module has been
  consumed: a video played to the end, a PDF scrolled to its last page, or
  a Notes item opened (text has no further "finished" concept). This is a
  client-side-only signal — the backend's `POST
  /courses/{id}/modules/{moduleId}/complete` (§5.20 of
  `docs/FLUTTER_APP_API_GUIDE.md`) itself is not gated on anything beyond
  course access, by design; the app enforces the "actually finish it
  first" rule itself. A small hint under the module's description explains
  why the checkbox is greyed out while content is still unconsumed.
- Status: `Not started`

---

## 7. News
**Phase: 1 (UI) → Phase 4 (logic) — pulled forward like Auth's Phase 2, once
`docs/NEWS_GUIDE.md` gave a verified backend contract.**

- News feed: image or description-only posts. **Video is confirmed never
  part of this feature** (Decisions Log item 18 in the backend guide) — the
  Phase 1 `NewsType.video` placeholder has been removed along with the
  scope note below.
- News comes from TWO sources on the admin side: (1) a news API feed that
  admin reviews and approves, and (2) news the admin authors directly
  (image/text) — **this is an admin/backend distinction only; the app
  doesn't need to know or care which source a given news item came from, it
  just displays whatever the admin has approved/published** (real, wired via
  `GET /api/v1/news`).
- Search bar at the top of the News screen — **confirmed scope for now**:
  filters only the article(s) already fetched/loaded, not the backend's full
  history, since there is no `?q=` search endpoint yet (would be a separate
  backend feature request).
- Below the search bar, category shortcut chips + "All" — **now backend-
  derived** via `GET /api/v1/news-categories`, not client-derived from the
  loaded article list. Selecting a chip always triggers a fresh fetch
  (`?category_id=`), never a client-side filter. **Selected-chip text color
  fixed 17 Aug 2026**: was `colorScheme.onSurface` (dark text in light
  mode, light text in dark mode) against the chip's `primaryContainer`
  fill — but that fill is itself a mid-dark green in light mode and a
  bright green in dark mode, the opposite of what `onSurface` assumes, so
  the text had poor contrast in both themes. Switched to
  `colorScheme.onPrimaryContainer`, the token actually designed as this
  fill's contrasting pair — light text in light mode, dark text in dark
  mode. Same fix applied to Courses' category chips (§6).
- Infinite scroll (paginated, 20/page) + pull-to-refresh, per the backend's
  Laravel paginator envelope.
- Push notifications for major/breaking news (optional toggle in profile
  settings) — **not part of this pass**; the backend guide explicitly has no
  push-related endpoints yet, this remains `Not started`.
- Status: `In progress` — real API wired for the feed + categories; push
  notifications `Not started`.
- Status: `Not started`

---

## 8. Profile / Settings
**Phase: 1 (UI) → spread across Phase 2–5 as each feature's settings get wired**

- Edit profile info
- Change password
- Biometric login toggle
- Push notification preferences (price alerts, order fills, news)
- Dark/light theme toggle
- **Haptic Feedback selector (added 17 Aug 2026, updated same day to a
  3-way System/On/Off picker, Done)** — same System/Light/Dark
  `SegmentedButton` shape as the theme toggle just above it, defaulting to
  System, controlling the light haptic tick played on bottom-nav tab
  switches (see section 9 for what "System" actually means here)
- Purchased courses / certificates list
- Logout
- Status: `Not started` (Haptic Feedback toggle done; everything else
  above still `Not started`)

---

## 9. Global App Features
- Dark/light theme (app-wide, toggle lives in Profile)
- **Tab-switch haptic feedback (added 17 Aug 2026, Done)** — a very light
  `HapticFeedback.selectionClick()` on every Home/Community Chat/Market/
  Courses/News bottom-nav tab switch. Picked in Profile (section 8) via a
  System/On/Off selector, defaulting to System. **System and On are
  functionally identical** — both make the call and let the OS decide
  whether to actually vibrate, since the platform haptic API already
  silently respects the phone's own system-level haptics/vibration setting
  on its own; there's no cross-platform way for the app to separately read
  that system setting and pre-empt the call the way `ThemeMode.system` can
  read the OS's light/dark preference. Only Off changes real behavior, by
  skipping the call outright regardless of the system setting. The 3-way
  UI exists anyway so this reads the same as the theme picker, not because
  System and On differ in what they do.
- **Live Calls unseen-call badge (added 17 Aug 2026, Done)** — a small
  notification dot appears on Home's "Live Calls" quick action and the
  Market tab's Live Calls top bar shortcut (section 0) whenever a call
  arrives over the realtime socket (section 5a) while the user hasn't
  opened the feed yet. Cleared the moment the Live Calls screen is opened.
- Push notifications: price alerts, order execution, news alerts, community
  chat activity (if applicable once real-time/polling is resolved)
- Notification icon in the top bar (Home, Community Chat, Courses, News —
  not Market, which has Wallet instead)
- **Support icon in the top bar (added 21 Aug 2026)** — sits immediately to
  the left of the Notification icon, on the same 4 tabs (Home, Community
  Chat, Courses, News) — not Market. See section 10.
- Status: `Not started` (haptics + Live Calls badge done; push
  notifications still `Not started`)

---

## 10. Support (added 21 Aug 2026 — backend built, Flutter app work not started)

A support ticket is a **lead-capture record** — who needs help, how to
reach them, and what about — not an in-app conversation. Once raised, a
human support team reaches out **outside the app entirely**: over WhatsApp
if the ticket's `channel` is `text`, or by phone if it's `call`. An earlier
in-app reply-thread design was built and removed the same day because it
duplicated the support team's existing WhatsApp/phone workflow — as a
direct consequence, **there is no reply/message endpoint at all**, and the
ticket detail screen must show only the ticket's own fields, never a chat
UI.

- **Channels:** `text` (support messages the ticket's phone number on
  WhatsApp) or `call` (support phones that number). Both require
  `subject`; `description` is optional either way.
- **Who can raise a ticket:**
  - Logged-in users use the authenticated endpoint — defaults to their
    verified account phone number, overridable per request.
  - Logged-out/guest users (stuck at registration/OTP, or who never
    started signing up) use a separate **unauthenticated** endpoint,
    typing their phone number directly — this is the "Contact support"
    link required on the Login/Signup screens (see section 1).
  - If a guest later registers with the same phone number, their earlier
    guest ticket(s) auto-attach to the new account server-side — no app
    action needed.
- **Lifecycle:** `open → in_progress → resolved → closed`, optionally
  assigned to a support team member — a purely read-only `status` field
  for the app to display; the app never changes it.
- **What the app needs to build:**
  1. A "Contact support" entry point reachable while logged out (Login/
     Signup screens or a persistent help link) — form: phone number,
     channel, subject, optional description → posts to the guest endpoint.
  2. A "Contact support" flow for logged-in users — same form minus the
     phone number by default (silently defaults to the account number,
     overridable).
  3. A ticket list/history screen for logged-in users.
  4. A ticket detail screen — subject, description, status, channel,
     contact number only. **No message thread, no reply button.**
  5. Error handling for validation failures and, on the guest form, a
     rate-limit (429) response.
- **What this deliberately does NOT do:** no WhatsApp Business API
  integration, no SMS-sending, no push notifications on status changes,
  no OTP verification on the guest form (deliberately low-friction, just
  rate-limited), no way to edit/cancel a ticket, no in-app visibility into
  *why* a status changed.
- Endpoints (all documented in `docs/FLUTTER_APP_API_GUIDE.md` §5.31–5.34):
  `GET /support-tickets`, `POST /support-tickets`, `GET
  /support-tickets/{id}` (all auth-required) and `POST
  /support-tickets/guest` (the one unauthenticated endpoint in the entire
  backend, rate-limited 5/min/IP).
- **Phase:** pulled forward and built directly against the real backend
  (21 Aug 2026), same as Live Calls (section 5a) / Community Chat — not
  one of the 6 numbered phases, no dummy-data step. App status: **✅ Done**
  — `lib/features/support/` (list/detail/raise-ticket screens, all 4
  endpoints wired), the Support top-bar icon, and the guest "Contact
  support" link on Login/Signup are all built.

---

## 11. Admin CRM Panel (separate system — CONFIRMED out of scope for this project)
The client's updated plan revealed a full admin-side back-office panel
(admin login, course authoring, news approval, chat moderation, trading
oversight, Live Calls management). **Confirmed with Srijit: this is a
separate system, built by a different developer — NOT part of this
Flutter app's scope.**

The admin-side notes below are kept purely as **reference/handoff** —
useful for understanding what the backend API needs to support (e.g.
certificate approval status, chat block/unban state, course approval
flags) since those admin actions affect what data the Flutter app
receives, even though the app never builds the admin UI itself. Source:
the "CRM Admin" rows of the client's updated project plan spreadsheet
(no longer kept in this repo).

### 11.1 Authentication
- Admin logs into the admin panel
- Admin can update their own admin-panel password
- Admin can create new admin accounts

### 11.2 Courses
- Admin creates courses: video, text, document modules, and exams
- Admin approves certificates after a user completes a course (and can
  customize the certificate template) — the app only ever shows a
  certificate once this approval has happened, see §6
- Payment gateway integration for real-money course purchases is
  admin-configured/monitored on the backend side

### 11.3 News
- News arrives from a news API feed; admin reviews and approves which
  items get shown in the app
- Admin can also author news directly (video/image/text)
- The app itself doesn't distinguish API-sourced vs admin-authored news —
  it just displays whatever's been approved/published (see
  §7)

### 11.4 Community Chat
- Admin has a live dashboard view of the global chat feed
- Admin can delete any message
- Admin can block/unblock a specific user's access to the chat
- Access to the chat itself is gated server-side to users who've purchased
  a course — the app just reflects whatever access state the backend
  reports (see §3)

### 11.5 Paper Trading (+ IPOs)
- Admin-side/engine responsibilities (not admin UI exactly, but
  backend/business logic the client's plan describes as part of this
  module): verifying sufficient virtual balance before a buy executes,
  running the trading engine that watches for limit/stop trigger prices,
  verifying holding + holding-period before a sell, calculating P&L and
  updating balance/orders/portfolio accordingly
- This logic is described in full app-facing detail in 
  §2 ("Confirmed order flow logic") and Appendix A.2 —
  captured here only because the client's plan surfaced it under the
  "CRM Admin" column, not because there's a distinct admin UI need beyond
  monitoring
- IPOs are in scope as a Market segment (see §2a)

### 11.6 Live Calls
- Admin dashboard lets admin post messages to the Live Calls feed — a short
  header (title) plus a small description each time (previously scoped as
  admin-managed phone-number categories with a "Call" button; the client
  changed the plan, so the phone-dial approach is no longer part of this
  feature)
- Each message shows the time it was published, in newest-first order
- Admin controls the access condition: available to users with an active
  course purchase, or who've recharged their virtual wallet (exact
  threshold still unclear — flagged as an open question in
  §5a / Open Questions #5)

---

## Open Questions (resolve before Phase 5 / before backend integration)
1. Market data vendor — Kite Connect cannot legally be used for public
   redistribution (confirmed via Zerodha's own FAQ). A licensed data vendor
   (e.g. TrueData, Global Datafeeds) is needed instead, which may require
   collecting PAN/KYC from every user — a real product decision, not just a
   cost line. Needs client discussion.
2. ~~Are exams per-module or one final exam per course, or both?~~ **Resolved
   12 Aug 2026** — confirmed by the backend: a course has exactly one exam
   (its Final Exam); per-module exams and multiple exams per course are not
   supported going forward (see `docs/FLUTTER_APP_API_GUIDE.md` §9.2).
3. Wallet package structure — fixed tiers or custom amount? Also now: does
   virtual balance reset/expire on a timer (see section 5)?
4. Can a user top up the wallet multiple times, or one-time only?
5. ~~Live Calls access threshold — "purchased a course" OR "topped up
   wallet" — what exactly qualifies for the wallet-based path?~~ **Resolved
   17 Aug 2026** — the backend's actual model has no wallet-top-up
   condition: eligibility is `all` / active Paper Trading subscription /
   course access / either of the last two, decided server-side per call
   (see section 5a, `docs/LIVE_CALLS_GUIDE.md` §5). The Flutter-side rebuild
   to match this is still outstanding.
6. Market tab's top bar has no Notification icon — confirm intentional.
7. Does the Market tab's "Orders" button combine Order Book + Position Book
   into one screen, or stay as two separate destinations? (see section 2b)
8. The Equity/Forex scope cut (see section 2) needs a direct sanity-check
   with the client before being treated as fully final.
9. IPO details — see section 2a.

---

## Appendix A — Paper Trading backend spec (for the backend developer)

Design reference: Angel One app — full feature parity across order types,
order/position book, watchlists, option chain, and alerts. Covers
**Futures, Options, and Commodity** paper (virtual) trading, plus **IPOs**
(A.11 — a separate Apply flow, not part of the shared order engine). Scope
status (Equity/Forex removed, IPOs reinstated) is in section 2 / 2a above.

### A.1 Virtual Wallet — funded by real-money purchase
- There is **no free starting balance**. Users buy virtual trading money
  with real money, via a payment gateway (Razorpay/Stripe — same one used
  for course purchases).
- Assumed one virtual wallet shared across ALL segments (Futures, Options,
  Commodity) — confirm with team, since section 2 flags this as an
  open question.
- Assumed **fixed purchase packages** (e.g., "Pay ₹99 → get ₹1,00,000
  virtual money") rather than a custom amount — confirm package tiers with
  the team before finalizing pricing/endpoints.
- Every purchase must be logged as a **wallet transaction** (separate from
  trade orders): amount paid (real money), virtual money credited, payment
  status (success/failed/pending), timestamp, payment method.
- Wallet balance must also update in real time as trades execute and as
  market prices move (for unrealized P&L on open positions).
- Confirm whether users can top up multiple times (stacking virtual
  balance) or only purchase once.
- **New open item from the client's updated plan:** when the balance
  depletes to zero, the app should prompt a top-up "with proper timing
  when it will be 0 again (this time will also be dynamic from the
  server, it can be updated)." This suggests a possible **recurring
  reset/cooldown mechanic** on top of the pay-to-top-up model, not just a
  one-time purchase — needs client clarification before this is built
  (see §5, Open Questions #3). Do not build backend
  logic against a specific interpretation until this is confirmed.

**Needed endpoints (suggested):**
- `GET /wallet` — current virtual balance + unrealized P&L
- `GET /wallet/packages` — list of available purchase packages (price → virtual amount)
- `POST /wallet/purchase` — initiate a purchase (returns payment gateway session/order)
- `POST /wallet/purchase/confirm` — confirm payment success (webhook or client callback) and credit virtual balance
- `GET /wallet/transactions` — real-money transaction history (distinct from `/orders` trade history)

---

### A.2 Orders — Buy & Sell

**Confirmed order flow logic (from the client's updated plan):**
- On buy: server checks the user has sufficient virtual balance before
  confirming the purchase; on success, balance updates and the trade is
  added to Portfolio/Orders
- Limit/Stop orders sit pending until the trading engine detects price has
  reached the specified level, then executes
- On sell: server checks the user actually holds the instrument and that
  any holding-period restriction has passed, calculates P&L based on
  original buy price vs. current/sell price, and updates balance + orders
  + portfolio accordingly
(see §2 for the app-facing version of this same flow)

Order types (must support ALL of these, across every segment — futures,
options, commodity):
- **Market order** — executes immediately at current market price
- **Limit order** — executes only when price reaches user-specified value or better
- **Stop-loss order (SL)** — two variants:
  - **SL-Market** — triggers a market order once the trigger price is hit
  - **SL-Limit** — triggers a limit order once the trigger price is hit
- **Cover Order (CO)** — a market/limit order that requires a compulsory
  stop-loss placed at the same time; typically offers higher intraday
  leverage in real trading apps (simulate the leverage multiplier virtually)
- **Bracket Order (BO) / Robo Order** — one order that bundles an entry +
  a target (take-profit) + a stop-loss together; closing either target or
  SL automatically cancels the other
- **GTT (Good Till Triggered)** — an order that stays active (no daily
  expiry) until a trigger price is hit, useful for "buy if it drops to X"
  style orders set far in advance
- **AMO (After Market Order)** — lets the user place an order while the
  market is closed; it queues and executes at the next session's open
- **OCO (One Cancels Other)** — two linked orders where execution of one
  automatically cancels the other

Order **validity/product type** (applies across Futures/Options/Commodity):
- **Intraday (MIS)** — position must be squared off same day, simulate
  higher leverage
- **Delivery (CNC)** — position held beyond the trading day, no extra leverage

**Basket orders** — user can add multiple instruments/orders into a single
basket and place them all at once (common in Angel One's app for placing
several trades together).

Each order needs:
- Instrument (futures contract, option contract, or commodity)
- **Segment**: `futures` / `options` / `commodity` — needed so the backend
  and app can filter/group orders, holdings, and history by segment
- Order type (market/limit/SL-market/SL-limit/CO/BO/GTT/AMO/OCO)
- Product type (intraday/delivery; margin conventions may differ per segment)
- Buy or sell
- Quantity (or lot size for F&O)
- Price / trigger price (for limit, SL, GTT, BO)
- Target price + stop-loss price (for Bracket Orders specifically)
- Status: pending, executed, cancelled, rejected, triggered (for GTT)
- Timestamp

Note: Futures and Options contracts will likely need extra fields beyond a
plain commodity instrument (expiry date, strike price, lot size, option type
call/put) — confirm exact contract data structure with the team before
backend implementation.

**Needed endpoints (suggested):**
- `POST /orders` — place an order (payload varies by order type — see above)
- `GET /orders` — list orders (with filters: status, date range, instrument, segment, order type)
- `DELETE /orders/{id}` — cancel a pending/GTT order
- `GET /orders/{id}` — order detail
- `POST /orders/basket` — place multiple orders together

---

### A.3 Order Book & Position Book
Angel One (and real trading apps generally) splits "my orders/positions"
into distinct views — replicate this structure:
- **Order Book** — every order placed today (or filtered by date), showing
  status: pending, executed, cancelled, rejected, triggered
- **Position Book** — currently open intraday positions with live
  unrealized P&L, separate from...
- **Holdings / Portfolio** — delivery positions carried beyond the trading
  day (see A.4 below)

**Needed endpoints (suggested):**
- `GET /orders/book` — today's/filtered order book
- `GET /positions` — open intraday positions with live P&L

---

### A.4 Holdings / Portfolio
- List of currently held futures/options/commodity positions (delivery, i.e.
  carried beyond the trading day)
- Per holding: quantity, average buy price, current market price, unrealized
  P&L (amount + percentage)
- Total portfolio value = virtual cash balance + value of all holdings

**Needed endpoints (suggested):**
- `GET /portfolio` — holdings list + summary totals

---

### A.5 Watchlists (multiple, customizable)
- User can create **multiple named watchlists** (not just one default list),
  matching Angel One's multi-watchlist behavior
- Add/remove/reorder instruments across any segment within a watchlist
- Watchlist items should show live-ish price + daily change (%)
- For Options specifically, support filtering a watchlist/option chain by
  **Call only / Put only**

**Needed endpoints (suggested):**
- `GET /watchlists` — list all of a user's watchlists
- `POST /watchlists` — create a new named watchlist
- `POST /watchlists/{id}/instruments` — add instrument to a watchlist
- `DELETE /watchlists/{id}/instruments/{instrumentId}` — remove instrument

---

### A.6 Option Chain (Options segment specific)
- Standard option chain view: strike prices down one axis, Call and Put data
  on either side
- Per strike: LTP (last traded price — virtual here), open interest (OI),
  implied volatility (IV) if the data source provides it
- Filter: Call only / Put only
- Expiry date selector (weekly/monthly expiries)

**Needed endpoints (suggested):**
- `GET /options/chain?symbol=X&expiry=Y` — option chain data for a given underlying + expiry

---

### A.7 Price Alerts & Notifications
- User can set a price alert on any instrument (e.g., "notify me when X
  crosses ₹500") — triggers a push notification
- Order-related notifications: order executed, order rejected, GTT triggered

**Needed endpoints (suggested):**
- `GET/POST/DELETE /alerts` — manage price alerts
- (Order/GTT notifications are typically pushed server-side when a status changes — coordinate delivery mechanism, e.g. FCM, with backend dev)

---

### A.8 Order History / Trade Book
- Full history of all past orders (executed, cancelled, rejected), beyond
  just the current day's order book
- Filterable by date range, instrument, segment, status, buy/sell

**Needed endpoints (suggested):**
- `GET /orders/history` (or reuse `GET /orders` with filters — backend dev's call)

---

### A.9 Market Data (Futures + Options + Commodity)
- Real-time (or near-real-time) price data + historical graph data
- App will use **TradingView**-style charting on the frontend, so OHLC candle
  data returned by the backend should be in a format TradingView's widget/
  library can consume
- Needed per instrument: current price, daily change %, OHLC candle data for
  charting, and basic company/contract/pair info
- **Data source not yet decided** — app team is evaluating market data APIs
  (e.g., Alpha Vantage, Twelve Data). Backend dev should confirm which
  provider they'll integrate with, since response formats differ.

---

### A.10 Forex — removed from scope
Forex was previously a confirmed segment inside the Market tab. It has now
been removed from scope entirely — see section 2's
removal note (flagged for a client sanity-check before final). No backend
work needed against this section.

---

### A.11 IPOs (inside Market tab)
This is the least-defined section so far — flagged for a client discussion
before finalizing backend work. What's confirmed: IPOs live inside the
Market tab as one of its 5 sub-tabs (positioned before Commodity — see
section 2b), and IPOs do NOT use the shared Buy/Sell order
engine from sections 2–3 above — applying is a separate "Apply" action.
Everything below is provisional.

- An IPO listing needs: company/issuer name, price band (min-max), lot size,
  open date, close date, listing date, status (upcoming/open/closed/listed)
- **Open questions (do not build backend logic against these until confirmed):**
  1. Does applying for an IPO deduct from the same virtual wallet balance as
     other segments, or a separate allocation?
  2. Should the app simulate real IPO allotment mechanics (oversubscription,
     lottery allotment), or simplify to "apply → guaranteed virtual shares"?
  3. Is IPO data sourced from the same market-data API as other instruments,
     or a separate feed/admin-entered data?
  4. Once listed, does an IPO become a normal tradeable holding via the
     standard order engine, or is it handled differently?

**Needed endpoints (suggested, subject to the above being resolved):**
- `GET /ipos` — list of IPOs with status filter (upcoming/open/closed/listed)
- `GET /ipos/{id}` — IPO detail (price band, lot size, dates)
- `POST /ipos/{id}/apply` — submit an application (payload/logic depends on
  Q1/Q2 above)

---

### A.12 Nice-to-have (backlog — not required for MVP, but part of Angel One's
full feature set; discuss with team whether to include for TFN)
- **Trade ideas / AI-based recommendations** — Angel One's ARQ advisory
  surfaces suggested trades; TFN could show simple "learning tips" or
  simulated recommendations instead, since real advisory has regulatory
  weight
- **Option strategy builder** — pre-built multi-leg option strategies
  (e.g., straddle, spreads) — Angel One does this via a partner (Sensibull)
- **Multiple technical indicators on charts** (Angel One offers 100+ via
  TradingView/ChartIQ) — TFN can lean on whatever indicator set the chosen
  charting library supports out of the box for Phase 1/5
- Both are backlog items — flag to the team as later enhancements, not
  part of the initial 6 build phases

---

### A.13 Summary table of suggested endpoints

| Endpoint                  | Method | Purpose                         |
|----------------------------|--------|----------------------------------|
| /wallet                    | GET    | Get virtual balance + unrealized P&L |
| /wallet/packages           | GET    | List real-money → virtual-money purchase packages |
| /wallet/purchase           | POST   | Start a wallet top-up purchase (real money) |
| /wallet/purchase/confirm   | POST   | Confirm payment, credit virtual balance |
| /wallet/transactions        | GET    | Real-money transaction history   |
| /orders                    | POST   | Place order (any type)           |
| /orders                    | GET    | List orders (filterable)         |
| /orders/{id}                | GET    | Order detail                     |
| /orders/{id}                | DELETE | Cancel pending/GTT order          |
| /orders/basket              | POST   | Place multiple orders together   |
| /orders/book                | GET    | Today's/filtered order book      |
| /orders/history             | GET    | Full historical order/trade log  |
| /positions                  | GET    | Open intraday positions + live P&L |
| /portfolio                 | GET    | Delivery holdings + summary       |
| /watchlists                 | GET/POST | Manage multiple watchlists      |
| /watchlists/{id}/instruments | POST/DELETE | Add/remove instrument in a watchlist |
| /options/chain              | GET    | Option chain for underlying + expiry |
| /alerts                     | GET/POST/DELETE | Manage price alerts       |
| /instruments/{symbol}/price | GET    | Current price + OHLC data        |
| /ipos                       | GET    | List IPOs (filter by status)     |
| /ipos/{id}                  | GET    | IPO detail                       |
| /ipos/{id}/apply            | POST   | Submit IPO application (provisional — see A.11) |

> This list is a starting point — the backend dev should adjust naming and
> structure to fit the Laravel project's existing API conventions.
