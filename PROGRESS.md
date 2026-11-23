# TFN — Progress Log

> Add a new dated entry at the TOP of the Log at the end of every session
> (template at the bottom). Read this file right after CLAUDE.md to know what
> exists and what's next.

## Current status (2026-11-21)
- **Paper trading started** on branch `start-paper-trading`. Market is a
  bottom-nav tab again (5 tabs: Home, Chat, Market, Courses, News). Equity is
  back in scope. Backend plan: `docs/paper-trading/` — only Phase 1
  (foundation) is live; Phases 2–6 wait for the backend push. **Next:** the
  Phase 1 screens (subscribe/wallet gate, segment-driven Market tabs).

## Previous status (2026-11-20)
- **Redesign rebuild** (REBUILD_PLAN.md): Steps 1–7 done, including the new
  video player and document viewer, both checked on the emulator.
  **Next: Step 8** — verify every screen against `design_reference/` on the
  emulator and the phone.
- Toolchain: Flutter 3.50.1, Gradle 9.5, AGP 9.3.1, NDK pinned to 27, pdfrx
  capped below 2.7 (see the toolchain entry in the Log for why).
- Tests: all pass. Forgot password is phone-only (the backend has email OTP
  switched off); the old email-flow test was replaced by one that checks Email
  is dimmed, the notice shows, and the phone field is used.
- Backend reference: `docs/backend/BACKEND_API_STATUS.md` (20 Nov 2026). Its
  §12 lists where the live backend differs from the older guide.

## Overall Phase Status
| Phase | Description                            | Status       |
|-------|----------------------------------------|--------------|
| 1     | All screens, dummy data                | Mostly done — Order Book, Position Book, Portfolio and Option chain screens still outstanding |
| 2     | Auth logic (signup/login/OTP/forgot)   | Real API — MSG91 OTP never tested end to end; biometric login not started |
| 3     | Courses logic                          | Real API — browse, detail, rating, progress, exams, certificates, free enroll, Razorpay purchase; real Razorpay keys still pending |
| 4     | News logic                             | Real API — backend `image_url` bug for admin-uploaded images (see History); push notifications not started |
| 5     | Paper trading logic                    | Started 2026-11-21 — Market tab back in nav; Phase 1 screens next |
| 6     | Testing, real API wiring, polish       | Not started  |

**Not one of the 6 numbered phases:** Live Calls, Community Chat and Support
are all built against the real backend. Each was pulled forward as soon as
its backend contract arrived.

---

## Log

### Market tab redesign — calmer, broker-style look — 2026-11-23
- **Softer Buy/Sell and gain/loss colours:** a new `TradingColors` palette
  (`core/theme/trading_colors.dart`): sage green and clay red instead of the
  brand green and error red, with a lighter text variant for dark mode. Used for
  the BUY/SELL buttons (detail page and order ticket), price changes, P&L, bid
  and ask, order/trade sides, the ledger and the chart candles. Meaning never
  depends on colour alone (signs, arrows and words stay). A test checks the
  button text keeps enough contrast.
- **Account strip:** the balance is large plain type on a flat card with a
  hairline border; the quarter's time left is a small outlined tag; margin used
  appears only when some is held.
- **Header and tabs:** flat search field and round icon buttons with hairlines;
  market tabs are pill tabs (chosen tab in a soft tinted capsule, no underline).
- **Lists:** share, futures-underlying and watchlist rows are flat and dense with
  a hairline divider (no bordered cards); the market tag (EQ/FUT) is a quiet
  outline; the star is gold-toned.
- **Detail page:** symbol + market tag, big price in the text colour, the move
  as an arrow plus a signed figure (no filled chip), a flat stats box, and
  rounded, shadowless BUY/SELL buttons.
- **Checked on the emulator:** Equity list, Futures contract page and the muted
  chart/bid-ask colours. The enabled BUY/SELL fill could not be seen live (market
  closed, so the buttons were greyed) — only the palette values and a contrast
  test confirm them.
- **Learning note (design tokens):** colours with a MEANING (gain, loss, buy,
  sell) live in one small class rather than being picked from the theme in each
  widget, so the whole app can be re-tinted by editing one file.

### Paper trading Phase 3 — Futures — 2026-11-23
- **Built against** `PHASE_3_Futures.md`. Futures is switched ON on the server
  (the tab appeared on the emulator: BANKNIFTY, HDFCBANK, INFY, NIFTY, RELIANCE).
  The old mock futures list is gone (`mock_data/futures_contracts.dart` deleted).
- **Browse (6.1):** Futures tab = list of underlyings (`GET /underlyings`) →
  `/market/futures/:id?expiry=` with expiry chips and the contract for that
  expiry (`GET /instruments?segment=futures&underlying=&expiry=&type=FUT`) →
  the normal detail page (chart, bid/ask) which now also shows expiry, lot size
  and open interest. Market-closed text and the expiry-day note ("Only closing
  orders until 15:30", from 30 min before the close, expiry day only).
- **Order ticket (6.2):** a futures ticket counts **lots** (− / + stepper,
  "1 lot = 75 units", "2 lots = 150 units"), sends `lots` (shares still send
  `quantity`), shows contract value, **margin required** as the main cost and
  charges separately, and "This opens a short position" when the server says
  so. A freeze/max-size refusal is explained in lots ("50 lots (3750
  contracts)"). New refusal wording for expiry cut-off.
- **Positions (6.3):** futures rows read "2 lots (150)" (lot size is fetched
  once per contract, since positions carry contracts only), "Margin blocked",
  and a **risk badge** (OK / warning / critical, icon + words; `null` on a margin
  row is grey "Risk unknown (prices paused)" — never shown as fine).
- **Account (6.4, 6.6):** the Market header card shows "Margin used"; amber/red
  banner for `maintenance_status` warning/critical with a "View positions" link
  (also on the wallet screen); a negative balance shows "only close positions"
  and disables BUY on a share's detail (SELL stays on; the server enforces).
- **System-closed notice (6.5):** `position.closed` (plain event name, no dot)
  on the user channel → a persistent red banner above the Market tabs plus a
  snackbar, with "View trades" / "Dismiss". On app open (and after a socket
  re-connect) the trades list is read with `source=auto_square_off` and
  `source=expiry`; only trades newer than the last one shown are announced (the
  last id is kept on the device per user). The very first check only sets a
  baseline, so an old account is not greeted with old notices.
- **Tests:** 380 pass (37 new in `test/futures_test.dart`).
- **Checked live on the emulator:** underlyings list, expiry chip, contract row,
  detail page (expiry, lot size 30 for BANKNIFTY, OI, bid/ask, chart).
- **Not checked live yet** (market was closed, ~16:20 IST): placing a futures
  order, preview margin = `margin_blocked` after fill, closing, risk badges moving,
  a forced auto square-off notice, expiry-day cut-off, and the negative-balance
  state. These are the Done-when items for a market-hours session with the
  reviewer moving the mock price.
- **Not built:** the spot (index) price from `spot_instrument_id` on the
  `prices.index` channel; Buy is only blocked when the cash is negative — whether
  a SELL opens or closes is left to the server.
- **Limit:** the system-closed notice listens while the Market tab (its gate) has
  been opened this session, not from the very first screen after login.
- **Learning note (a screen that depends on another's data):** the contracts
  page gets only an id in its route, and finds the underlying in the cached
  `underlyingsProvider` list, so a route stays a plain string and a restart on
  that page still works.

### Equity list: all shares + last row clear of the nav bar — 2026-11-23
- **Fixed:** the Equity tab asked the server once and showed only the first 100
  shares. It now loads page by page (`pagedInstrumentsProvider`, built on the
  same `PagedListNotifier` as Orders/Trades) and fetches the next page as you
  near the bottom; a new search starts again from page 1. A switched-off
  segment still shows the calm "not available" note with no Retry.
- **Fixed:** the last row hid behind the floating nav bar and could not be
  tapped. Every Market list (Equity, Futures, Options, Commodity, IPO,
  Watchlist) now ends with `floatingNavClearance` (110 px) of bottom padding,
  defined next to `BottomNavBar`.
- **Admin note:** order expiry (e.g. when a pending limit order lapses) is set
  from the admin panel, so the app just shows whatever status the server sends.
- **Learning note (reuse):** instead of writing a second paging loop, the
  equity list reuses `PagedListNotifier` + `PagedListView`; only the row
  builder and padding are new.

### Phase 1 leftover (paper trading), chart upgrades — 2026-11-23
- **What:** four additions to the chart, all still on the detail page.
  1. **Zoom:** pinch with two fingers, mouse wheel, or the zoom +/- buttons;
     zoom is anchored on the point you pinch, and "Fit chart" resets it.
  2. **Indicators** (Indicators button → sheet): SMA 20, EMA 20, Bollinger
     (20, 2) drawn over the candles; RSI 14 and MACD 12/26/9 in panels under
     the volume (RSI has 30/70 guides; MACD has line, signal and histogram).
     The touch-and-hold readout also shows each indicator's value. Choices are
     shared with the full-screen page.
  3. **Bid / Ask / Spread** row under the price. The backend has no realtime
     channel for them, so the detail is re-read every 10 s while open.
  4. **Full-screen chart** (`/market/chart`): expand button opens it on the same
     interval; live price in the app bar; a rotate button locks landscape
     (restored on leaving). In landscape the layout compacts (one-row controls,
     one-line readout) and the RSI/MACD panels are dropped if they do not fit,
     with an on-chart hint saying so.
- **Maths** lives in `utils/indicators.dart` (pure functions, unit-tested:
  Wilder RSI, EMA seeded with an SMA, population std-dev for Bollinger).
- **Pinch** uses raw pointer tracking (`Listener`) rather than a scale gesture,
  so a one-finger vertical drag still scrolls the page.
- **Checked on the emulator:** bid/ask refresh, indicators sheet with SMA + RSI
  + MACD, full-screen page, landscape toggle and back to portrait. Pinch itself
  is covered by widget tests only (the emulator cannot do two-finger gestures).
- **Test lessons:** use `tester.view.physicalSize` (not `setSurfaceSize`) for
  anything that reads MediaQuery; pushed stream events need two pumps; the
  double-tap recognizer leaves a short timer, so pump 1 s at the end of drag tests.
- **Learning note (state read at tap time):** in the indicators sheet each tap
  reads the CURRENT provider state, not the value captured when the sheet was
  built; otherwise two quick taps overwrite each other.

### Phase 1 leftover (paper trading), chart and Day's Targets — 2026-11-23
- **What:** the detail page's "Chart (TradingView — Phase 5)" placeholder is
  replaced by a real candlestick chart plus a Day's Targets card, on live data.
  Chart: candles + volume bars, price axis (right), time axis (bottom), the
  interval chips the server allows (5m / 15m / 1D), a dashed last-price line
  and tag, drag sideways to scroll back, **touch and hold** to inspect one
  candle (open/high/low/close, volume, time), a divider with the date where an
  intraday chart crosses into a new trading day, and the newest candle follows
  the live price. The seven Day's Targets (R3…S3 and pivot) are drawn as dashed
  guide lines (a "Levels" chip hides them; a label is skipped when it would sit
  on the previous one) and listed in a card ("Based on 20 Nov"; "not available
  yet" on a 404 `no_previous_day_data`). They are visual only — they never
  place an order. Mock futures/options/commodity rows keep a small placeholder.
- **No charting package:** drawn by a ~200-line `CustomPainter`
  (`candle_chart_painter.dart`) instead of adding a dependency. This project
  runs on a very new Flutter, where third-party chart packages are the most
  likely thing to break, and a painter is short and readable. Revisit if we
  later need pinch-zoom, drawing tools or indicators.
- **Server quirk found:** candles requested with `to` in the future return
  completed sessions only and silently drop today (and `from` = today returns
  nothing). The window now ends TODAY. Reported in the backend findings of
  `docs/paper-trading/PHASE_2_TEST_REPORT.md` (item 6).
- **Also:** the detail page now watches its own segment's price feed (Riverpod
  shares the Market tab's subscription), so a detail page opened from anywhere
  stays live.
- **Checked live on the emulator:** 5m with today's session after Friday's close
  and the day divider, last-price tag following the live price, touch-and-hold
  readout of today's 9:15 candle, 1D with three months of candles, and the
  Day's Targets lines and card.
- **Not done:** drawing tools (pinch-zoom, indicators, bid/ask and the
  full-screen chart were added in the next entry).
- **Learning note (CustomPainter):** a `CustomPainter` is a class with one
  `paint(canvas, size)` method; you turn data into pixels yourself (a price →
  a y coordinate, a candle index → an x coordinate). Keeping the DRAWING
  (painter) separate from the INTERACTION (the widget: scrolling, touch) and
  from the MATHS (pure functions in `chart_series.dart`) makes each easy to
  test and read.
- **Tests:** `chart_test.dart` (24 tests: chart maths, parsing, requests, and
  the widget — intervals, readout, scroll, touch-and-hold, live tick, empty,
  error+Retry, targets, Levels chip, placeholder); all 295 pass.

### Fix: a sent chat message appeared twice — 2026-11-23
- **Symptom:** sending a message in Community Chat showed it twice.
- **Cause:** a side effect of making chat realtime work (previous entry). The
  server publishes `chat.message.sent` while it is still handling the send
  request, so the push reaches the app BEFORE the HTTP response. The realtime
  handler added the message (de-duped by id), then `sendMessage` added the same
  message again unconditionally. The old code assumed the response always came
  first — true only while realtime never worked.
- **Fix:** `sendMessage` now adds the sent message only if a message with that
  id is not already in the list (both orders are now safe).
- **Tests:** two regression tests (push before the response, push after it);
  the "before" one fails on the old code (2 copies, expected 1). The fake chat
  repository gained `echoBeforeResponse` to reproduce the server's order. All
  271 pass.
- **Learning note:** when a second path (realtime) starts delivering something
  an existing path (the HTTP response) also delivers, make BOTH idempotent —
  de-duplicate by id wherever the data enters — instead of assuming an order.

### Realtime event names: Live Calls and Community Chat — 2026-11-23 — FIXED, LIVE CHECK PENDING
- **What:** removed the leading dot from the four event names these features
  bound: `live.call.posted`, `chat.message.sent`, `chat.message.hidden`,
  `chat.message.unhidden` (now named constants `liveCallPostedEvent`,
  `chatMessageSentEvent`, …). The backend confirmed it sends every event under
  its plain name; the dot is only a Laravel Echo (JavaScript) convention. A
  Pusher-protocol client binds the string as given, so the dotted names matched
  nothing — which is why both features only ever worked through their polling
  fallback. The polling fallback is unchanged.
- **Verified so far:** tests (`realtime_event_names_test.dart`) prove both
  repositories subscribe under the plain names and turn a pushed payload into a
  `LiveCall` / `ChatMessageSent` / `ChatMessageHidden` / `ChatMessageUnhidden`,
  and that the old dotted name delivers nothing. A standalone probe confirmed
  the test account can authenticate and subscribe to
  `private-live-calls.user.3` and `private-community-chat.user.3` on production.
- **Still to do (with the backend developer):** the real end-to-end check.
  Open the Live Calls screen, they publish a call (Publish Now, audience All
  Users) → it should appear within 1–2 s with no refresh; then open Chat, they
  post as TFN, then hide and unhide it → appears / disappears / reappears live.
  If one fails, note which event and roughly when.
- **Tests:** 5 new; all 269 pass.

### Phase 2 "Done when" run on the live server — 2026-11-23
- **What:** ran the PHASE_2 §8 checklist with real orders (app screens, plus
  the API for server-only checks) and wrote the Pass/Fail report with
  screenshots for the backend developer:
  `docs/paper-trading/PHASE_2_TEST_REPORT.md` (+ `phase2-screenshots/`).
- **Result:** 6 PASS, 3 PARTIAL, 1 NOT TESTED, 1 IN PROGRESS. New this run, all
  live: short sell (margin in the preview and blocked after, SHORT row with the
  right loss sign), Square off all with a long + a short ("Closed 2 positions",
  margin released), same-`client_order_id`-twice returns the same order,
  refusal payloads (`insufficient_funds`, `exceeds_freeze_quantity`,
  `invalid_price` range), cancel of a filled order, and the ledger chaining to
  the wallet to the paisa.
- **Open:** (a) item 11 — pending limit **order 21** (buy 1 ADANIENT @ ₹2,300)
  must be checked after 15:30 IST for `expired` and its ₹2,300 released;
  (b) item 10 and the short-selling-off half of item 4 need the admin to flip
  settings; (c) item 7 asks the backend whether the Positions tab should
  refresh on a timer (today it refreshes on the user's trades, `order.updated`,
  pull and resume — never continuously); (d) the rejection reasons not
  triggerable now (`market_closed` etc.) are covered by unit tests only.
- **Backend findings in the report:** equity `tick_size` `10.00` looks wrong;
  docs still show the old Reverb key and dotted event names; extra fields
  (`maintenance_status`, `liquidation_risk`) are present.
- **Tests:** one new (positions of a switched-off segment stay visible and
  closable); all 264 pass.

### Phase 1 leftover (paper trading), live prices — 2026-11-23
- **Why prices were not moving:** nothing subscribed to the price channels.
  Every screen showed the price from the moment it loaded. The socket was
  blocked on the Reverb key; with the correct key (see the realtime entry) it
  could be built.
- **What:** a shared price store (`priceStoreProvider`) fed by
  `private-paper-trading.prices.{segment}` (event `prices.updated`, plain
  name). The server pushes about one message every 2 s with a few dozen
  CHANGED prices (`id, ltp, ch, chp`); they are merged by instrument id. The
  Market gate subscribes for every enabled segment while the Market area is
  up and unsubscribes when it is not. The Equity list rows, the Watchlist
  rows, the instrument detail page (price, change, high, low) and the order
  ticket header all read from the store, and a row rebuilds only when ITS
  price changes (`select`). A tick overlays the REST snapshot through
  `Instrument.withLive`: it widens the day's high/low when the price goes
  beyond them and clears `isStale`, so a share that loaded with a stale price
  becomes tradable once ticks arrive.
- **Rules kept:** a stale or missing price shows "—" (never ₹0.00 or an old
  number as live); when a list reloads from REST its stored ticks are dropped
  so an OLD tick cannot hide a NEWER REST price; after a socket reconnect the
  store is emptied and the lists reload (ticks may have been missed).
- **Checked live on the emulator:** watching ADANIENT's detail page for ~16 s
  with no interaction, the price went ₹2710.00 (+1.00, +0.04%) →
  ₹2710.80 (+1.80, +0.07%).
- **Not done / by design:** positions and holdings still show the server's
  last price and P&L (the doc says the P&L must come from the server; mixing
  a live price with a stale P&L would confuse); no own "feed silent for N
  seconds → stale" timer (the socket has no `is_stale`; today we rely on the
  REST flag and `prices_status`); index prices (`prices.index`) are not shown
  anywhere yet; futures/options/commodity have only mock rows so their feeds
  carry nothing we show.
- **Learning note (a shared store):** when several screens show the same
  number, give it ONE home and let every screen read from it. A tick then
  updates everywhere at once, and `select` keeps each widget from rebuilding
  for other items' ticks.
- **Tests:** `live_prices_test.dart` (14 tests); all 263 pass. (Lesson from
  writing them: a pushed message needs two frames in a widget test — one to
  deliver it, one to rebuild.)

### Phase 1 leftover (paper trading), the real watchlist — 2026-11-23
- **What:** the Watchlist tab and the stars now use the server's watchlist
  (`GET/POST/DELETE /paper-trading/watchlist`) instead of the in-memory list
  that was seeded with made-up NIFTY/GOLD defaults. New: `WatchlistItem` model,
  `WatchlistRepository`, and a rewritten `watchlistProvider` keyed by the
  server's `instrument_id`. The Watchlist tab has loading / error+Retry /
  empty states, pull-to-refresh, client-side search, and shows **"Segment
  closed"** for an item whose market the admin switched off (it stays listed
  with no price).
- **Stars are optimistic:** the star flips at once and the request runs in the
  background; if the server refuses (list full → the server's own message,
  offline) it flips back and a message shows. A double tap on one star is
  ignored while its request is in flight.
- **Removed:** the fake seeded watchlist, `allInstrumentsProvider`,
  `equityInstrumentsProvider` and `lib/mock_data/equities.dart` (dead code once
  the Equity tab went live). The mock futures/options/commodity rows have no
  server id, so they show **no star** until their backend phases ship.
- **Checked live on the emulator:** the tab started empty (matching the server),
  starring ADANIENT put it on the server (`instrument_id` 2646) and in the
  Watchlist tab with its price, and unstarring from the Watchlist tab emptied
  the server list again.
- **Not done:** live price updates (rows show the price from the last fetch);
  a star on the instrument detail screen; the price channels.
- **Learning note (optimistic updates):** update the screen first, tell the
  server second, and undo if it says no. The app feels instant, and the undo
  path (plus a message) is what keeps it honest.
- **Tests:** `watchlist_test.dart` (14 tests) plus an updated
  `market_ui_test.dart`; all 249 pass.

### Phase 2 (paper trading), realtime — 2026-11-23 — WORKING LIVE (update after the correct key)
- **Resolved:** the backend developer gave the current public Reverb key,
  `3d0ea153c3cd2c5091bf` (the documented `6rlxnap…` is no longer valid). It is
  now the default in `reverb_config.dart`. Verified with a standalone probe
  (connect → private-channel auth → subscribe → the server pushes
  `order.updated` when an order is placed) and then **in the app on the
  emulator**: an order placed from outside appeared in the open Orders list by
  itself, and a limit sell that filled in the background showed the message
  "Limit order filled: sold 1 ADANIENT at ₹2,700.00." over the screen.
- **Bug found by the probe (fixed):** the event name on the wire is plain
  `order.updated`. The docs write `.order.updated` (leading dot) only for
  Laravel Echo; a Pusher-protocol client must use the plain name or it matches
  nothing. `orderUpdatedEvent` is now `'order.updated'`.
- **Same suspect elsewhere (NOT changed, untested live):** Live Calls
  (`.live.call.posted`) and Community Chat (`.chat.message.sent`,
  `.chat.message.hidden`, `.chat.message.unhidden`) still bind dotted names.
  BACKEND_API_STATUS §11.3 says "plain name in pusher client", so they probably
  need the dot removed too. They keep working through their polling fallback in
  the meantime. Verify with an admin-posted call / a chat message, then fix.

(The text below is the earlier entry for the same feature, written while the key was still rejected.)

### Phase 2 (paper trading), realtime `order.updated` listener — 2026-11-23 — BUILT, BLOCKED LIVE (superseded above)
- **What:** the app now listens on `private-paper-trading.user.{id}` for
  `.order.updated` while the Market tab is up with an active wallet
  (`paper_trading_realtime_provider.dart`, started by the Market gate). On each
  event it (1) updates the header money from the event's wallet block, (2)
  shows a message for background outcomes — limit order filled / expired /
  rejected, or a system trade (quarter end, auto square-off…) — through a new
  app-wide `showAppMessage` (root messenger key in `app.dart`), and (3) asks
  every open list to reload. A reconnect after a drop also reloads (missed
  events are not replayed). Repeated deliveries are announced once, malformed
  events are ignored.
- **Refresh tick:** lists no longer get invalidated (that flashed a spinner).
  `paperTradingRefreshProvider` is a counter; orders, trades, ledger,
  positions and holdings listen to it and reload in place. The ticket,
  square-off, cancel and the realtime handler all bump it.
- **Resume:** returning to the app now reloads open lists as well as the
  wallet, so fills that happened in the background show up without a socket.
  Verified live (external buy placed while the app was backgrounded appeared
  on return).
- **BLOCKER (backend):** the production Reverb server answers
  `{"code":4001,"message":"Application does not exist"}` for the documented
  app key `6rlxnap1ecklik2hsxig` — and for any other key, so the documented key
  is no longer the one production uses (rotated or never set; see the
  18 Aug 2026 incident note in FLUTTER_APP_API_GUIDE.md). Until the backend
  developer gives the current public `REVERB_APP_KEY`, no realtime feature can
  connect — the realtime listener here, Live Calls and Community Chat (those
  two fall back to polling). Confirmed with a standalone WebSocket probe, not
  just the app. Once the key is known, pass it with
  `--dart-define=REVERB_APP_KEY=<key>` (or change the default in
  `reverb_config.dart`) and re-run the live check: place an order from outside
  the app while Orders is open.
- **Config change:** `reverb_config.dart` defaults now match PRODUCTION
  (host `tradefornation.tech`, `wss`, port 443) like `ApiConfig.baseUrl` does.
  They used to be `localhost:8080`, so a normal build could never connect.
- **Tests:** `realtime_orders_test.dart` (11 tests, with a `FakeReverbSocketService`
  that is now part of the shared test overrides so no test opens a real
  socket); all 236 pass. The event → header/message/list path is covered
  with the fake; the live socket path is what is still unproven.
- **Learning note (refresh tick):** when many screens must reload because
  "something changed", a shared counter they listen to is simpler and smoother
  than invalidating each provider: the screens refresh in place and nothing
  needs to know which screens are open.

### Phase 2 (paper trading), Orders, Portfolio, Trades and Wallet screens — 2026-11-23
- **What:** the four list screens behind the Market header, all on the live
  API. (1) **Orders** (`/orders`): Pending · Executed · Cancelled · Rejected ·
  Expired tabs, pull-to-refresh, infinite scroll, Cancel with a confirmation
  (`cancel_not_allowed` → "Already filled or closed" + refresh), rejection
  reasons in words, a badge on system orders. (2) **Portfolio**
  (`/portfolio`): Positions (segment chips, the server's totals, Exit,
  Square off all with per-position failure messages, "—" for stale prices) and
  Holdings (no Exit). (3) **Trades** (`/portfolio/trades`): fills with cash
  effect, realised P&L and a date-range filter. (4) **Paper wallet**
  (`/paper-trading/wallet`, opened by tapping the Market balance card): the
  full breakdown plus the cash ledger.
- **How:** `PagedListNotifier` is one shared loader (paging, refresh, errors,
  401 logout) reused by orders, trades and the ledger; `PagedListView` is the
  matching widget. `PositionsNotifier` closes positions and reuses the same
  `client_order_id` when a request times out, so a retry cannot close twice.
  After any trade the lists are refreshed and the wallet is re-read quietly,
  because trades only return the cash figures (P&L and account value need the
  full wallet).
- **Checked live on the emulator:** Orders (empty Pending, Executed rows),
  Positions (a freshly opened share with the server's figures), **Exit** (closed
  at a -₹0.20 P&L, snackbar shown, list emptied), Trades (4 fills) and the
  wallet + ledger (5 rows, signs and balances right).
- **Found:** the wallet screen showed a stale Account value after trades —
  fixed by the quiet re-read above and a refresh when the screen opens.
  `realized_pnl` in the positions totals can include an earlier closed trade's
  result on the same instrument (server semantics, shown as-is).
- **Not done:** the `order.updated` realtime listener (lists refresh on pull,
  on resume of a screen and after the user's own trades, but not live when a
  limit order fills in the background); live prices; the real watchlist; an
  "Orders" link from a share's detail screen; paging past the first 100
  shares. Also untested live: Square off all (only in widget tests), because
  the account has one share at most.
- **Learning note (shared paged list):** when three screens need the same
  behaviour (load page 1, load more on scroll, retry, log out on 401), one
  generic notifier plus one generic list widget beats three copies — each
  screen then only says how a row looks.
- **Tests:** `portfolio_screens_test.dart` (18 tests); all 225 pass.

### Phase 2 (paper trading), live Equity list + order ticket — 2026-11-23
- **What:** equity is switched on in the backend, so the Equity tab and the
  order ticket now run on the live API. (1) `Instrument` gained the server
  `id`, tick/lot size, `isTradable`, `isStale`, `isIndex` and a `fromApi`
  parser; the mock futures/options/commodity data is unchanged (it has no id,
  so it can never be traded). (2) The Equity tab loads
  `GET /instruments?segment=equity` with loading / error+Retry / empty /
  `segment_disabled` states; a stale price shows "—". (3) Searching asks the
  server, once, after a 400 ms typing pause (`debouncedMarketSearchProvider`).
  (4) The old mock order sheet is replaced by a real ticket: Buy/Sell,
  Market/Limit, quantity, limit price with a tick stepper, a live server
  preview, a result view (executed / pending / cancelled) and Cancel for
  pending limit orders. (5) Buy/Sell on the detail screen follow
  `orderBlockReason` (not tradable, index, segment off, market closed, prices
  paused) and show the reason.
- **Removed:** `order_entry_provider.dart` (mock ticket state, incl. the
  Intraday/Delivery choice, which the backend does not have) and
  `trading_enabled_provider.dart` (the global on/off switch is replaced by the
  per-share rule above).
- **Checked live on the emulator (with real orders, authorised by Srijit):**
  Equity lists real NSE shares; the ticket shows the server's preview; a
  market buy of 1 ADANIENT filled at ₹2,714.60 (preview said ₹2,714.30 — the
  live price moved, the server's fill is what counts); a limit buy at ₹2,500
  stayed pending with ₹2,500 held, and Cancel released it; a market sell
  closed the position at ₹2,713.80 with P&L -₹0.80. The server's wallet,
  positions, orders, trades and ledger all matched the app, and the balance
  ended at exactly ₹10,00,000 - ₹0.80.
- **Found:** the server enforces `tick_size` (ADANIENT = ₹10.00) on limit
  prices, so ₹2718.20 is refused with a bare `invalid_price`. The ticket now
  explains it ("Limit price must be in steps of ₹10.00"). The ₹10 tick itself
  looks like wrong backend data (real tick is ₹0.10) — ask the backend
  developer. Positions/wallet also now carry `liquidation_risk` and
  `maintenance_status` (futures phase); the app ignores them for now.
- **Not done:** the Orders book, Portfolio
  (positions/holdings/trades) and Ledger screens; the `order.updated`
  realtime listener; live price updates (no price channel yet, so prices are
  as of the last fetch); the real watchlist (the seeded fake one remains, and
  starring a live share does not show it in Watchlist yet); paging past the
  first 100 shares (search narrows instead).
- **Learning note (debounce):** waiting for a pause in typing before calling
  the server protects the 60-requests-a-minute limit. It is done on the search
  text itself, not by relying on provider disposal timing.
- **Learning note (a record as a family key):** `({segment, query})` compares
  by value, so the same search reuses its result.
- **Backend data note:** `tick_size` for equities comes back as `"10.00"`
  (e.g. ADANIENT) although prices have paise, so the limit stepper moves ₹10 a
  click. The app follows the server; worth asking the backend developer.
- **Tests:** new `order_ticket_test.dart`, `order_block_reason_test.dart`,
  `live_instruments_test.dart`; all 206 pass.

### Phase 2 (paper trading), data layer — 2026-11-23
- **What:** the groundwork for the equity order engine, built against the
  live API (no screens yet). (1) The wallet model has the five new Phase 2
  fields and the Market header card now shows `available_balance`. (2) The
  wallet is re-read whenever the app returns to the foreground, so a user an
  admin granted access to gets in on reopen (access is decided from
  `is_active` only). (3) New models for orders, trades, positions, previews,
  the cash ledger and paged lists, plus `OrderRejection`, which turns each
  backend `reason` into friendly text. (4) `PaperTradingRepository` covers all
  11 Phase 2 endpoints; `ApiClient` gained `delete`.
- **Checked live (23 Nov):** wallet, positions, holdings, orders, trades,
  ledger and preview all answer in the documented shapes. Equity is still
  disabled on the server, so placing an order is untested — that waits for
  the backend developer to switch it on.
- **Not done:** the realtime 401 on `/broadcasting/auth` (handled inside the
  pusher plugin, so any non-200 already counts as "refused"); all screens;
  the `order.updated` listener; the fake watchlist is still seeded in memory.
- **Learning note (money as strings):** the backend sends most money as strings
  (`"2874.30"`) so no precision is lost; `parseMoney` turns them into numbers
  for display only. The app never computes fills, charges or P&L — the server
  does, and the app only formats the answer.
- **Learning note (idempotency):** every order carries a `client_order_id`
  UUID made once per user action. Retrying a timeout with the SAME id cannot
  create a second order.
- **Learning note (WidgetsBindingObserver):** `PaperWalletNotifier` listens to
  app lifecycle changes; on `resumed` it silently refreshes the wallet (no
  spinner, and a failed refresh never replaces a working screen).
- **Tests:** `test/paper_trading_engine_test.dart` (25 tests); all 176 pass.
- **Next:** order ticket (preview + place), then Orders, Portfolio, Ledger and
  the `order.updated` listener.

### Phase 1 (paper trading): segment-driven Market tabs + Equity — 2026-11-21
- **What:** the Market sub-tabs now come from `GET /paper-trading/segments`.
  Watchlist is always shown; Equity / Futures / Options / Commodity / IPOs
  appear only when the server says `enabled: true` (IPOs only if an enabled
  `ipo` row exists). A closed market gets a small "Closed" tag; `prices_status:
  paused` shows a "Prices paused" banner. If `/segments` fails or nothing is
  enabled, only Watchlist shows.
- **Equity** is a new tab (`equity_screen.dart`, `mock_data/equities.dart`,
  `MarketSegment.equity`). Like Futures/Options/Commodity it still uses MOCK
  data until the real instruments API is wired in.
- **Code:** `MarketTabKey` enum replaces the fixed tab numbers, so hiding a tab
  can't make a "jump to IPOs" request land on the wrong one.
  `segments_provider.dart` (+ `segments_repository.dart`,
  `segment_status_model.dart`) loads and exposes the tab list;
  `market_screen.dart` rebuilds its TabController when the list changes.
- **Tests:** `segments_tabs_test` (8) — parsing, all tabs, none enabled, no
  `ipo` row, fetch failure, Closed tag, paused banner, hidden-tab jump request.
  Fakes in `helpers/fake_paper_wallet.dart` enable every segment by default.
  151 pass.
- **Gotcha learned:** on Windows PowerShell 5.1, `Set-Content` without
  `-Encoding utf8` can corrupt non-ASCII characters (— ₹). Use the editor tools
  for files with such characters.
- **Still to do in Phase 1:** real instruments list + search (replacing mock
  data), instrument detail, charts, Day's Targets, live price channel, real
  watchlist, and refreshing `/segments` on app resume / every few minutes.

### Phase 1 (paper trading): subscription gate + pay flow — 2026-11-21
- **What:** the Market tab now checks `GET /paper-trading/wallet`. No active
  wallet → "Start paper trading" (or "Your quarter has ended" → Renew) with a
  button to `/paper-trading/subscribe`, which runs `POST /subscribe` → Razorpay
  Checkout → `POST /subscriptions/{id}/verify` and closes itself when the
  wallet turns active. Load failure → message + Retry.
- **Files:** `features/wallet/` — `models/paper_wallet_model.dart`,
  `models/subscription_order_model.dart`, `repository/paper_wallet_repository.dart`,
  `providers/paper_wallet_provider.dart`, `screens/paper_trading_subscribe_screen.dart`,
  `widgets/paper_trading_gate.dart`. Router wraps the Market branch in the gate.
- **Safety rule from the plan:** if verify can't reach the server AFTER the user
  paid, the notifier keeps that payment and "Retry" re-sends verify only —
  never a second subscribe (would charge twice).
- **Reused:** `ApiClient`, `RazorpayCheckoutService` (same as course purchase).
- **Tests:** `paper_wallet_test` (+ `helpers/fake_paper_wallet.dart`) covers
  parsing, every gate state, the happy path, cancel, and the verify retry.
  The two older tests that open Market now use an active fake wallet. 140 pass.
- **Not done yet (rest of Phase 1):** wallet summary card on the Market header,
  segment-driven tabs from `GET /segments` (incl. Equity), instruments list +
  search, instrument detail, charts, Day's Targets, live prices, real watchlist.
  Buy/Sell must be disabled ("Trading opens soon") in this phase — still TODO.
- **Learning note:** `ref.listen` fires only when a value CHANGES, so the
  subscribe screen can pop itself the moment the wallet becomes active without
  re-triggering for someone who was already active.

### Order types trimmed to what the backend supports — 2026-11-21
- **Why:** the backend confirmed Market + Limit now, SL/SL-M/GTT in Phase 6b
  (shipped switched off), and no CO/BO/AMO/OCO ever. See
  `docs/paper-trading/ORDER_TYPES_DECISION.md`.
- **Code:** removed Cover/Bracket orders, AMO and their fields from
  `order_entry_provider.dart` and `order_sheet.dart`. New
  `order_availability_provider.dart` decides what the order sheet shows:
  SL, SL-M and the GTT toggle stay hidden until Phase 6b is live.
- **Tests:** `market_ui_test` now picks Limit; new `order_availability_test`
  covers stop orders + GTT on, and Limit switched off. 129 pass.
- **Learning note:** a small `StateProvider` holding a "what is allowed" object
  lets the UI react to server switches without changing any screen code.

### Paper trading kickoff: Market tab back in the nav bar — 2026-11-21
- **Decisions:** Equity is back in scope; Market returns as a bottom-nav tab.
- **Docs added:** `docs/paper-trading/` (README, API_INDEX, PHASE_1_Foundation).
  PHASE_2–7 files are referenced but not received yet.
- **Code:** `app_router.dart` — Market is now shell branch 2 (centre), the
  standalone `/market` root route is gone; `bottom_nav_bar.dart` — 5 tabs with
  a candlestick icon. `/market/detail` stays a root route so it covers the bar.
- **Tests:** `shell_navigation_test` expects 5 tabs; `market_ui_test` opens
  Market by tapping the tab. All 127 pass; analyzer 0 errors/warnings.
- **Learning note:** a `StatefulShellRoute` branch keeps its own back stack per
  tab, so inserting a tab only means adding a branch AND a matching entry in
  the bar's tab list — their order must stay identical.
- **Still to do:** Equity sub-tab, segment-driven tabs from `GET /segments`,
  subscribe/wallet gate (Phase 1 screens).

### Polish: professional component sizing and one typeface — 2026-11-20
- **Why:** controls were oversized (app bar 76px, 52px logo, ~56px inputs and
  buttons, ~44px chips, 76px nav bar) and three font families (Hanken Grotesk,
  Inter, JetBrains Mono) made the UI look uneven.
- **Typeface:** Inter only. Headings are Inter 600/700 with slight negative
  tracking; the monospace labels are now plain Inter. Prices/numbers that used
  JetBrains Mono now use `FontFeature.tabularFigures()` (equal-width digits so
  columns line up — the professional way to get aligned numbers).
- **New sizes (in `app_theme.dart` + shared widgets):** app bar 64 (logo 40),
  page-title row 48, buttons/inputs 48 tall with radius 12, search icon 22,
  filter chips ~34 tall (row 44), segmented toggle ~40, bottom nav 64 with 24px
  icons and 11px labels, round icon buttons 40. Text scale: body 14, card
  title 16, screen title 20.
- **Cards:** radius 24/28 → 16, inner image/tile radius 20/18 → 14; course card
  hero 190 → 168 with tighter padding.
- Analyzer clean (only the existing `material.dart` deprecation info). All
  tests pass (the stale forgot-password-by-email test was rewritten for the
  phone-only flow).
- Not yet checked on a device — eyeball each screen for tight spots.

### Fix: opening a document showed a red error screen — 2026-11-20
- **Bug (reported by the owner):** tapping a PDF lesson showed "Null check
  operator used on a null value". Cause: the pdfrx pin to 2.6.6 (entry
  below). In 2.6.6 `PdfTextSearcher`'s constructor immediately reads
  `controller!.document`, but the viewer created it in `initState`, before
  the PDF had loaded (2.2.24 allowed that).
- **Fix:** `document_viewer_screen.dart` now creates the searcher in
  `_onViewerReady` (`_searcher` is nullable until then); the match painter
  and search UI handle "not loaded yet".
- Verified on the emulator: the PDF opens (header, page count, watermark,
  bottom bar) and search finds and highlights matches. Debugging tip:
  screenshots of course content are black because of the secure flag.

### Toolchain: Flutter 3.50.1 upgrade unblocked the Android build — 2026-11-20
- Developer Mode is now on, so the pdfium symlink blocker below is gone.
- Flutter had self-updated to **3.50.1**, which broke the build three ways:
  - Gradle 8.14 → **9.5.0**, AGP 8.11.1 → **9.3.1**, Kotlin 2.2.20 →
    **2.4.20** (Flutter's own template values). `app/build.gradle.kts`: dropped
    the `kotlin-android` plugin and `kotlinOptions`; uses
    `kotlin { compilerOptions }` like the template.
  - **NDK pinned to 27.0.12077973** (already installed). Flutter wants 28.2,
    which isn't installed; the build warns that six plugins prefer 28.2 but
    succeeds. If a plugin misbehaves, install NDK 28.2 and remove the pin.
  - **pdfrx pinned to 2.6.6** (`>=2.6.6 <2.7.0`). 2.2.24 no longer compiles
    under the new Dart; 2.7+ compiles C code on the host, so `flutter test`
    would need Visual Studio C++ tools on Windows.
- Flutter 3.50 asserts when a `ListTile` sits inside a coloured `Container`:
  the course-detail module card is now a `Material` (same look; the tap
  ripple shows now).
- Debug build installed and launched on the emulator; the owner checked the
  new document viewer. Tests: 126 pass, 1 stale (forgot password by email).

### Redesign rebuild, Step 7 (document viewer) — 2026-11-20 — DONE (build unblocked, see entry above)
- **Engine:** replaced `flutter_pdfview` (no text selection/search) with
  `pdfrx` ^2.2.24 (pdfium via `pdfium_flutter`). Removed the unused
  `flutter_pdfview` and `chewie` packages.
- **Features:** continuous scroll + pinch zoom; header with title, "Page N of
  M", PREMIUM badge, search, bookmark toggle; gold reading-progress line;
  search with orange match highlights and "Match 1 of 3 - page 1" with
  prev/next; bottom bar (prev / "Page N of M" pill / next / night mode);
  tapping the pill opens "All pages" - numbered thumbnails, a Bookmarked
  filter and a Highlights list; selecting text adds **Highlight** (4 colours)
  and **Note** to the native Copy/Select-all toolbar; highlights are saved in
  PDF coordinates (one rect per line, `mergeRectsIntoLines`) and redrawn at
  any zoom; notes appear in My Notes; resume on the last page
  (`StudyData.positions` `d<id>`); diagonal name+masked-phone watermark;
  night reading (colour matrix); screenshots blocked for course content;
  module marked "consumed" on reaching the last page. Bookmarks/highlights are
  off for certificate PDFs (no content id). State writes in `dispose` are
  deferred (same lesson as the video bug).
- New: `features/documents/` (highlight model, `DocMarksStorage`, provider),
  `widgets/document/` (pages panel, sheets).
- **Tests:** 126 pass, 1 stale (forgot password by email). New:
  `document_tools_test`, `fake_doc_marks`. The PDF viewer itself is NOT
  testable without the native engine and has NOT been run on a device.
- **BLOCKER:** the Android build fails on this Windows PC: `pdfium_flutter`'s
  `CMakeLists.txt:64` runs `file(CREATE_LINK ... SYMBOLIC)` and Windows refuses
  symlinks unless **Developer Mode** is on (Settings > System > For
  developers). Turn it on once, then rebuild. Until then the app cannot be
  built/installed with the new viewer; the emulator still has the previous
  build. If it still fails after that, the next suspect is the pdfium download
  (it downloaded fine) or NDK/ABI settings.

### Fix: video kept playing after leaving the player — 2026-11-20
- **Bug (reported by the owner):** going back without pausing left the video
  playing. Evidence: `dumpsys audio` showed a leaked, still-allocated
  AudioTrack from an earlier visit.
- **Root cause:** `VideoPlayerScreen.dispose()` saved the resume position and
  `StudySession.dispose()` flushed study time to Riverpod *before*
  `_controller.dispose()`. Changing provider state while Flutter is unmounting
  a screen makes listening widgets (Home's streak card) throw; the exception
  aborted `dispose()` so the player was never released.
- **Fix:** release the player first; defer every state write to a microtask
  after teardown (`StudySession.dispose` now schedules its last flush; the
  position save is deferred too); also pause when the app goes to the
  background (`didChangeAppLifecycleState`).
- **Also fixed:** the playback-speed sheet was clipped in landscape/fullscreen
  (1.25x-2.0x unreachable) - it now scrolls.
- **Regression test:** `study_session_test.dart` reproduces the throw with the
  old code (verified by temporarily restoring it) and passes with the fix.
  The document viewer shares `StudySession`, so it benefits too.

### Redesign rebuild, Step 6 (video player) — 2026-11-20
- **Why:** the owner found fullscreen playback left no way to take notes.
  The player is rebuilt from the photo reference (not Claude Design itself -
  not reachable from here).
- **Layout:** 16:9 video on black with back arrow, faint name+masked-phone
  watermark, centre rewind-10 / play-pause / forward-10, gold seek bar, time,
  speed chip and fullscreen button (controls auto-hide, tap to toggle).
  Below it: PREMIUM badge, lesson title, **Notes | Lessons** tabs, and the
  green "Mark module complete" button (hidden while the keyboard is open).
  Notes: tap a note to jump the video there, x to delete, box "Add a note at
  m:ss" with a green + button (saved to `features/notes/`, shows in My Notes
  and the Profile count). Lessons: the module's lessons; the playing one is
  highlighted; tapping another replaces the screen with it.
- **Fullscreen** (landscape, video only) is now a toggle, not a takeover:
  exit button / system back returns to the notes layout.
- **Also:** speed sheet (0.5x-2.0x), resume where you stopped (saved every
  5 s in `StudyData.positions`), study time counts only while playing,
  FLAG_SECURE blocks screenshots/recording on the player (native channel in
  `MainActivity.kt`, `ScreenProtection`) - NOTE this also makes emulator/adb
  screenshots of the player black.
- Replaced `chewie` in the player with custom controls (package still in
  pubspec, now unused). `lessonTarget()` is the shared "which screen opens
  this lesson" helper.
- Tests: 108 pass, 1 stale (forgot password by email). New:
  `lesson_player_test` (speed labels, watermark, lesson list, positions,
  notes panel). The video widget itself is NOT unit-tested (needs the
  platform player) and has not been seen on screen by me.
- **Next (Step 7):** document viewer - needs a PDF package with text
  selection/search; `flutter_pdfview` has neither.

### Fix: uploaded lesson videos did not open (the `video` block) — 2026-11-20
- **Bug (reported by the owner):** tapping a lesson video did nothing. Cause:
  the backend's AWS-HLS `video` block (BACKEND_API_STATUS §7.3, added 12 Oct)
  was never parsed - uploaded videos have `external_url: null`, so the lesson
  looked like it had nothing to open.
- **Fix:** `LessonVideo`/`VideoStatus` model; `ContentPayloadKind.video`; a
  ready video opens the player with the three CloudFront cookies joined into
  one `Cookie` header (`CourseContentArgs.headers` ->
  `VideoPlayerController(httpHeaders:)`); processing/failed/unavailable show a
  snackbar message; a video that fails to start shows an error instead of an
  endless spinner. A non-playable video no longer blocks "mark module
  complete" (`ModuleContent.canBeConsumed`).
- **Still to know:** per the backend doc, production returns
  `status: "unavailable"` until the AWS/CloudFront setup is finished, so such
  videos cannot stream yet whatever the app does. The app now says so. NOT
  verified against a real `ready` video. Not handled yet: re-fetching the
  course when the signed cookies expire (`expires_at`, ~180 min).
- Tests: 99 pass, 1 stale (forgot password by email). New: video-block
  parsing tests.

### Redesign rebuild, Step 5 (Profile, My Notes, Certifications, Live Calls, Support) — 2026-11-20
- **Profile:** new page - profile card (initials, name, @username, "Phone
  verified"), Courses/Certificates/Notes stat tiles, grouped sections (My
  learning, Account, Preferences with Appearance + Haptic feedback toggles,
  Help and legal), Log out, Delete my account. Shared `ProfileGroup`/
  `ProfileRow`/`ProfileStatTile` in `features/profile/widgets/`.
- **Backend gaps handled honestly (no endpoint exists for these):**
  Password row reuses the phone-OTP reset flow (`/forgot-password`); Delete my
  account explains it is handled by support and links to the Contact form;
  Privacy policy (`/privacy`) is a PLACEHOLDER document ("Coming soon") - the
  client must supply the real text in `legal_content.dart`.
- **Notes (new `features/notes/`):** `Note` model (video seconds or document
  page), `NotesStorage` (secure storage, on-phone only), `notesProvider`, and
  the real **My Notes** screen (search, grouped by course then lesson, delete
  x, "Copy all notes"). Nothing writes notes yet - the video player (Step 6)
  and document viewer (Step 7) will save into it.
- **Certifications:** TfnEmptyState + gold-outlined certificate cards.
  **Live Calls:** card rewritten to the new look (mono tags, large prices,
  green/red from the theme, status chip); new empty state. **Support:** new
  ticket cards/status pill/detail cards; `rejected` status (renamed from
  `closed` by the backend; both wire values map to it, label "Rejected").
- `TfnAppBar` gained `pageActions` (right end of the page-title row).
- **Tests:** 96 pass, 1 fails (stale "Forgot password by email"). New:
  `notes_test`, `fake_notes`; profile test rewritten (toggle widgets, stats).

### Redesign rebuild, Step 4 (Courses, News, Chat) — 2026-11-20
- **Courses tab:** search box, pill category chips, an Explore | Purchased(N)
  toggle (replaces the old TabBar; labels are now "Explore"/"Purchased"), and
  large `CourseCard`s built on the shared `CourseHero` (rings background when
  no thumbnail, category chip, gold PREMIUM badge, gold outline for paid
  courses). Purchased cards show "Continue learning" + a Lifetime/N-days chip.
- **Course detail:** picture hero with floating back button, gold rule,
  category tag, title, instructor row, duration/students/modules tiles,
  YOUR PROGRESS card with a working "Continue learning" button (opens the next
  unfinished module's first lesson via the new shared `openModuleContent`),
  "Rate this course" card (stars + Submit), About, Curriculum cards, Exam, and
  the Buy/Enroll bar (price now formatted `₹1,999`).
- **News tab:** search + pills + flat `NewsListTile` rows with dividers. The
  search hint is now "Search news" (the "loaded so far" note still shows while
  searching and more pages exist).
- **Chat locked view:** new look; now scrollable with bottom clearance for the
  floating nav (it could overflow on short screens before).
- New shared widgets: `TfnSearchField`, `TfnCategoryChipRow`.
- **Tests:** 88 pass, 1 fails. Fixed 4 stale old failures while updating them
  (course buy/enroll scrolled the wrong Scrollable; rating test expected filled
  stars and no Submit step; news test used the old chip/clear icon). The
  remaining failure is "Forgot password by email" - stale, because the email
  option on Forgot password is disabled in the UI.
- **Type-scale pass (owner asked for professional font sizes):** one scale in
  `app_theme.dart` - headlineLarge 28, headlineMedium 24, headlineSmall/
  titleLarge 20, titleMedium 16, titleSmall 14, bodyLarge 16 (also the text-
  field size), bodyMedium 14, bodySmall 12, labelLarge 15 (buttons), mono
  labels 12/11; line heights 1.25-1.5. Smaller overrides: app bar brand
  18/13, Home greeting 16 + name 30, pill chips 14, news row title 17.
  News detail now uses theme styles (24 headline, 16 body). OTP and Set New
  Password screens restyled to match the other auth screens (shared widgets,
  theme headings). System font scaling is respected but clamped to 0.9-1.3x in
  `app.dart`. Unused `NewsCard` deleted. Not tested at the 1.3x extreme.
- **Bug found by the owner on the emulator:** the "Submit" label on the Rate
  card was clipped. Cause: buttons forced to a fixed height (52/56px) shorter
  than the theme's padding + text (~58px). Fixed by removing the fixed height
  on the rating Submit, "Continue learning", the auth submit button and the
  Terms "I Agree" button. Lesson: don't hard-set button heights; size via the
  theme's padding.

### Redesign rebuild, Steps 1-3 (lost latest build recovered from device) — 2026-11-20
- **Context:** the newest source was lost (never committed). It is being
  rebuilt on branch `rebuild-new-design` from phone screenshots/photos and
  accessibility dumps in `design_reference/`, the plan and client change list in `REBUILD_PLAN.md`,
  and the backend doc `docs/backend/BACKEND_API_STATUS.md`.
  This is redesign/polish work on top of Phases 1-4, not a new numbered phase.
- **Toolchain:** the project's Android setup (Gradle 8.14, AGP 8.11.1) needs
  Flutter **3.35.7** (`C:\Users\sriji\dev\flutter-3.35.7`); the newer Flutter
  3.50.1 in `dev\flutter` refuses it. `pubspec.lock` was re-resolved under
  both (not tracked: `.gitignore` ignores `*.lock`), so some package versions
  differ from the lost build.
- **Step 1 (commit c958ea2):** new cream/deep-green/gold theme (dark palette
  is derived - the latest build's dark theme was never captured); shared
  widgets `tfn_round_icon_button`, `tfn_premium_badge`, `tfn_segmented_toggle`,
  `tfn_pill_chip`, `tfn_empty_state`, `tfn_section_label`; new top bar (logo
  tile, Support button, initials avatar) and floating 4-tab pill nav (Home,
  Chat, Courses, News). Market is no longer a tab; `/market` stays as a
  pushed route. `top_bar_config.dart` deleted.
- **Step 2 (commit 72b001b):** Login, Signup, Forgot password and Contact
  support restyled (logic unchanged); shared auth widgets; new public
  `/terms` page (`features/legal/`) with "I Agree". **Terms text is
  incomplete** - only sections 1-3 recovered from photos; client must supply
  the full wording in `legal_content.dart`.
- **Step 3 (uncommitted at time of writing):** new Home (greeting + streak
  chip, Continue learning, Courses for you carousel, streak card with
  "How your streak works" sheet and weekly-goal picker, four tinted tiles,
  Latest news, footer). New `features/streak/`: study time counted only while
  a video plays or a document is open (`StudySession`), 1 min = a study day,
  week = Mon-Sun, stored on the phone only (secure storage, no backend).
  Video/document screens feed it; opening a lesson records the "Continue
  learning" target. `/my-notes` is a ComingSoon placeholder until Step 5.
  Old `QuickActionBlock` and its Market/IPO links on Home removed (Market is
  not linked from the new Home).
- **Tests:** `flutter analyze` clean (2 pre-existing infos). `flutter test`:
  84 pass, 5 fail - the same 5 pre-existing failures as before (3 courses,
  1 news "Forex" chip, 1 forgot-password-by-email). New: `legal_ui_test`,
  `study_logic_test`, `helpers/fake_study.dart`; Home/shell/auth tests updated.
- **Not yet verified by me:** Step 3 on the emulator (the owner checked Home
  by hand). Nothing pushed.
- **Next:** Step 4 (Courses/News/Chat restyle), Step 5 (Profile, My Notes,
  Certifications, Live Calls, Support), Step 6 (video player: notes, tap-to-
  seek, resume), Step 7 (document viewer: search, bookmarks, night mode,
  highlights). Backend follow-ups to apply: `rejected` support status, chat
  send `201`+`data`, `stub_order_` payment guard, video `status` block.

---

## History (before the redesign rebuild, Jul–Aug 2026)

Condensed summary. The full, dated entries are in git history: `git log -p -- PROGRESS.md`.

### Project setup and planning (undated early entries)
- Repo scaffolded and the doc set created (AGENTS, REQUIREMENTS, ARCHITECTURE, CONVENTIONS, PROGRESS, LEARNING_NOTES, PAPER_TRADING_FEATURES).
- Wallet decision: the virtual balance is bought with a small real-money payment (nominal amount gives a fixed virtual sum), not a free starting
  balance.
- Angel One style trading scope written into the docs: Market/Limit/SL/CO/BO/GTT/AMO/OCO orders, MIS vs CNC, baskets, Order Book + Position Book,
  multiple named watchlists, option chain, price alerts. Trade Ideas/AI and an Option Strategy Builder were put in the backlog.
- Admin CRM panel (course authoring, news approval, chat moderation, Live Calls management) is a separate system built by someone else. It is out of
  scope here and is only described in `docs/handoff/ADMIN_CRM_NOTES.md` (2026-07-30).

### Navigation shell and theme
- Shell uses `StatefulShellRoute.indexedStack`, so each tab keeps its own navigation stack (2026-07-24). The final tab order is Home, Chat, Market,
  Courses, News. Forex lost its tab and Community Chat took its place (2026-07-28).
- The top bar reads its icons from `TopBarConfig` for each tab: Market shows Wallet + Profile (and later a Live Calls shortcut); the other tabs show
  Notification + Profile, plus Support on Home, Chat, Courses and News.
- Gotcha: because the shell uses an `IndexedStack`, every tab's screen and provider starts the moment the shell mounts. Any widget test that pumps the
  full `TfnApp` while logged in must override live-calls and community-chat (`liveCallsOverrides()`, `communityChatOverrides()`). Otherwise the test
  hits the real network or socket.
- Gotcha: a global provider that is only `ref.read` in a tap handler gets read before its stored value has loaded. Keep it warm with `ref.watch` from
  a widget that is always built. This bug hit haptics and Live Calls (2026-08-17).
- Back button (2026-08-21): `PopScope` on the shell. Pressing back on any tab except Home goes to Home. Pressing back on Home shows a "Quit TFN?"
  dialog. Rule: open top-level routes such as `/wallet` with `context.push`, not `context.go`. `go` once wiped the whole stack, and the user was stuck
  on Wallet until they restarted the app.
- Theme: the first `AppTheme` came from a Stitch export (2026-07-31), with fonts bundled as local assets rather than `google_fonts`. Profile has
  System/Light/Dark and haptics System/On/Off selectors. "System" and "On" do the same thing for haptics, because no Flutter API can read the phone's
  own haptics setting. (This visual work is now replaced by the redesign.)

### Auth + OTP (MSG91)
- Phase 1 auth screens were dummy (2026-07-24). Phase 2 connected them to the real Laravel Sanctum API on 2026-08-08. That work added `core/network/`
  (`ApiClient`, `ApiException`, `API_BASE_URL` set with `--dart-define`), a secure-storage token, `auth_repository.dart`, auth-gated `routerProvider`
  with a `/splash` session restore, and a real Logout.
- Signup needs a password confirmation and T&C acceptance. Login also has a T&C checkbox, but only on the client side. The username is checked live
  against `GET /check-username`, and the app builds its own alternative suggestions because the endpoint returns none.
- OTP codes are **6 digits**, not 4 (fixed on-device, 2026-08-08). The backend has no separate "verify code" step for password reset. `POST
  /forgot-password/reset` checks the code and sets the password in one call.
- MSG91 (`sendotp_flutter_sdk`) is the SMS provider (2026-08-09). Phone OTP goes through MSG91 and sends MSG91's `access_token` to the backend, which
  checks it again with MSG91. Email reset never touches MSG91 and sends a plain `code`. The app decides which path to take from whether
  `OtpScreenArgs.reqId` is null. An earlier `verification_ref` design was wrong and its handoff doc was deleted.
- Open: the response key `'access-token'` is a guess that has never been tested with real credentials. Credentials go in a gitignored
  `otp_secrets.json` (`--dart-define-from-file`). The backend switched to `msg91_widget` mode on 2026-08-09, but the MSG91 Widget ID, token and Auth
  Key were still missing, so signup was never tested end to end.
- Deferred: biometric login (needs `local_auth`). `ApiException.retryAfterSeconds` is filled from `Retry-After` on 429 responses, but nothing in the
  UI uses it yet.
- Build gotcha (2026-08-08, macOS host): `dependency_overrides: path_provider_foundation: 2.4.1` was pinned because a newer version crashed `flutter
  test`.

### Courses, exams, certificates + Razorpay
- Phase 1 mock catalog (2026-07-31), including 3 semester courses taken from the client's syllabus document (2026-08-03; that syllabus is no longer used). Phase 3 replaced the mocks
  with the real API on 2026-08-12: integer ids, the `/courses/:id` route that always fetches fresh data, server-side `?q=` search, video playback
  (`video_player` + `chewie`, HLS) and PDF viewing.
- Decision: each course has **one Final Exam** (no per-module exams). Ratings are only an average plus a write-only rate action, because there is no
  reviews-list endpoint. Choose the content type from `payloadKind`, not from the open-ended `content_type` string.
- Free vs paid (2026-08-13): always branch on the server's `is_free`, never on `price == 0`. A free course is enrolled with `POST
  /courses/{id}/enroll`. A paid course is bought with `POST /courses/{id}/purchase`, then Razorpay Checkout, then `POST
  /course-purchases/{id}/verify`. If the user cancels Checkout, the app does nothing and shows no error.
- Open: real Razorpay keys were still pending from the client. The backend ran a Stub gateway, so "Buy Course" was expected to fail on a real device.
  The Paper Trading subscription payment (same flow, §5.24–5.26) was not built.
- Certificates: need admin approval. An admin can also **reject** a pending certificate with a reason. Rejected certificates appear in the list, and
  their file and date fields are null. Revoke and Reissue were removed. The app gets no push when a certificate is approved, so the provider
  re-fetches on natural refresh points.
- Module completion (2026-08-17) unlocks only after every video has played to the end and every PDF has reached its last page; notes count once they
  are opened. This is tracked only in memory and is lost on restart, because the backend has no concept of it.
- The Home Courses card can no longer show "% complete", because the list endpoint does not return progress.

### News
- Phase 4 real API (2026-08-10): `GET /news` (paginated, with infinite scroll and pull-to-refresh) and `GET /news-categories`. Choosing a category
  always fetches again from the server. A 401 logs the user out.
- News never contains video (the backend confirmed this), so the video type was removed. Search filters only the articles already loaded, because the
  backend has no `?q=` for News. The detail screen receives the article through router `extra` (there is no `GET /news/{id}`) and lets the user swipe
  between the articles in the filtered list.
- **Backend bug (open as of 2026-08-10):** images that admins upload come back as a relative `image_url` (`news/images/....jpg`) instead of an
  absolute URL, so the image fails to load. The decision was not to patch this in the app; the backend should pass the path through `Storage::url()`.
  The issue was handed to the backend developer and its fix was never confirmed.
- Fields are nullable (`imageUrl`, `category`, `publishedAt`). Every render checks for null first, and shows "Date unavailable" when there is no date.

### Live Calls (incl. Reverb realtime)
- Changed twice: first phone-dial categories (2026-07-31), then an admin message feed (2026-08-08), then a structured trading-call feed rebuilt by the
  backend (2026-08-17). That feed has symbol, segment, buy/sell, entry/target/SL, a validity window and status. `risk_level` is kept as a plain string
  because admins manage its values.
- Real build (2026-08-17): `GET /live-calls` for the backlog, plus the app's **first WebSocket**, a Laravel Reverb private channel
  `live-calls.user.{id}` with event `.live.call.posted`.
- Package choice: `pusher_channels_flutter` cannot point at a self-hosted host or port, so the app uses `pusher_client_socket` (0.0.7). The shared,
  generic `core/realtime/ReverbSocketService` is also used by Community Chat.
- No access check in the app: each call has a server-side `audience`, so users who are not eligible never receive it.
- **Production incident (2026-08-18):** realtime did not work in production because Reverb was not running, nginx had no route to it and the env keys
  were missing. The backend fixed this. Production values are `tradefornation.tech:443` over https. **Release builds must pass them with
  `--dart-define`**, because the code defaults to local-dev values. While the socket is disconnected, the app polls `GET /live-calls` every 60
  seconds.
- An unseen-call badge appears on Home and on the Market Live Calls shortcut, and clears when the user opens the feed.

### Community Chat
- The original idea was groups and invites. On 2026-07-30 it became one **global** text feed. Phase 1 UI was mocked, with a "Demo access" toggle.
- The real contract arrived on 2026-08-20 and was revised the same day. One admin-configurable rule (course purchase and/or Paper Trading; open by
  default) controls **both viewing and sending**. Realtime uses a **private** per-user channel `private-community-chat.user.{id}`, with the same
  `/broadcasting/auth` setup as Live Calls. Moderation covers mute/ban, hide/unhide, reports and word lists.
- Doc gotcha: the delivered API guide's status table said "viewing is never affected". That text was left over from the earlier contract; Srijit
  confirmed viewing is gated.
- Real build (2026-08-20): cursor-paginated backlog, newest message at the bottom, and long-press to report. The repository turns backend responses
  without error codes into typed exceptions: access-denied 403, restricted (muted/banned) 403, and blocked-content 422 with no `errors` key. A 403
  skips the realtime subscription. Once the user is restricted, the app stays restricted for the whole session, because the client cannot know when a
  mute ends.
- 2026-08-21: the access-denied 403 now includes `required` (`course` / `paper_trading` / `paper_trading_or_course` / `course_and_paper_trading`), so
  the locked screen shows only the relevant buttons. An unknown or missing value falls back to the generic screen. Not yet tested against a live
  backend.

### Support
- Built straight against the real API on 2026-08-21 (§5.31–5.34), with no mock step. It lets users list, raise and view tickets (text or call
  channel). Guests can open `/support/new` from Login and Signup, the only unauthenticated endpoint in the backend.
- By design there is no message thread and no reply option: the backend has no endpoint for them.
- Open: no tests yet, and the feature was never tested on a device against the real API.

### Market / paper trading, IPOs and scope changes
- Started as a Forex tab with a full mock order sheet (2026-07-24), then moved into Market (2026-07-28).
- **Scope cut (2026-08-03):** Equity and Forex were removed; Market is Futures, Options and Commodity only. IPOs were cut and then **reinstated the
  same day** as a Market sub-tab placed before Commodity. Forex and IPOs had been explicit client requests, so the cuts **still need a client
  sanity-check**.
- Phase 1 Market (2026-08-03): sub-tabs Watchlist, Futures, Options, IPOs, Commodity, with a shared search bar and pinned Orders and Portfolio
  buttons. The order sheet is now one generic `OrderSheet` and `InstrumentDetailScreen`. All of it is mock data and local state.
- IPOs have their own model and their own "Apply" flow (lot stepper plus a demo confirmation), because they have no live price and do not use the
  order engine. Home's IPOs tile jumps to the IPOs sub-tab through `marketTabRequestProvider`. Gotcha: `ref.listen` missed the very first jump, so
  `initState` also reads the provider with `ref.read`.
- Not built: the option-chain view, the Order Book, Position Book and Portfolio screens (placeholders only), the wallet, and every Phase 5 trading
  logic piece.
- Open questions: does "Orders" combine Order Book and Position Book? Does the wallet balance reset on a timer? How do IPO allotment and wallet
  deduction work?

### Testing state and other fixes
- As of 2026-08-21 there were **5 known pre-existing test failures**: 3 in `courses_ui_test` (scroll "No element" and a rating icon codepoint,
  probably Flutter/Material version drift), 1 in `news_ui_test` (a stale "Forex" chip) and 1 in `auth_ui_test` (forgot-password identifier parsing).
  They still need their own triage pass. (Update 2026-11-20: only the forgot-password test still fails.)
- Fixed earlier: a certificate tile crash (a disabled button let the tap fall through to a `ListTile.onTap`, which caused a go_router duplicate-key
  error), and a News body text colour hardcoded to `Colors.black87` that made it invisible in dark mode.
- Test rule learned (2026-08-04): seed fixtures by `id`, not by list index, so that reordering the data does not break tests.


<!--
Template for future entries — copy this block and fill in:

### [Short title of what was done] — YYYY-MM-DD
- What was built (be specific: file paths, screen/feature names)
- What's mocked vs real
- What's broken/incomplete
- Suggested next step
-->

