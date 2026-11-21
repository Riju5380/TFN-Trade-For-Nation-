# API Index: every endpoint, channel, enum and error, by phase

All paths start with `/api/v1`. Every Paper Trading route needs `Authorization: Bearer <Sanctum token>`.
**Wallet** = the route also needs an active Paper Trading wallet (`paper.wallet` middleware).
**Throttle** = the rate limit per user. The exact JSON of each endpoint is in the "JSON formats" section of
the phase file named in the **Phase** column.

## 1. Endpoints

### Subscription and wallet (live before the trading work; Phase 1 file)
| Method | Path | Wallet | Throttle | Phase | Response key |
|---|---|---|---|---|---|
| POST | `/paper-trading/subscribe` | no | – | 1 | bare `{payment_id, order_id, amount, currency, key}` |
| POST | `/paper-trading/subscriptions/{payment}/verify` | no | – | 1 | `{message, wallet}` |
| GET | `/paper-trading/wallet` | **no** | – | 1 (extended in 2 and 3) | `{wallet}` |

### Phase 1: Foundation (in `main`, live)
| Method | Path | Wallet | Throttle | Response key |
|---|---|---|---|---|
| GET | `/paper-trading/segments` | **no** | – | `{segments, prices_status}` |
| GET | `/paper-trading/instruments?segment=&q=&underlying=&expiry=&type=&per_page=&page=` | yes | 60/min shared | paginated `{data, links, meta}` |
| GET | `/paper-trading/instruments/{id}` | yes | 60/min shared | `{data}` |
| GET | `/paper-trading/instruments/{id}/candles?interval=&from=&to=` | yes | 60/min shared | bare `{instrument_id, interval, candles}` |
| GET | `/paper-trading/instruments/{id}/day-targets` | yes | 60/min shared | bare |
| GET | `/paper-trading/prices?instrument_ids[]=` | yes | 60/min shared | bare `{server_time, prices_status, prices, missing}` |
| GET | `/paper-trading/underlyings?segment=` | yes | – | `{underlyings}` |
| GET | `/paper-trading/watchlist` | yes | – | `{data, max_size, prices_status}` |
| POST | `/paper-trading/watchlist` | yes | – | `{data}` (201 new, 200 already there) |
| DELETE | `/paper-trading/watchlist/{instrumentId}` | yes | – | **204**, empty body |

"60/min shared": `/prices`, `/instruments`, `/instruments/{id}`, `/candles` and `/day-targets` share **one**
60-per-minute budget per user. From Phase 4 the three option endpoints also count against it.

### Phase 2: Equity and the order engine (`pt/equity`)
| Method | Path | Wallet | Throttle | Response key |
|---|---|---|---|---|
| POST | `/paper-trading/orders/preview` | yes | – | bare (always 200, `ok` true/false) |
| POST | `/paper-trading/orders` | yes | **30/min** | `{order, trade, wallet}` (201 new, 200 repeat) |
| GET | `/paper-trading/orders?status=&segment=&per_page=&page=` | yes | – | paginated |
| DELETE | `/paper-trading/orders/{order}` | yes | – | `{order, wallet}` |
| GET | `/paper-trading/positions?segment=` | yes | – | `{positions, totals}` |
| POST | `/paper-trading/positions/{position}/square-off` | yes | – | `{order, trade, wallet}` |
| POST | `/paper-trading/positions/square-off-all` | yes | – | `{results, wallet}` (always 200) |
| GET | `/paper-trading/holdings` | yes | – | `{holdings}` |
| GET | `/paper-trading/trades?segment=&from=&to=&source=&per_page=` | yes | – | paginated |
| GET | `/paper-trading/wallet` | no | – | **extended**: + `blocked_balance`, `available_balance`, `unrealized_pnl`, `account_value`, `margin_used` |
| GET | `/paper-trading/wallet/transactions?per_page=&page=` | yes | – | paginated |

### Phase 3: Futures (`pt/futures`): no new endpoints
Futures (`FUT`) become tradable through the Phase 2 endpoints. New keys: `liquidation_risk` on position
rows, `maintenance_status` on `GET /wallet`. New realtime event: `position.closed`.

### Phase 4: Options (`pt/options`)
| Method | Path | Wallet | Throttle | Response key |
|---|---|---|---|---|
| GET | `/paper-trading/option-chain?underlying=&expiry=&strikes=` | yes | 60/min shared | bare |
| GET | `/paper-trading/option-analytics?underlying=&expiry=` | yes | 60/min shared | bare |
| GET | `/paper-trading/options/scalping/context?underlying=&expiry=` | yes | 60/min shared | bare |

New keys on position rows: `option_type`, `strike_price`, `expiry_date`. New realtime event: `chain.updated`.

### Phase 5: Commodity (`pt/commodity`): no new endpoints
The existing endpoints with `segment=commodity` and MCX underlyings. New keys on **every** instrument:
`value_per_point_per_lot`, `spec_verified`. New rejection: `spec_unverified`.

### Phase 6: IPO (`pt/ipo`, Days 21–23)
| Method | Path | Wallet | Throttle | Response key |
|---|---|---|---|---|
| GET | `/paper-trading/ipos?status=` | yes | – | `{ipos}` (not paginated) |
| GET | `/paper-trading/ipos/{ipo}` | yes | – | `{ipo}` |
| POST | `/paper-trading/ipos/{ipo}/apply` | yes | **30/min** | `{application, wallet}` (201) |
| GET | `/paper-trading/ipo-applications?status=` | yes | – | `{applications}` (not paginated) |
| DELETE | `/paper-trading/ipo-applications/{application}` | yes | – | `{application, wallet}` (200) |

`GET /segments` gains an `ipo` row while IPO is enabled. New realtime event: `ipo.application.updated`.

## 2. Realtime (Laravel Reverb, Pusher protocol, all **private** channels)

Channel auth: `POST /broadcasting/auth` (**not** under `/api/v1`) with the Bearer token, form fields
`socket_id` and `channel_name`. Success is `200 {"auth": "..."}`. A refusal is 403. A bad or missing token
is `401` once `fix/broadcast-auth-401` is live (a 302 redirect before that, see §7): treat any non-200 as "refused".
With Echo, listen with a leading dot (`.prices.updated`) because the events use `broadcastAs`.

| Channel (client name) | Event | Phase | Auth requires | Payload |
|---|---|---|---|---|
| `private-paper-trading.prices.{segment}` with segment `equity`, `futures`, `options`, `commodity`, `index` | `prices.updated` | 1 | active wallet + segment enabled (`index`: any segment enabled) | `{ts, prices:[{id, ltp, ch, chp, oi}]}`: changed prices only, ≤200 per message |
| `private-paper-trading.user.{userId}` | `order.updated` | 2 | owner + active wallet (from Phase 2) | `{order, trade, position, wallet}` |
| same | `position.closed` | 3 | same | `{reason, instrument_id, symbol, quantity, price, realized_pnl, trade_id, message}` |
| `private-paper-trading.chain.{underlyingId}.{expiry}` | `chain.updated` | 4 | active wallet + underlying's segment enabled + configured expiry | `{ts, spot, atm_strike, rows:[...]}`: changed strikes only, ≤200 rows per message |
| `private-paper-trading.user.{userId}` | `ipo.application.updated` | 6 | same as `order.updated` | `{application, ipo:{id, company_name, status}, message}` |

Commodity options (MCX `CE`/`PE`) come on `prices.commodity`, **not** on `prices.options`.

## 3. Field names that differ (traps)

| Where | Names / types |
|---|---|
| REST price block (`price` of an instrument) | `ltp`, `change`, `change_percent` (string) |
| `prices.updated` | `ltp`, `ch`, `chp` (short). Map both to one model |
| `GET /prices` | `prices` is an **object keyed by instrument id as a string**, not a list; `missing` is a list of ids |
| `instrument_type` | uppercase `EQ`, `INDEX`, `FUT`, `CE`, `PE` |
| `option_type` | lowercase `ce`, `pe` or `null` |
| `strike_price` | instrument: ≥2 decimals (`"24500.00"`); position: 4 decimals (`"24500.0000"`); chain `strike`: 4 decimals |
| `GET /wallet` → `balance` | JSON **number** (may have no `.0`); every other wallet money field is a string |
| Order/cancel/square-off/IPO `wallet` block | 3 strings: `balance`, `blocked_balance`, `available_balance` |
| Option analytics `underlying` | a **string** (name); chain and scalping use an object `{id, name, spot}` |
| `quantity` everywhere | contracts/units, never lots. `lots` is accepted in requests only |
| IPO `invalid_price` extras | `lowest`, `highest` are 2-decimal strings while IPO prices are 4 decimals |

## 4. Enums

| Field | Values |
|---|---|
| segment (instrument) | `equity`, `futures`, `options`, `commodity`, `index` |
| `/segments` keys | `equity`, `futures`, `options`, `commodity` (+ `ipo` only when enabled; never `index`) |
| `closed_reason` | `null`, `disabled`, `weekend`, `holiday`, `outside_hours` |
| `prices_status` | `live`, `paused` |
| exchange | `NSE`, `BSE`, `NFO`, `BFO`, `MCX` |
| underlying `kind` | `index`, `stock`, `commodity` |
| candle `interval` | from `chart.intervals` (seeded `5minute`, `15minute`, `day`) |
| order `side` | `buy`, `sell` |
| `order_type` | `market`, `limit` |
| order `status` | `pending`, `executed`, `cancelled`, `rejected`, `expired` |
| order/trade `source` | `user`, `auto_square_off`, `expiry`, `quarter_end`, `ipo_allotment` |
| `position_effect` | `open`, `add`, `reduce`, `close`, `reverse` |
| position `side` | `long` (net > 0), `short` (otherwise, **including 0**) |
| `liquidation_risk` / `maintenance_status` | `ok`, `warning`, `critical`, `null` |
| `position.closed.reason` | `auto_square_off`, `expiry` |
| ledger `type` / `reference_type` | `credit`, `debit` / `subscription_payment`, `paper_trade`, `quarter_reset` |
| IPO `status` | `upcoming`, `open`, `closed`, `allotted`, `listed` |
| IPO application `status` | `applied`, `allotted`, `not_allotted`, `cancelled`, `listed` |
| IPO `category` | `mainboard`, `sme` |

## 5. Errors and rejection reasons

| Status | Body | App behaviour |
|---|---|---|
| 401 | `{"message":"Unauthenticated."}` | Log out, go to login |
| 403 | `{"message":"An active Paper Trading subscription is required.","required":"paper_trading_subscription"}` | Subscription screen. Runs before validation |
| 403 | `{"message":"This segment is not available yet.","reason":"segment_disabled"}` (read endpoints) or `"This market segment is not available right now."` (order engine) | Hide the segment, no toast. Key on `reason`, not the text |
| 404 | `{"message":"..."}` (text varies, can be empty) | "Not found". Also used for other users' orders and positions |
| 404 | `{"message":"No previous trading day data for this instrument.","reason":"no_previous_day_data"}` | Day's Targets: show "not available" |
| 404 | `{"message":"No such underlying.","reason":"underlying_not_found"}` | Option screens: back to the underlying list |
| 422 | `{"message","errors":{field:[...]}}` | Form validation |
| 422 | `{"message","reason", ...extra}` | Friendly message from the table below |
| 429 | `{"message":"Too Many Attempts."}` + `Retry-After` | "Slow down", retry later |

`POST /orders/preview` never answers 422 for a refusal: it is `200` with `ok:false` and `reason` only (no
message, no extras).

| reason | Exact server message | Extra keys | Phase |
|---|---|---|---|
| `wallet_inactive` | Your Paper Trading subscription is not active. | – | 2 (race only) |
| `segment_disabled` (403) | This market segment is not available right now. | – | 2 |
| `instrument_unavailable` | This instrument cannot be traded right now. | – | 2 |
| `market_closed` | The market is closed. | – | 2 |
| `price_unavailable` | No live price is available for this instrument. | – | 2 |
| `stale_price` | Live prices are paused. Please try again shortly. | – | 2 |
| `invalid_quantity` | The quantity is not allowed for this instrument. | `lot_size` (orders) or `min_lots`, `max_lots` (IPO) | 2 |
| `exceeds_freeze_quantity` | The quantity is above the exchange freeze limit. | `max_quantity` | 2 (real from 3) |
| `exceeds_max_order_size` | The quantity is above the largest order size allowed. | `max_quantity` | 2 |
| `invalid_price` | The limit price is not allowed. | none, or `tick_size`, or `lowest`+`highest` | 2 |
| `limit_orders_disabled` | Limit orders are switched off. | – | 2 |
| `insufficient_funds` | Not enough available balance for this order. | `required`, `available` | 2 |
| `short_selling_not_allowed` | Selling more than you hold is not allowed. | – | 2 |
| `cash_negative_lock` | Your account is limited to closing positions only. | – | 2 |
| `cancel_not_allowed` | This cannot be cancelled any more. (orders) / This application can no longer be cancelled. (IPO) | – | 2 / 6 |
| `contract_expired` | This contract has expired. | – | 3 |
| `expiry_cutoff_passed` | This contract is too close to expiry to trade. | – | 3 |
| `option_writing_not_allowed` | Selling options is not allowed. | – | 4 |
| `invalid_expiry` | This expiry is not available. | – | 4 |
| `spec_unverified` | This contract is not open for trading yet. | – | 5 |
| `ipo_not_open` | This IPO is not open for applications. | – | 6 |
| `ipo_already_applied` | You have already applied for this IPO. | – | 6 |
| `ipo_investment_limit` | The application is above the retail investment limit. | `amount`, `limit` | 6 |
| `watchlist_full` | Your watchlist is full (N instruments). | – | 1 |

A retried `client_order_id` whose first attempt was refused returns the same 422 **without** the extra
keys. Use a new UUID for a new attempt.

## 6. Rate limits

- 60/min, shared per user: `/prices`, `/instruments`, `/instruments/{id}`, `/candles`, `/day-targets`, and
  from Phase 4 `/option-chain`, `/option-analytics`, `/options/scalping/context`.
- 30/min: `POST /orders`, `POST /ipos/{ipo}/apply`.
- Everything else: no throttle, but do not poll. Use the realtime channels for live prices and chains.

## 7. Backend issues found while writing this plan: all fixed (20 Nov 2026)

Each fix was committed on the branch that introduced the issue, so it reaches the live server **with that
phase's push**. The phase files describe the fixed behaviour. Keep the "defensive parsing" column anyway
(it costs nothing and protects against an older server).

| # | Phase | Was | Now (fixed on branch) | Defensive parsing |
|---|---|---|---|---|
| 1 | 1 | `POST /broadcasting/auth` with a bad/expired token returned a **302 redirect** to the admin login | `401 {"message":"Unauthenticated."}` (`fix/broadcast-auth-401`, pushed to `main` on its own, **not** with a phase) | Treat any non-200 as refused |
| 2 | 2 | `order.updated` → `position` could be a flat row (`net_quantity: 0`, `side: "short"`) | `position: null` when there is no open position (`pt/equity`) | Treat `net_quantity == 0` as no position |
| 3 | 3 | No wallet row → `GET /wallet` lacked `maintenance_status` | Key always present (`"ok"` with no wallet) (`pt/futures`) | Missing key = `null` |
| 4 | 4 | `GET /underlyings` listed option expiries the option endpoints reject | `expiries.options` lists exactly the accepted expiries (`pt/options`) | Still handle `invalid_expiry` |
| 5 | 4 | Option-expiry `position.closed` said "settled at the last price" | "Position closed: the option expired and was settled at its intrinsic value." (`pt/options`) | Show the server `message` |
| 6 | 5 | Chain rows and scalping legs had no `spec_verified` | Every `ce`/`pe` leg carries `spec_verified` (`pt/commodity`) | Still handle `spec_unverified` |
| 7 | 6 | IPO apply response/event had `allotted_lots: null`, `allotted_amount: ""` | `0` / `"0.00"` (`pt/ipo`) | Parse null/empty as 0 |
| 8 | 6 | Day 23 missing; quarter end skipped IPO holds; reconcile ignored them | Day 23 built: listing, quarter-end release, reconcile (`pt/ipo`) | – |
