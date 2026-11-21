# TFN Paper Trading: Flutter App Development Plan

**For:** the Flutter app developer (`TFN_Flutter_App`, Riverpod + go_router).
**Built from:** the backend code that actually exists (branches of `TFN_backend`), not from the planning
documents. Every JSON block in this folder was read from the Laravel Resources, controllers, FormRequests,
events and tests on the branch named in the phase file.
**Last updated:** 20 Nov 2026.

---

## 1. Phases: one phase = one backend push to `main`

The backend is built as a stack of branches. Each branch is merged (pushed) to `main` and deployed to the
live server **in this order**. The app work for a phase is connected to the live server only after that
push is deployed.

| Phase | File | Backend branch | Backend status (20 Nov 2026) | App can connect to live? |
|---|---|---|---|---|
| 1 | `PHASE_1_Foundation.md` | already in `main` (Foundation + subscription/wallet) | ✅ **Merged and live** | **Yes, now** |
| 2 | `PHASE_2_Equity_and_Order_Engine.md` | `pt/equity` | ✅ Built (Days 6–11), waiting for review and push | After push |
| 3 | `PHASE_3_Futures.md` | `pt/futures` (on top of `pt/equity`) | ✅ Built (Days 12–14), waiting | After push |
| 4 | `PHASE_4_Options.md` | `pt/options` (on top of `pt/futures`) | ✅ Built (Days 15–18), waiting | After push |
| 5 | `PHASE_5_Commodity.md` | `pt/commodity` (on top of `pt/options`) | ✅ Built (Days 19–20), waiting | After push |
| 6 | `PHASE_6_IPO.md` | `pt/ipo` (on top of `pt/commodity`) | ✅ Built (Days 21–23, Day 23 on 20 Nov), waiting | After push |
| – | (fix, no file) | `fix/broadcast-auth-401` (off `main`, independent) | ✅ Built, waiting | `/broadcasting/auth` answers 401 instead of a redirect; see `API_INDEX.md` §7 |
| 7 | `PHASE_7_Launch_Readiness.md` | Day 24 final integration | ⏳ Not started | — |

Because the branches are stacked, **a later phase can never go to `main` before an earlier one**. Every
segment ships **switched off**: after a push the admin turns the segment on in Admin, Paper Trading,
Segments & Hours (`paper_trading.segments_enabled`). The app sees this through `GET /segments`.

Also in this folder:

| File | What it is |
|---|---|
| `API_INDEX.md` | Every endpoint, realtime channel, enum, error and rejection reason, with the phase it arrives in. Also the backend issues found while writing the plan and the branch that fixed each |

## 2. How each phase file is laid out

Every phase file has the same sections, so you can find things quickly:

1. **Push to main**: the branch, what it contains, and the checks before and after the push.
2. **What the user gets.**
3. **APIs**: a table of new or changed endpoints.
4. **Realtime**: channels and events.
5. **Feature flags and settings**: the server-side switches that change what the screens show.
6. **Screens**: for every screen, its **metadata**:
   - **Route**: proposed go_router path and the arguments passed in.
   - **Entry points**: where the user comes from.
   - **APIs / realtime**: what it calls, what it subscribes to, when it refreshes.
   - **Fields**: each value on screen and the JSON field it comes from.
   - **States**: loading, empty, error, stale prices, market closed, segment off, no wallet.
   - **Flags**: which server switch changes the screen, and how.
7. **Rules for this phase.**
8. **Done when**: the acceptance checklist on a real device against the live server.
9. **JSON formats**: exact request and response bodies.
10. **Differences from the old plan**: where the previous version of this folder (or the backend
    `API.md`) was wrong.

Route paths are **proposals** that fit the existing `core/router/` and the Market tab
(`features/trading/screens/market/`). Rename them freely; keep the arguments.

## 3. Market tab layout (decided 20 Nov 2026)

The Market tab sub-tabs are: **Watchlist · Equity · Futures · Options · Commodity · IPOs**. Equity is
**back in scope** (`REQUIREMENTS.md` §2 said it was removed; the backend built it, and it was decided to
add the tab back). **Every sub-tab except Watchlist is shown only when `GET /segments` says the segment is
`enabled: true`**, so the client still decides by switching segments on in the admin.

Order types: **Market and Limit only.** The backend has no SL, CO, BO, GTT, AMO or OCO orders. Remove
them from `order_type_selector.dart`.

## 4. How a phase goes live (the sync rule)

1. **Before the push:** build the layouts and state handling against **fixtures** made from the
   "JSON formats" section of the phase file. Do not call the new endpoints on the live server: they return
   404 until the push.
2. **The reviewer says "Phase N is live".** The message gives the base URL, a test account with an active
   wallet (and one without), and which segments the admin has switched on.
3. **Connect and verify:** switch the phase's repositories from fixtures to live, run the "Done when"
   checklist on a real device, fix mismatches, and send the reviewer the checklist with Pass/Fail and
   screenshots.
4. Only then start connecting the next phase.

## 5. Rules for every phase

1. **Money is a string.** Prices, balances and P&L arrive as strings (`"2874.30"`). Parse with a decimal
   type (for example the `decimal` package), never `double`. Two exceptions, both on the old
   wallet API: `GET /wallet` → `wallet.balance` and `POST /subscribe` → `amount` are JSON **numbers** and
   may come without a decimal point (`971257`). Parse them as `num`. The small wallet block in order
   responses has `balance` as a **string**. Write one parser that accepts both.
2. **Number formats differ by field.** Prices have at least 2 decimals, and trailing zeros beyond 2 are
   trimmed (`"0.0025"`, `"24510.00"`). Option strikes in the chain are 4 decimals (`"24500.0000"`).
   Candle OHLC are 4 decimals, untrimmed. Display with your own formatting, and never round below the
   tick size.
3. **The server is the source of truth.** Never compute a fill price, ATM strike, margin, charges, risk
   status, Max Pain or P&L on the device. Show what the server sends. A price in an order body is ignored.
4. **Segments are server-driven.** Show a segment tab only when `GET /segments` says `enabled: true`. A
   `403 { "reason": "segment_disabled" }` means "hide this", not "show an error".
5. **Wallet gate.** Without an active wallet every trading call returns
   `403 { "message": "...", "required": "paper_trading_subscription" }`. Send the user to the subscription
   screen. `GET /wallet` → `is_active` is the same rule.
6. **Stale prices fail closed.** `prices_status: "paused"`, `is_stale: true`, or `ltp: null` means show "—"
   and a "Prices paused" banner, and **disable order buttons**. Never show an old price as live.
7. **Every order has a `client_order_id`.** Use a new UUID v4 for each user action, and reuse the same one
   when retrying after a timeout. A repeat returns the original order (`200`), so a double tap cannot
   place two orders. Disable the button between the tap and the response.
8. **Realtime is a hint.** Subscribe only to what is on screen and unsubscribe when leaving. After every
   reconnect, re-fetch the REST state. After `order.updated` or `position.closed`, refresh positions and
   wallet.
9. **Rejections are data-driven.** Map `reason` codes to messages in one table (`API_INDEX.md` §5). For an
   unknown code, show the server's `message`.
10. **Additive API.** Ignore unknown JSON fields. Treat a missing optional key as `null`.
11. **Response wrappers are not uniform.** Some endpoints wrap in `data`, some use a named key
    (`positions`, `ipos`), and some are bare. Each JSON block in the phase files shows the exact wrapper.
12. **Time.** Timestamps are UTC (`...Z`; the wallet dates use `+00:00`). Show them in IST. Candle `time`
    is epoch **seconds**. Dates like `expiry_date` are IST calendar dates (`YYYY-MM-DD`).
13. **Disclaimers** (virtual money, third-party prices, not investment advice) are part of the product;
    the client approves the wording (Phase 7).

## 6. Roles

| Person | Does |
|---|---|
| Reviewer | Pushes each backend phase to `main` after review, tells the app developer it is live, supplies test accounts, switches segments on, signs off each phase |
| Backend developer | Builds the remaining day (Day 24 final integration) and answers contract questions through the reviewer |
| App developer | Builds the screens of a phase, runs its checklist on live, reports Pass/Fail |

Contract questions go to the reviewer. If a phase file and the live server disagree, the **live server
wins**: report the difference so this folder is corrected.

## 7. Phase report (send to the reviewer)

Date, phase, app build number, screens finished, checklist with Pass/Fail and evidence (screenshots), any
mismatch with the live API (endpoint, expected, got), open questions.
