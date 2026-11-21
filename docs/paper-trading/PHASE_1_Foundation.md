# Phase 1: Foundation (subscription, wallet, prices, instruments, charts, watchlist)

## 1. Push to main

| | |
|---|---|
| Backend branch | Already in `main` (Foundation commits `7af495e`..`afb5956` + `605e337`, plus the payment fix `bf126b7`) |
| Status | ✅ **Merged and live.** The app can connect now |
| Contains | Subscription payment + wallet (existing since Aug 2026), segments, instruments, quotes, candles, Day's Targets, underlyings, watchlist, price channels |
| Ships | **Every segment switched off** (`paper_trading.segments_enabled = []`). The reviewer must switch at least `equity` on for testing; Foundation has no trading, so switching on only shows prices |
| Before the app connects | Reviewer confirms `GET /segments` answers on live, gives a test user **with** and one **without** an active wallet, and switches on the segments to test |
| Not in this phase | Orders, positions, ledger (Phase 2). `GET /wallet` has **only 4 keys** here |

## 2. What the user gets
Subscribe to Paper Trading, see the virtual wallet, browse and search instruments with live (or mock)
prices, open charts and Day's Targets, and keep a watchlist. **No trading yet**: Buy/Sell buttons are
visible but disabled ("Trading opens soon") until Phase 2 is live.

## 3. APIs
| Method | Path | Wallet | Use |
|---|---|---|---|
| POST | `/paper-trading/subscribe` | no | Create a Razorpay order (or a `stub_order_…` while the gateway is `stub`) |
| POST | `/paper-trading/subscriptions/{payment}/verify` | no | Verify the payment, credit the wallet |
| GET | `/paper-trading/wallet` | no | Balance, `is_active`, quarter dates |
| GET | `/paper-trading/segments` | **no** | Tabs, open/closed, hours, `prices_status` |
| GET | `/paper-trading/instruments` | yes | Search / browse (paginated) |
| GET | `/paper-trading/instruments/{id}` | yes | Detail + `chart` block |
| GET | `/paper-trading/instruments/{id}/candles` | yes | Chart data |
| GET | `/paper-trading/instruments/{id}/day-targets` | yes | Pivot, R1–R3, S1–S3 |
| GET | `/paper-trading/prices` | yes | Snapshot on screen open and after reconnect |
| GET | `/paper-trading/underlyings` | yes | Underlyings and expiries (used from Phase 3) |
| GET/POST/DELETE | `/paper-trading/watchlist` | yes | Watchlist |

## 4. Realtime
- Channel `private-paper-trading.prices.{segment}` (`equity`, `futures`, `options`, `commodity`, `index`),
  event `.prices.updated`, payload `{ts, prices:[{id, ltp, ch, chp, oi}]}`.
- **Only changed prices** are sent, at most 200 per message (a big change set arrives as several messages
  with the same `ts`). Merge into one price store by `id`.
- Auth needs an active wallet **and** the segment enabled (`index`: any segment enabled). Auth is checked
  only at subscribe time; if a segment is switched off later, nothing more arrives on it.
- Indices (NIFTY 50 etc.) arrive on `prices.index`.
- No `is_stale` on the socket: mark a price stale yourself when nothing arrives for longer than the stale
  window, and also follow `prices_status` from `/segments` and `/prices`.
- `private-paper-trading.user.{userId}` exists but carries nothing until Phase 2.

## 5. Feature flags and settings (admin side; what the app sees)
| Setting | Default | App sees it as |
|---|---|---|
| `paper_trading.segments_enabled` | `[]` | `/segments` → `enabled`; `403 segment_disabled`; hidden instruments |
| `paper_trading.market_hours` | equity/futures/options 09:15–15:30, commodity 09:00–23:30 IST | `open_time`, `close_time`, `is_open`, `chart.session` |
| Holidays (admin Holidays screen) | – | `closed_reason: "holiday"`, `next_open_at` |
| `paper_trading.max_watchlist_size` | 50 | watchlist `max_size`, `watchlist_full` |
| `paper_trading.chart_intervals` | `5minute`, `15minute`, `day` | `chart.intervals`, allowed `interval` |
| `market_data.max_price_age_seconds` | 15 | `is_stale`, `prices_status` |
| Paper Trading settings (fee, wallet credit, quarter length) | admin | subscribe `amount`, wallet balance and dates |

## 6. Screens

### 6.1 Paper Trading gate / entry
- **Route:** `/market` (Market tab root) checks the wallet first. Not subscribed → `/paper-trading/subscribe`.
- **Entry points:** bottom-nav Market tab; any `403 required: paper_trading_subscription` anywhere.
- **APIs:** `GET /paper-trading/wallet` on open and on resume; `GET /segments`.
- **Fields:** `wallet.is_active`, `wallet.quarter_end_date`.
- **States:** loading; not subscribed (`is_active: false`, including no wallet row → `balance: 0`, dates `null`);
  expired (`is_active: false` with past `quarter_end_date`) → "Your quarter ended, renew"; active → Market tab.
- **Flags:** none.

### 6.2 Subscribe and pay
- **Route:** `/paper-trading/subscribe`.
- **Entry points:** gate (6.1), renew button on the wallet screen.
- **APIs:** `POST /subscribe` → open Razorpay checkout with `key`, `order_id`, `amount` (rupees, JSON
  number), `currency`; on success `POST /subscriptions/{payment_id}/verify` with the three Razorpay fields.
- **Fields:** `amount` (show as ₹), plan text from the client.
- **States:** creating order; checkout open; verifying; success (shows the wallet from the verify response);
  `"Already verified."` (treat as success); `404 "Paper Trading isn't configured yet."` → "Not available yet";
  `422 "Payment verification failed."` → retry; network timeout during verify → retry **verify**, never a
  new subscribe.
- **Flags:** gateway `stub` vs Razorpay (server side; the app flow is the same).

### 6.3 Wallet summary (header card)
- **Route:** part of `/market` header, and `/paper-trading/wallet`.
- **APIs:** `GET /wallet`.
- **Fields:** `balance` (number), `quarter_start_date`, `quarter_end_date` → "expires in N days".
- **States:** active, expired, none. From Phase 2 this card shows `available_balance` instead (see Phase 2).

### 6.4 Market shell and segment tabs
- **Route:** `/market?tab=watchlist|equity|futures|options|commodity|ipo`.
- **Entry points:** bottom-nav Market tab.
- **APIs:** `GET /segments` on open, on app resume, and every few minutes while visible (no throttle, but do
  not poll faster than about every 60 s).
- **Fields:** per segment `key`, `label`, `enabled`, `is_open`, `open_time`, `close_time`, `next_open_at`,
  `closed_reason`; top-level `prices_status`.
- **States:** a tab per **enabled** segment, with an Open/Closed badge; closed → the reason
  (`weekend`, `holiday`, `outside_hours`) and "Opens {next_open_at in IST}"; `prices_status: "paused"` →
  "Prices paused" banner across the tab. Outside market hours `prices_status` stays `"live"` while every
  price is `is_stale: true`: that is normal, show "Market closed" rather than "Prices paused".
- **Flags:** `segments_enabled` decides the tabs. Watchlist is always shown.

### 6.5 Instrument list and search (per segment)
- **Route:** inside `/market?tab=<segment>`; search via the internal search bar.
- **APIs:** `GET /instruments?segment=<tab>&q=&per_page=25&page=` (infinite scroll via `meta.last_page`);
  `prices.{segment}` channel for the rows on screen.
- **Fields:** `symbol`, `name`, `price.ltp`, `price.change`, `price.change_percent`, `price.is_stale`,
  `is_tradable`.
- **States:** loading; empty search ("No results"); `price: null` → "—"; stale → greyed; `403 segment_disabled`
  → hide the tab; 429 → back off. Debounce search (≥300 ms) because the 60/min budget is shared.
- **Flags:** `segments_enabled`.

### 6.6 Instrument detail
- **Route:** `/market/instrument/:id`.
- **Entry points:** list, search, watchlist, positions (Phase 2), IPO listing (Phase 6).
- **APIs:** `GET /instruments/{id}`, `GET /instruments/{id}/day-targets`, `prices.{segment}` channel.
- **Fields:** `price.ltp/change/change_percent/open/high/low/prev_close/volume/oi`, `bid`, `ask`,
  `lot_size`, `tick_size`, `expiry_date`, `strike_price`, `option_type`, `freeze_quantity`, `isin`;
  Day's Targets `pivot`, `r1`–`r3`, `s1`–`s3`, `based_on`.
- **States:** stale → "—" + banner; `404 no_previous_day_data` → "Day's Targets not available"; `403
  segment_disabled` → back; `INDEX` instruments → no Buy/Sell at all; Buy/Sell **disabled with "Trading
  opens soon"** in this phase.
- **Flags:** `segments_enabled`.

### 6.7 Chart
- **Route:** `/market/instrument/:id/chart`.
- **APIs:** `GET /instruments/{id}` → `chart` block; `GET /candles?interval=&from=&to=`.
- **Fields:** `chart.pricescale`, `chart.minmov`, `chart.timezone`, `chart.session`, `chart.has_intraday`,
  `chart.intervals` → TradingView datafeed config; candles `time` (epoch seconds), `open/high/low/close`
  (4-decimal strings), `volume`.
- **States:** empty `candles: []` is **200, not an error** → empty chart; window over 90 days (intraday)
  or 3650 days (`day`) → 422 on `to`, so request in pages.
- **Rules:** Entry/SL/Target lines drawn on the chart are visual only: they never place an order.

### 6.8 Watchlist
- **Route:** `/market?tab=watchlist`.
- **APIs:** `GET /watchlist`; `POST /watchlist {instrument_id}`; `DELETE /watchlist/{instrumentId}`; price
  channels for the segments of the listed instruments.
- **Fields:** `data[].instrument` (list instrument object incl. `price`), `added_at`, `max_size`,
  `prices_status`.
- **States:** empty; full → `422 watchlist_full` message with `max_size`; an item of a disabled segment
  stays listed with `price: null` → show "Segment closed"; delete returns **204** even if not present.
- **Flags:** `max_watchlist_size`.

## 7. Rules for this phase
- Money and prices are strings; `wallet.balance` and `subscribe.amount` are numbers. One parser for both.
- Never show an old price as live: stale or `ltp: null` → "—".
- One WebSocket, many channels; subscribe on screen enter, unsubscribe on leave, re-fetch `/prices` after
  reconnect (max 200 ids per call, `instrument_ids[]=` array syntax).
- `/prices` does **not** filter disabled segments; rely on `/segments` to decide what to show.

## 8. Done when (real device, live server)
- [ ] Subscribe → pay → verify → active wallet, for a new test user. No-wallet and expired states render.
- [ ] `/segments` drives the tabs; a switched-off segment is not shown; a wallet-less user is sent to subscribe.
- [ ] Search, list and detail tick in realtime without polling.
- [ ] Charts load for 5-minute, 15-minute and day; an empty candle list shows an empty chart.
- [ ] Day's Targets appear, or "not available" on `no_previous_day_data`.
- [ ] Watchlist add / remove / full works.
- [ ] Reviewer stops the price stream → "Prices paused" within the stale window; restart recovers.
- [ ] Network off and on: prices recover without restarting the app.
- [ ] Buy/Sell disabled everywhere.

## 9. JSON formats (all exact, from `main`)

### `POST /paper-trading/subscribe` → 200
```json
{ "payment_id": 42, "order_id": "order_PQ1abcXYZ", "amount": 999, "currency": "INR", "key": "rzp_live_xxxxxxxx" }
```
`amount` is a JSON number. `404 {"message":"Paper Trading isn't configured yet."}` when no plan is set.

### `POST /paper-trading/subscriptions/{payment}/verify`
Request:
```json
{ "razorpay_order_id": "order_PQ1abcXYZ", "razorpay_payment_id": "pay_PQ1xyz", "razorpay_signature": "9f2c..." }
```
200:
```json
{ "message": "Payment verified — your wallet has been credited.",
  "wallet": { "balance": 100000, "is_active": true,
              "quarter_start_date": "2026-11-04T04:30:00+00:00", "quarter_end_date": "2027-02-02T04:30:00+00:00" } }
```
Already done: `200 {"message":"Already verified.","wallet":{...}}`. Errors: `403 {"message":""}` (another
user's payment), `422 {"message":"This payment does not belong to this subscription."}`,
`422 {"message":"Payment verification failed."}`.

### `GET /paper-trading/wallet` → 200 (Phase 1 shape: 4 keys)
```json
{ "wallet": { "balance": 100000, "is_active": true,
              "quarter_start_date": "2026-11-04T04:30:00+00:00", "quarter_end_date": "2027-02-02T04:30:00+00:00" } }
```
No wallet row: `{"wallet":{"balance":0,"is_active":false,"quarter_start_date":null,"quarter_end_date":null}}`.

### `GET /paper-trading/segments` → 200 (no wallet needed)
```json
{ "segments": [
    { "key": "equity", "label": "Equity", "enabled": true, "is_open": true,
      "open_time": "09:15", "close_time": "15:30", "timezone": "Asia/Kolkata",
      "next_open_at": null, "closed_reason": null },
    { "key": "futures", "label": "Futures", "enabled": false, "is_open": false,
      "open_time": "09:15", "close_time": "15:30", "timezone": "Asia/Kolkata",
      "next_open_at": null, "closed_reason": "disabled" },
    { "key": "commodity", "label": "Commodity", "enabled": true, "is_open": false,
      "open_time": "09:00", "close_time": "23:30", "timezone": "Asia/Kolkata",
      "next_open_at": "2026-11-09T03:30:00Z", "closed_reason": "weekend" } ],
  "prices_status": "live" }
```
All four market segments are always listed (disabled ones with `enabled:false`, `closed_reason:"disabled"`).
`index` is never listed. `next_open_at` is `null` when open, when disabled, or when nothing is found in 14 days.

### `GET /paper-trading/instruments?segment=equity&q=rel&per_page=25` → 200
```json
{ "data": [
    { "id": 101, "segment": "equity", "exchange": "NSE", "instrument_type": "EQ",
      "symbol": "RELIANCE", "name": "Reliance Industries", "underlying": null,
      "expiry_date": null, "strike_price": null, "option_type": null,
      "lot_size": 1, "tick_size": "0.05", "contract_multiplier": "1", "is_tradable": true,
      "price": { "ltp": "2874.30", "change": "12.10", "change_percent": "0.42",
                 "open": "2862.00", "high": "2880.50", "low": "2858.10", "prev_close": "2862.20",
                 "volume": 1203311, "oi": null, "updated_at": "2026-11-04T04:30:00Z", "is_stale": false } },
    { "id": 5501, "segment": "options", "exchange": "NFO", "instrument_type": "CE",
      "symbol": "NIFTY 24500 CE", "name": "NIFTY", "underlying": "NIFTY",
      "expiry_date": "2026-11-24", "strike_price": "24500.00", "option_type": "ce",
      "lot_size": 75, "tick_size": "0.05", "contract_multiplier": "1", "is_tradable": true,
      "price": null } ],
  "links": { "first": "https://host/api/v1/paper-trading/instruments?q=rel&page=1",
             "last": "https://host/api/v1/paper-trading/instruments?q=rel&page=3",
             "prev": null, "next": "https://host/api/v1/paper-trading/instruments?q=rel&page=2" },
  "meta": { "current_page": 1, "from": 1, "last_page": 3,
            "links": [ { "url": null, "label": "&laquo; Previous", "page": null, "active": false } ],
            "path": "https://host/api/v1/paper-trading/instruments", "per_page": 25, "to": 25, "total": 61 } }
```
Query: `segment` (`equity|futures|options|commodity|index`), `q` (≤80, prefix matches first), `underlying`
(exact name, e.g. `NIFTY`), `expiry` (`YYYY-MM-DD`), `type` (`FUT|CE|PE`), `per_page` (1–100, default 25),
`page`. `price` is `null` with no tick. `change`/`change_percent` are `null` with no previous close.
Nothing enabled and no `segment` → `{"data": [], ...}`. From Phase 5 two keys are added before
`is_tradable` (see Phase 5).

### `GET /paper-trading/instruments/{id}` → 200 (wrapped in `data`)
```json
{ "data": { "id": 101, "segment": "equity", "exchange": "NSE", "instrument_type": "EQ",
    "symbol": "TCS", "name": "Tata Consultancy Services", "underlying": null,
    "expiry_date": null, "strike_price": null, "option_type": null,
    "lot_size": 1, "tick_size": "0.05", "contract_multiplier": "1", "is_tradable": true,
    "price": { "ltp": "4100.00", "change": "10.00", "change_percent": "0.24", "open": null, "high": null,
               "low": null, "prev_close": "4090.00", "volume": 100, "oi": null,
               "updated_at": "2026-11-04T04:30:00Z", "is_stale": false },
    "bid": "4099.95", "ask": "4100.05", "freeze_quantity": 5000, "isin": "INE467B01029",
    "chart": { "pricescale": 100, "minmov": 5, "timezone": "Asia/Kolkata", "session": "0915-1530",
               "has_intraday": true, "intervals": ["5minute", "15minute", "day"] } } }
```
`minmov` is 5 for a 0.05 tick (`tick × pricescale`). `bid`/`ask` can be `null` (indices). Hidden instrument
→ `404 {"message":""}`.

### `GET /paper-trading/instruments/{id}/candles?interval=5minute&from=2026-11-04&to=2026-11-05` → 200
```json
{ "instrument_id": 101, "interval": "5minute",
  "candles": [ { "time": 1793767500, "open": "2870.0000", "high": "2875.2000",
                 "low": "2868.9000", "close": "2874.3000", "volume": 18211 } ] }
```
`interval` must be in `chart.intervals`; `from`, `to` required (`to` after `from`). No data / provider down
→ `"candles": []` with 200.

### `GET /paper-trading/instruments/{id}/day-targets` → 200
```json
{ "instrument_id": 101, "based_on": "2026-11-03",
  "pivot": "2866.05", "r1": "2892.15", "r2": "2926.05", "r3": "2952.15",
  "s1": "2832.15", "s2": "2806.05", "s3": "2772.15" }
```
`404 {"message":"No previous trading day data for this instrument.","reason":"no_previous_day_data"}`.

### `GET /paper-trading/prices?instrument_ids[]=101&instrument_ids[]=102` → 200
```json
{ "server_time": "2026-11-04T04:30:00Z", "prices_status": "live",
  "prices": { "101": { "ltp": "100.50", "change_percent": "0.50", "oi": null,
                       "ts": "2026-11-04T04:30:00Z", "is_stale": false } },
  "missing": [102] }
```
Max 200 distinct ids. Empty → `"prices": {}` (an object, never `[]`).

### `GET /paper-trading/underlyings?segment=futures` → 200
```json
{ "underlyings": [
    { "id": 3, "name": "NIFTY", "kind": "index", "exchange": "NFO",
      "include_futures": true, "include_options": true, "spot_instrument_id": 11,
      "expiries": { "futures": ["2026-11-24", "2026-12-29"], "options": ["2026-11-10"] } } ] }
```
`segment`: `futures|options|commodity`. Both expiry lists are always present (maybe `[]`), ascending,
tradable contracts from today (IST). Nothing visible → `{"underlyings": []}`.

### Watchlist
`GET /paper-trading/watchlist` → 200 (oldest first, not paginated):
```json
{ "data": [ { "id": 12, "instrument_id": 101, "added_at": "2026-11-04T04:31:10Z",
              "instrument": { "id": 101, "segment": "equity", "exchange": "NSE", "instrument_type": "EQ",
                              "symbol": "RELIANCE", "name": "Reliance Industries", "underlying": null,
                              "expiry_date": null, "strike_price": null, "option_type": null, "lot_size": 1,
                              "tick_size": "0.05", "contract_multiplier": "1", "is_tradable": true,
                              "price": { "ltp": "1315.80", "change": "4.10", "change_percent": "0.31",
                                         "open": "1310.00", "high": "1318.00", "low": "1309.20",
                                         "prev_close": "1311.70", "volume": 1000, "oi": null,
                                         "updated_at": "2026-11-04T04:31:10Z", "is_stale": false } } } ],
  "max_size": 50, "prices_status": "live" }
```
`POST /paper-trading/watchlist` request `{ "instrument_id": 101 }` → `201` (new) or `200` (already there,
even when the list is full) with `{"data": <one item as above>}`. Full:
`422 {"message":"Your watchlist is full (50 instruments).","reason":"watchlist_full"}`. Unknown or hidden
id: `422` validation on `instrument_id`.
`DELETE /paper-trading/watchlist/{instrumentId}` (the **instrument** id) → `204`, empty body.

### Realtime `prices.updated` on `private-paper-trading.prices.{segment}`
```json
{ "ts": "2026-11-04T04:30:02Z",
  "prices": [ { "id": 101, "ltp": "2874.30", "ch": "12.10", "chp": "0.42", "oi": null },
              { "id": 1, "ltp": "24446.10", "ch": "-53.90", "chp": "-0.22", "oi": null } ] }
```

### Errors on every wallet route
```json
{ "message": "An active Paper Trading subscription is required.", "required": "paper_trading_subscription" }
```
```json
{ "message": "This segment is not available yet.", "reason": "segment_disabled" }
```

## 10. Differences from the old plan
- Instrument detail **is** wrapped in `data`; the watchlist shapes (`id`, `added_at`, nested
  `instrument`, `max_size`, `prices_status`) were not documented before.
- `chart.minmov` is 5 for a 0.05 tick (old plan: 1). Candle prices are 4-decimal strings (`"2870.0000"`).
- `/segments` lists **all** market segments, disabled ones with `closed_reason: "disabled"`.
- `DELETE /watchlist` returns 204.
- There is **no** `invalid_expiry` in this phase (it arrives in Phase 4).
- `/segments`, `/underlyings` and watchlist routes have no throttle; the other five share one 60/min budget.
