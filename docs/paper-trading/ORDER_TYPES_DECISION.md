# Order types — backend answer (2026-11-21)

Reply from the backend developer to the app's question about
`order_type_selector.dart` / the order sheet.

| Type | Phase | Notes |
|---|---|---|
| Market | 2 | Always offered |
| Limit | 2 | Sends `limit_price` as a **string**, in tick-size steps. If an order returns `limit_orders_disabled`, hide Limit |
| SL (stop-limit) | 6b (`pt/stop-orders`, after IPO) | `trigger_price` + `limit_price` |
| SL-M (stop-market) | 6b | `trigger_price` only |
| GTT option | 6b | `validity: "gtt"`, stays open up to 30 days |
| CO, BO, AMO, OCO | never | Not supported, no plans — removed from the app |

- In Phase 1 every Buy/Sell button stays disabled ("Trading opens soon").
- SL, SL-M and GTT ship switched off. Hide them if the server answers
  `stop_orders_disabled` or `gtt_disabled`.
- Details live in the backend's `APP_DEVELOPMENT_PLAN/PHASE_6b_Stop_Loss_and_GTT.md`
  (not received yet).

## How the app implements it
- `OrderType` enum has `market, limit, slLimit, slMarket` only.
- `orderAvailabilityProvider` (`OrderAvailability`) says what is currently
  allowed: Limit on by default; stop orders and GTT off by default. The order
  sheet builds its dropdown from it, so going live = flipping this provider.
