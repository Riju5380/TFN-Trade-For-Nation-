# Phase 2 — "Done when" checklist: test report

**Date:** 23 Nov 2026 · **Server:** production (`tradefornation.tech`) · **Build:** Android emulator
(API 37), app branch `start-paper-trading` · **Account:** the test account with an active wallet ·
**Equity:** enabled, market open (09:15–15:30 IST).

All results below come from real orders on the live server through the app (screens) or the API (where
noted). Screenshots are in [`phase2-screenshots/`](phase2-screenshots/). Automated tests: 264 pass.

## Result summary

| # | Checklist item (PHASE_2 §8) | Result |
|---|---|---|
| 1 | Market buy and sell fill; positions and wallet update immediately | **PASS** |
| 2 | Limit order stays `pending`, shows held money, fills via `order.updated` | **PASS** |
| 3 | Cancel releases held money; cancelling a filled order shows "already filled" | **PASS** |
| 4 | Short sell works (margin in preview and blocked after); blocked with the right message when the admin switches it off | **PARTIAL** — short sell passes; the "switched off" half needs the admin |
| 5 | Every rejection reason in §9 readable; preview `ok:false` disables Confirm | **PARTIAL** — 6 reasons verified live, the rest by unit test only |
| 6 | Double tap places one order; a retried timeout does not duplicate | **PASS** |
| 7 | Positions P&L ticks; stale prices show "—" | **PARTIAL** — prices tick live; position P&L refreshes on events, not continuously |
| 8 | Square-off one and all work; a failed item shows its message | **PASS** (failed-item message by test only) |
| 9 | Ledger matches the wallet (3 trades spot-checked) | **PASS** |
| 10 | Admin switches equity off: tab disappears, positions visible and closable, no crash | **NOT TESTED LIVE** — needs the admin; behaviour covered by tests |
| 11 | Pending limit orders show as `expired` after the close | **IN PROGRESS** — order placed, check after 15:30 IST |

## Details and evidence

### 1. Market buy and sell — PASS
Buy 1 ADANIENT at market filled at ₹2,714.60 (the preview said ₹2,714.30: the live price moved, and the
server's fill is what the app shows). The result view, the header balance, the Orders list, Positions,
Trades and the ledger all matched the server. A later market sell closed it at ₹2,713.80 with P&L −₹0.80, and
the wallet ended at exactly ₹10,00,000 − ₹0.80.
![ticket](phase2-screenshots/01-order-ticket-preview.png)
![buy executed](phase2-screenshots/02-market-buy-executed.png)
![trades](phase2-screenshots/14-trades.png)

### 2. Limit order pending, held money, fill via `order.updated` — PASS
- **Pending + held money:** limit buy 1 @ ₹2,500 stayed `pending`, the preview said "₹2,500.00 will be held
  until the order fills or is cancelled", and the result showed "Money held ₹2,500.00".
- **Fill pushed live:** a limit sell @ ₹2,700 was answered `pending`, then ~2 s later the server pushed
  `order.updated`; the open Orders list updated by itself and the app showed
  "Limit order filled: sold 1 ADANIENT at ₹2,700.00." (filled at the limit price, as documented).
![limit preview](phase2-screenshots/04-limit-preview-held-money.png)
![limit pending](phase2-screenshots/05-limit-order-pending.png)
![filled message](phase2-screenshots/10-realtime-limit-filled-message.png)

### 3. Cancel — PASS
Cancelling the pending limit buy released the ₹2,500 (balance back to ₹9,97,285.40). Cancelling an order
that had already filled (API, order 13) returns `422 {"reason":"cancel_not_allowed"}`; the app maps it to
"Already filled or closed, so it cannot be cancelled." and refreshes the list (covered by an automated test).
![cancelled](phase2-screenshots/06-limit-order-cancelled.png)

### 4. Short sell — PARTIAL
Sell 1 ADANIENT with no holding: the ticket showed "Margin blocked ₹406.17" and "This sell opens a short
position; margin ₹406.17 will be blocked." After confirming, the server showed `blocked_balance` /
`margin_used` = 406.16 (a cent less: the price ticked), and Positions listed it as **SHORT** with "Margin
blocked ₹406.16" and a correct loss sign (sold ₹2,707.70, price ₹2,709.80 → −₹2.10).
**Not tested:** turning `allow_equity_short_selling` off and checking `short_selling_not_allowed` — needs the admin.
![short preview](phase2-screenshots/07-short-sell-preview-margin.png)
![long and short](phase2-screenshots/08-positions-long-and-short.png)

### 5. Rejection reasons — PARTIAL
Verified live (server answer → readable text in the app):
| Server `reason` | Extras | App text |
|---|---|---|
| `insufficient_funds` | `required`, `available` | "Not enough balance. You need ₹1,35,43,500 but have ₹9,98,063 available." |
| `exceeds_freeze_quantity` | `max_quantity: 100000` | "The largest order allowed is 100000." |
| `invalid_price` | `lowest`, `highest` | "Limit price must be between ₹2,167 and ₹3,250." |
| `invalid_price` | none (tick rule) | "Limit price must be in steps of ₹10.00." |
| `cancel_not_allowed` | – | "Already filled or closed, so it cannot be cancelled." |
| `instrument_unavailable` (preview) | – | "This instrument cannot be traded right now." |

A preview with `ok:false` disables Confirm and shows the reason (screenshot 03).
**Not triggered live (mapping covered by unit tests only):** `market_closed`, `stale_price`,
`limit_orders_disabled`, `short_selling_not_allowed`, `cash_negative_lock`, `wallet_inactive`,
`price_unavailable`, `invalid_quantity`, `exceeds_max_order_size`, `segment_disabled`.
![invalid price](phase2-screenshots/03-invalid-limit-price-confirm-disabled.png)

### 6. No duplicate orders — PASS
Sent the same `client_order_id` twice (API): both answers were the same order (id 14) and only one position
existed. In the app Confirm is disabled while a request is in flight, a timeout is retried with the same id,
and any input change makes a new id (automated tests).

### 7. Positions P&L and stale prices — PARTIAL (needs a decision)
- Prices tick live everywhere a price is shown (Equity list, Watchlist, detail page, ticket header): watching
  ADANIENT for ~16 s the price moved ₹2,710.00 → ₹2,710.80 with no interaction.
- **Position P&L and LTP on the Positions tab are the server's values, refreshed** after the user's own
  trades, on `order.updated`, on pull-to-refresh and when the app resumes — not continuously. The spec says
  P&L must come from the server and the device must not compute it, so there is nothing to "tick" between
  refreshes unless the app polls `/positions` (the docs say not to poll). **Question for the backend
  developer: should the Positions tab refresh on a timer, or is event-driven refresh intended?**
- Stale or missing prices show "—" (list, detail, positions); a share loaded with a stale price becomes
  tradable once ticks arrive.
![before](phase2-screenshots/11-live-price-before.png)
![after](phase2-screenshots/12-live-price-after.png)

### 8. Square-off — PASS
- **One:** Exit on a long closed it at a −₹0.20 P&L, snackbar shown, list emptied.
- **All:** with a long (ADANIPORTS) and a short (ADANIENT) open, "Square off all" in the Equity chip closed
  both ("Closed 2 positions."); the server then had no positions and `blocked_balance` 0.00.
- A failed item's message in square-off-all is covered by an automated test; not triggered live.
![positions](phase2-screenshots/08-positions-long-and-short.png)
![all closed](phase2-screenshots/09-square-off-all-closed-2.png)

### 9. Ledger vs wallet — PASS
Newest ledger `balance_after` = ₹9,99,985.90 = wallet `balance`. Chain of the last six rows checks out, e.g.
997,287.50 + 2,700.00 = 999,987.50; 999,987.50 − 1,924.70 = 998,062.80; 998,062.80 + 2,707.70 = 1,000,770.50;
1,002,695.10 − 2,709.20 = 999,985.90. The first row is the quarter credit of ₹10,00,000 shown as "Quarter credit".
![wallet and ledger](phase2-screenshots/13-wallet-and-cash-ledger.png)

### 10. Admin switches equity off — NOT TESTED LIVE
Needs the admin to disable `equity`. Covered by automated tests: the Equity tab disappears
(`segments_tabs_test`), a `403 segment_disabled` on an order closes the ticket with no error toast, and
positions of a switched-off segment stay visible and closable (`portfolio_screens_test`).
**Request:** please switch equity off for a minute on request so this can be checked on a real device.

### 11. Limit orders expire at the close — IN PROGRESS
Placed **order 21**: limit buy 1 ADANIENT @ ₹2,300 (valid: inside the ±20% band and a multiple of the tick),
`pending`, ₹2,300 held, at 07:20 UTC (12:50 IST). **To check:** after 10:00 UTC (15:30 IST) open
Orders → Expired (or `GET /orders?status=expired`); the held ₹2,300 should be released.

## Findings for the backend

1. **Equity `tick_size` looks wrong.** ADANIENT reports `tick_size: "10.00"` while its price has paise
   (e.g. 2711.30), so a limit price like ₹2,718.20 is refused with a bare `invalid_price`. Only multiples of
   ₹10 pass. Probably should be `0.10` (or `0.05`) — please check the instrument master.
2. **Docs vs. wire — realtime.** The docs' Reverb key `6rlxnap1ecklik2hsxig` is rejected by production
   (`4001 Application does not exist`); the working key is `3d0ea153c3cd2c5091bf`. Event names are plain on the
   wire (`order.updated`, `prices.updated`); the leading dot in the docs only applies to Laravel Echo.
   Please update `BACKEND_API_STATUS.md` §1, §11 and the Phase 1/2 docs.
3. **Extra fields (fine, FYI):** `GET /wallet` now also has `maintenance_status`, and positions have
   `liquidation_risk`; the app ignores them for now.
4. **Reason naming:** a 200,000-share order returns `exceeds_freeze_quantity` (`max_quantity` 100000); the doc
   table lists `exceeds_max_order_size` for the same configured limit. The app handles both identically.
5. **Preview vs. fill price** differ by a few paise because the price moves between the two calls — expected.
6. **Candles: a `to` date in the future silently drops today** (found while building the chart, 23 Nov, market
   open). For ADANIENT, 5-minute candles:
   `from=2026-11-20&to=2026-11-23` → 123 candles, last at 07:40 UTC (today's session so far);
   `from=2026-11-20&to=2026-11-24` (or `-25`) → 75 candles, Friday only; `from=2026-11-23&to=…` → 0 candles.
   The same happens for `15minute` and `day` (today's daily candle appears only with `to` = today). The docs
   only say `to` must be after `from`. The app now ends the window today, so it works — but please document
   the rule or make `to` in the future behave like `to` = today.
