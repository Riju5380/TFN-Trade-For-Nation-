# TFN — Paper Trading Feature Spec (for Backend Developer)

Design reference: Angel One app — full feature parity across order types,
order/position book, watchlists, option chain, and alerts. This covers
**Futures, Options, and Commodity** paper (virtual) trading, plus **IPOs**
(section 11 — a separate Apply flow, not part of the shared order engine).
Hand this file directly to the backend developer — it lists exactly what
the app needs the API to support.

**Scope note:** Equity and Forex were removed from scope by the client.
IPOs were also removed, then reinstated the same day after a further plan
change. See `REQUIREMENTS.md` section 2 for the full removal/reinstatement
notes — that doc is the source of truth on why/status; flagged for a client
sanity-check before treated as fully final. Items marked "from the client's
updated plan" came from a spreadsheet that is no longer valid (2026-11-20) —
re-confirm them with the client.

---

## 1. Virtual Wallet — funded by real-money purchase
- There is **no free starting balance**. Users buy virtual trading money
  with real money, via a payment gateway (Razorpay/Stripe — same one used
  for course purchases).
- Assumed one virtual wallet shared across ALL segments (Futures, Options,
  Commodity) — confirm with team, since REQUIREMENTS.md flags this as an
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
  (see `REQUIREMENTS.md` §5, Open Questions #3). Do not build backend
  logic against a specific interpretation until this is confirmed.

**Needed endpoints (suggested):**
- `GET /wallet` — current virtual balance + unrealized P&L
- `GET /wallet/packages` — list of available purchase packages (price → virtual amount)
- `POST /wallet/purchase` — initiate a purchase (returns payment gateway session/order)
- `POST /wallet/purchase/confirm` — confirm payment success (webhook or client callback) and credit virtual balance
- `GET /wallet/transactions` — real-money transaction history (distinct from `/orders` trade history)

---

## 2. Orders — Buy & Sell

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
(see `REQUIREMENTS.md` §2 for the app-facing version of this same flow)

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

## 3. Order Book & Position Book
Angel One (and real trading apps generally) splits "my orders/positions"
into distinct views — replicate this structure:
- **Order Book** — every order placed today (or filtered by date), showing
  status: pending, executed, cancelled, rejected, triggered
- **Position Book** — currently open intraday positions with live
  unrealized P&L, separate from...
- **Holdings / Portfolio** — delivery positions carried beyond the trading
  day (see section 4 below)

**Needed endpoints (suggested):**
- `GET /orders/book` — today's/filtered order book
- `GET /positions` — open intraday positions with live P&L

---

## 4. Holdings / Portfolio
- List of currently held futures/options/commodity positions (delivery, i.e.
  carried beyond the trading day)
- Per holding: quantity, average buy price, current market price, unrealized
  P&L (amount + percentage)
- Total portfolio value = virtual cash balance + value of all holdings

**Needed endpoints (suggested):**
- `GET /portfolio` — holdings list + summary totals

---

## 5. Watchlists (multiple, customizable)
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

## 6. Option Chain (Options segment specific)
- Standard option chain view: strike prices down one axis, Call and Put data
  on either side
- Per strike: LTP (last traded price — virtual here), open interest (OI),
  implied volatility (IV) if the data source provides it
- Filter: Call only / Put only
- Expiry date selector (weekly/monthly expiries)

**Needed endpoints (suggested):**
- `GET /options/chain?symbol=X&expiry=Y` — option chain data for a given underlying + expiry

---

## 7. Price Alerts & Notifications
- User can set a price alert on any instrument (e.g., "notify me when X
  crosses ₹500") — triggers a push notification
- Order-related notifications: order executed, order rejected, GTT triggered

**Needed endpoints (suggested):**
- `GET/POST/DELETE /alerts` — manage price alerts
- (Order/GTT notifications are typically pushed server-side when a status changes — coordinate delivery mechanism, e.g. FCM, with backend dev)

---

## 8. Order History / Trade Book
- Full history of all past orders (executed, cancelled, rejected), beyond
  just the current day's order book
- Filterable by date range, instrument, segment, status, buy/sell

**Needed endpoints (suggested):**
- `GET /orders/history` (or reuse `GET /orders` with filters — backend dev's call)

---

## 9. Market Data (Futures + Options + Commodity)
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

## 10. Forex — removed from scope
Forex was previously a confirmed segment inside the Market tab. It has now
been removed from scope entirely — see `REQUIREMENTS.md` section 2's
removal note (flagged for a client sanity-check before final). No backend
work needed against this section.

---

## 11. IPOs (inside Market tab)
This is the least-defined section so far — flagged for a client discussion
before finalizing backend work. What's confirmed: IPOs live inside the
Market tab as one of its 5 sub-tabs (positioned before Commodity — see
`REQUIREMENTS.md` section 2b), and IPOs do NOT use the shared Buy/Sell order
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

## 12. Nice-to-have (backlog — not required for MVP, but part of Angel One's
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

## Summary table of suggested endpoints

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
| /ipos/{id}/apply            | POST   | Submit IPO application (provisional — see section 11) |

> This list is a starting point — the backend dev should adjust naming and
> structure to fit the Laravel project's existing API conventions.
