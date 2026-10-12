# Live Calls — Complete Guide (API contract + app implementation)

> One file for everything Live Calls. **Part A** is the backend contract (fields, endpoints,
> channel/event names, incident notes) as delivered by the backend team — a focused extract of
> `FLUTTER_APP_API_GUIDE.md` §5.27 / §10 (that file wins if the two ever disagree).
> **Part B** is how the Flutter app actually implements it.

---

# Part A — Backend API contract

_Originally: Phase 6 — Live Calls: Complete Integration Guide for the App Developer_

> **Audience:** the Flutter mobile app developer. This is the single, complete reference for the
> Live Calls feature — everything needed to show the feed, connect to realtime delivery, and
> handle every state a call can be in. It is a focused extract of
> `FLUTTER_APP_API_GUIDE.md` Sections 5.27 and 10 (the authoritative source — if the two ever
> disagree after a future change, that file wins and this one is stale), plus the admin-side
> business rules that shape what you'll actually receive.
>
> **Verified against the real code** as of **15 August 2026** — every field/endpoint/channel/event
> name below was confirmed against the actual `LiveCall` model, `Admin\LiveCallController`,
> `Api\LiveCallController`, `NewLiveCallPosted` event, and `LiveCallResource`, plus a live curl +
> Reverb walkthrough (create → publish → realtime delivery → outcome tracking), not just read
> from source. **Updated 15 Aug 2026:** added Segment, Time Frame, Validity, Options/Futures
> conditional fields (Strike Price/Option Type/Expiry Date), and a 5th outcome status
> (`"cancelled"`) — see Section 3's field table for the full, current shape.
>
> **Read this whole document before writing any Live Calls code.** The realtime half (Section 6)
> is the first WebSocket-based endpoint in this entire API — every other module in this backend
> is plain request/response HTTP.
>
> **⚠️ 18 Aug 2026 — read Section 6.2a before doing anything else if you're picking this up
> because "Live Calls isn't updating live in the app."** A real incident traced the entire chain
> end to end; the backend half is now fixed, but **the currently-installed app cannot work
> no matter what the backend does**, because of two app-side gaps that were already known but
> not yet acted on (see Part B §B11 of this file). Section 6.2a below
> is written specifically to walk you through fixing those two gaps.

---

## 1. What this feature is

An Admin posts a **Live Call** — a structured trading recommendation (stock symbol, Buy/Sell,
entry/target/stop-loss prices, a risk level, an optional chart image, an optional free-text
note) — either immediately or scheduled for a later time. Each call also carries a **Segment**
(Equity/Futures/Options/Commodity/Currency), a **Time Frame** (Intraday/Swing/Positional/Long
Term), and a **Validity** window (Today, or through a specific date). Every App User who
currently qualifies for that call's **audience** sees it appear in their app's Live Calls feed
instantly, timestamped, without needing to refresh. An Admin later marks a call's outcome
(Target Hit / Stop Loss Hit / Expired / Closed / Cancelled) once it's known — or the call
auto-expires on its own once its Validity window passes.

This is **not** a phone-number directory and involves **no telephony vendor of any kind** — an
earlier design iteration of this feature (a list of category → phone-number pairs, tap-to-dial)
was fully replaced before anything was built. Nothing about that earlier design survives.

## 2. What's built (as of 15 Aug 2026)

| Piece | Status |
|---|---|
| Admin panel — post/schedule/edit/delete a call, All Calls list, Call History, Risk Levels management | ✅ Complete |
| Segment, Time Frame, Validity, and Options/Futures-only fields (Strike Price/Option Type/Expiry Date) | ✅ Complete — added 15 Aug 2026, Section 3 |
| Scheduling — a scheduled call actually waits until its time before going live | ✅ Complete |
| Per-call audience eligibility (server-side, never trusted to the client) | ✅ Complete |
| Outcome tracking (Target Hit / Stop Loss Hit / Expired / Closed / Cancelled) | ✅ Complete — Cancelled added 15 Aug 2026 |
| Auto-expiry — a call past its Validity window is automatically marked Expired hourly, no admin action needed | ✅ Complete — added 15 Aug 2026 |
| `GET /api/v1/live-calls` — REST backlog for the app | ✅ Complete — Section 4 below |
| Realtime delivery over Laravel Reverb + Echo | ✅ Complete — Section 6 below |

Nothing about this feature is a placeholder or "coming soon" — every piece above is real,
working code, verified end-to-end.

**One naming note, in case you see an older reference somewhere:** this feature was briefly
called "Trading Calls" on the Admin Panel side for part of 14 Aug 2026, then renamed back to
"Live Calls" the same day — including a full rename of the underlying routes, permissions,
models, and database tables, not just the label. `GET /api/v1/live-calls` and everything in this
document already reflect the final name; nothing here needs to change.

---

## 3. Data model — every field you'll see

Both the REST backlog (Section 4) and the realtime broadcast (Section 6) return **the exact same
shape** — one Live Call object:

```json
{
  "id": 12,
  "symbol": "ADANIPOWER",
  "exchange": "NSE",
  "segment": "equity",
  "time_frame": "intraday",
  "action": "buy",
  "entry_price": "209.00",
  "target_price": "225.00",
  "stop_loss": "198.00",
  "strike_price": null,
  "option_type": null,
  "expiry_date": null,
  "risk_level": "High",
  "description": "Momentum breakout above resistance.",
  "chart_image_url": "https://.../storage/live-calls/charts/xyz.jpg",
  "audience": "paper_trading",
  "validity_type": "today",
  "validity_date": null,
  "status": "active",
  "published_at": "2026-08-14T09:15:00+00:00"
}
```

| Field | Type | Nullable? | Notes |
|---|---|---|---|
| `id` | integer | no | Stable identifier — use this as your list key/dedup key |
| `symbol` | string | no | e.g. `"ADANIPOWER"` — free text, admin-entered, not validated against a real ticker list |
| `exchange` | string | **yes** | e.g. `"NSE"` — optional when the admin posts the call |
| `segment` | string enum | no | One of `"equity"`, `"futures"`, `"options"`, `"commodity"`, `"currency"` — a fixed list (not admin-manageable), safe to hardcode a switch/label map on |
| `time_frame` | string enum | no | One of `"intraday"`, `"swing"`, `"positional"`, `"long_term"` — also fixed |
| `action` | string enum | no | Exactly `"buy"` or `"sell"` |
| `entry_price` | string (decimal) | no | Sent as a **string**, e.g. `"209.00"` — parse it as a decimal/double yourself, don't assume it arrives as a JSON number |
| `target_price` | string (decimal) | **yes** | Same string-decimal format as `entry_price` when present |
| `stop_loss` | string (decimal) | **yes** | Same string-decimal format as `entry_price` when present |
| `strike_price` | string (decimal) | **yes** | Only ever populated when `segment` is `"options"` — `null` for every other segment |
| `option_type` | string enum | **yes** | `"ce"` (Call) or `"pe"` (Put) — only ever populated when `segment` is `"options"`, `null` otherwise |
| `expiry_date` | string (date, `YYYY-MM-DD`) | **yes** | The contract's expiry — only ever populated when `segment` is `"options"` or `"futures"`, `null` for Equity/Commodity/Currency |
| `risk_level` | string | **yes** | The risk level's display name (e.g. `"Low"`, `"Medium"`, `"High"`) — this is an admin-manageable list, not a fixed enum; an Admin can rename/add/remove levels, so **don't hardcode a 3-item switch** on this value, just display whatever string arrives (or a generic style if `null`) |
| `description` | string | **yes** | Free-text note from the admin |
| `chart_image_url` | string (URL) | **yes** | A full, ready-to-load image URL (already resolved server-side) — `null` if no chart was attached |
| `audience` | string enum | no | One of `"all"`, `"paper_trading"`, `"course"`, `"paper_trading_or_course"` — see Section 5. This is informational only; you never need to filter on it yourself (Section 5 explains why) |
| `validity_type` | string enum | no | `"today"` (valid only through the calendar day it was published) or `"till_date"` (valid through `validity_date`) — informational; a call past its validity window is auto-flagged `"expired"` server-side, see the note below |
| `validity_date` | string (date, `YYYY-MM-DD`) | **yes** | Only populated when `validity_type` is `"till_date"` |
| `status` | string enum | no | One of `"active"`, `"target_hit"`, `"stop_loss_hit"`, `"expired"`, `"closed"`, `"cancelled"` on anything you'll ever receive (see the note on `"scheduled"` below) |
| `published_at` | string (ISO-8601) | no | When the call actually went live — use this for sorting/display, not `created_at` (which doesn't exist in this response at all) |

**A `"scheduled"` call is a 6th real value of `status` in the database, but you will never see
it** — a call sitting in `scheduled` state hasn't gone live yet, so it's excluded from both the
REST backlog and the realtime broadcast until an Admin publishes it (immediately or at its
scheduled time). By the time you ever see a Live Call object anywhere in this API, its `status`
is already one of the 5 listed above.

**`"expired"` can be set two ways** — an Admin manually marking it, or an automated hourly check
that flags any still-`active` call as `"expired"` the moment its `validity_type`/`validity_date`
window has passed. Both produce the exact same `status` value; you don't need to distinguish
them client-side.

**`"cancelled"` vs. `"closed"`** — two distinct, both admin-only, manual terminal states.
`"closed"` means the admin ended a still-reasonable call early (e.g. booking out before target).
`"cancelled"` means the admin is invalidating the call itself (e.g. posted in error, or market
conditions changed before it played out). Treat both as "this call is over, no further outcome
coming" — the distinction is informational for your history/filter UI, not something that
changes how you handle the object.

**Admin-only fields you will never receive** (deliberately excluded from this response, since
you have no use for them): who posted the call (`created_by_admin_id`), who marked its outcome
and when (`outcome_set_by_admin_id`, `outcome_set_at`), and `scheduled_for` (moot once it's live).

---

## 4. `GET /live-calls` — the REST backlog

`GET https://tradefornation.tech/api/v1/live-calls` (or your local dev base URL — see
`FLUTTER_APP_API_GUIDE.md` Section 2 for environment URLs)

**Headers:**
```
Authorization: Bearer <token>
Accept: application/json
```

**Response — `200`:**
```json
{
  "data": [
    { "id": 12, "symbol": "ADANIPOWER", "...": "... (see Section 3's field table)" }
  ]
}
```

- This is the **backlog** — every call this specific account currently qualifies for, newest
  `published_at` first, regardless of whether you were online when it went live.
- **Eligibility is decided 100% server-side, on every request, from your account's own current
  Paper Trading subscription / course-purchase status.** There is no query parameter to filter
  by audience, and sending one would do nothing — the server never trusts a client-supplied
  filter for this.
- Call this once on app start/resume to populate the feed, then rely on Section 6's realtime
  socket for anything posted while you're connected. **Don't poll this endpoint on a timer** —
  that's what the socket is for.
- No rate limit beyond requiring a valid token.
- Error shapes follow the same conventions as the rest of this API (see
  `FLUTTER_APP_API_GUIDE.md` Section 6): `401` for a missing/expired token, `500` for a genuine
  server error. There's no `422`/`403` case specific to this endpoint — it takes no input to
  validate and has no permission tier beyond "logged in."

---

## 5. Audience — who sees which call, and why you never have to filter

Every call carries exactly one `audience` value, chosen by the Admin at post time:

| `audience` value | Who qualifies |
|---|---|
| `all` | Every logged-in App User |
| `paper_trading` | Only users with a currently **active** Paper Trading subscription (their wallet's quarter hasn't expired) |
| `course` | Only users who currently have access to **at least one** course (any course, any reason — a real completed purchase, or an Admin-comped grant) |
| `paper_trading_or_course` | Either of the two conditions above, whichever is true |

**The critical thing to understand: this check happens once, server-side, at the moment the
call is published** (either immediately, or when a scheduled call's time arrives) — not at the
moment you fetch the feed or subscribe to the socket. If you don't qualify for a call's
audience, the server never sends it to you at all, over either channel. There's nothing for you
to filter, hide, or gray out client-side — an ineligible user's `GET /live-calls` response and
realtime channel simply never contain that call in the first place.

**A consequence worth knowing:** if a user's Paper Trading subscription later expires, or their
course access is later revoked, calls *already delivered* to them before that point are **not**
retroactively removed from their backlog. Eligibility is a one-time gate at publish time, not a
continuously-re-evaluated filter — same principle as an already-approved certificate not being
un-approved if a course purchase later expires elsewhere in this API.

---

## 6. Realtime delivery over Laravel Reverb + Echo

**This is the first WebSocket-based endpoint in this entire API.** Read this whole section
before wiring it in — the connection setup is genuinely different from the plain HTTP calls
everywhere else in this backend.

### 6.1 What server this is

**Laravel Reverb** — a self-hosted WebSocket server that speaks the same wire protocol as
Pusher Channels. Any Pusher-compatible client library works against it, including the official
`pusher_channels_flutter` package, or a raw WebSocket client implementing the Pusher protocol.
**You do not need an actual Pusher account or API key from pusher.com** — this is entirely
self-hosted by this backend, Pusher-compatible in protocol only.

### 6.2 Connection details

Ask the backend team to reconfirm these before every build that ships — Reverb credentials are
per-environment and can be rotated:

| Setting | Local dev value | Production value (set 18 Aug 2026) |
|---|---|---|
| `key` (public app key — safe to embed) | `6rlxnap1ecklik2hsxig` | `6rlxnap1ecklik2hsxig` (same value, reused deliberately — see 6.2a) |
| `host` | `localhost` | `tradefornation.tech` — **the public domain, not an internal server address** |
| `port` | `8080` | `443` |
| `scheme` | `http` | `https` (connect over `wss://`) |

**Never ask for or embed the Reverb app *secret*** — that's a server-side-only credential used
to sign broadcasts from the backend itself; it has no role in the app's connection and must
never appear in client code.

**The production `host`/`port`/`scheme` above route through the same nginx that serves the REST
API**, not a direct connection to Reverb's internal process — see 6.2a for why that distinction
matters and almost caused a second bug.

### 6.2a — 18 Aug 2026 incident: why realtime delivery didn't work, and exactly what to change

**Symptom reported:** an admin posted a new Live Call with "Publish Now" and it never appeared
in the app in realtime. This section is the full trace of what was wrong and what's still left
to fix on the app side — read it in order, since the backend and app problems were layered on
top of each other and look identical from the outside (a call that just never arrives).

**What was wrong on the backend (now fixed, nothing more for you to do here):**

1. **Reverb wasn't running in production at all.** `docker/entrypoint.sh` only ever started
   php-fpm and nginx — nothing ran `php artisan reverb:start`. `NewLiveCallPosted`'s broadcast
   failed every single time, silently, by design (`LiveCallController::broadcastSafely()` swallows
   the exception so a dead Reverb never blocks an admin from actually saving a call). **Fixed**
   by adding `supervisord` (`docker/supervisord.conf`) to run nginx, php-fpm, and Reverb together
   as three supervised, auto-restarting processes.
2. **nginx had no route to Reverb at all.** Even with Reverb running, nothing exposed it outside
   the container. **Fixed** by adding an `/app/` location block in `docker/nginx.conf` that
   proxies WebSocket upgrade requests through to Reverb's internal port — this is *why* the
   production `host`/`port` in the table above is the same public domain/port as the REST API,
   not a separate address you connect to directly.
3. **`REVERB_APP_KEY` (and its siblings) were never actually set in the production
   environment.** This is the subtle one: Reverb's app registry (`config/reverb.php`) is keyed
   strictly off `env('REVERB_APP_KEY')`. With it unset, Reverb still *accepts* an incoming
   WebSocket upgrade (you'd see a `101 Switching Protocols` in dev tools) but then immediately
   closes the connection once it checks the key and finds no match — which looks almost
   identical to a routing problem from the outside, but isn't. **Fixed** by setting
   `REVERB_APP_ID`/`REVERB_APP_KEY`/`REVERB_APP_SECRET` in the production environment, reusing
   the same values already used in local dev (deliberate — see the next point).

**What's still wrong on the app side (this is what you need to fix):**

4. **The shipped app is compiled with local-dev connection defaults.**
   Part B §B11 of this file already documented this as a known
   gap: `ReverbConfig`'s compiled-in defaults are `host: localhost`, `wsPort: 8080`,
   `encrypted: false` — placeholders, "pending real values from the backend team." Those real
   values are now the production row of the table in 6.2 above. **`localhost` on a phone means
   the phone itself** — a build with these defaults can never connect to your server no matter
   what the backend does. Every real build must pass the production values via `--dart-define`
   (check `lib/core/realtime/reverb_config.dart` for the exact flag names it reads — Section 5
   of Part B confirms every field is `--dart-define`-overridable, mirroring
   `ApiConfig.baseUrl`'s existing pattern, but the literal flag names live in that file, not
   here). At minimum, your build command needs the equivalent of:
   ```
   --dart-define=REVERB_KEY=6rlxnap1ecklik2hsxig
   --dart-define=REVERB_HOST=tradefornation.tech
   --dart-define=REVERB_WS_PORT=443
   --dart-define=REVERB_WSS_PORT=443
   --dart-define=REVERB_ENCRYPTED=true
   ```
   (Confirm the exact `--dart-define` key names against `reverb_config.dart` yourself — the
   values above are what they must *resolve to*, not necessarily the literal flag spelling.)
5. **There is no polling fallback**, also already flagged in Part B §B11.
   Once the socket connection fails or drops for *any* reason — a future Reverb restart, a
   network blip, a misconfigured build like the one in point 4 — the app currently has no way to
   recover other than the user manually pulling to refresh the Live Calls screen. Section 6.6
   below (step 5) already recommends the fix: poll `GET /live-calls` on an interval (e.g. every
   60 seconds) whenever the socket is disconnected, and stop polling the moment it reconnects.
   This isn't optional hardening — it's the difference between "a future outage is invisible
   until someone happens to open the app" and "a future outage self-heals within a minute."

**How to verify your fix actually works, independent of the rest of the app:** open a browser
console anywhere (doesn't need to be the app) and run:
```js
new WebSocket('wss://tradefornation.tech/app/6rlxnap1ecklik2hsxig?protocol=7&client=js&version=8&flash=false')
```
Check `readyState` after a moment — `1` (OPEN) means the key/routing/Reverb chain is genuinely
working end to end. `3` (CLOSED) right after a `101` in the Network tab means the key still
doesn't match production's actual value (ask the backend team to re-confirm it wasn't rotated);
anything other than `101` in the Network tab at all means the routing itself is broken again
(backend problem, not yours).

### 6.3 Authenticating the connection — the part most likely to trip you up

Every **private** channel subscription (see 6.4) makes your Pusher/Reverb client library call
`POST /broadcasting/auth` internally, sending `channel_name`/`socket_id` in the body. **This
endpoint requires the exact same `Authorization: Bearer <token>` header as every other
authenticated endpoint in this API** — not a session cookie, not a separate socket-specific
token.

You must configure your client library to attach your existing Sanctum bearer token as an
`Authorization` header on its internal auth requests. Most Pusher-protocol client libraries
expose an `authEndpoint` option plus a way to set custom headers on it (e.g. an `auth.headers`
config) — use that, pointed at `/broadcasting/auth` on the same host as the REST API.

If the header is missing, malformed, or the token is invalid/expired, the auth request fails
silently from the socket's point of view — your subscription just never receives anything, with
no obvious client-side error. **If calls aren't arriving, check this first.**

### 6.4 The channel

Subscribe to a **private** channel named:

```
live-calls.user.{your_user_id}
```

using your own numeric user id (from `GET /user`, `FLUTTER_APP_API_GUIDE.md` Section 5.6). Most
client libraries prepend the `private-` prefix automatically when you request a private
subscription — you typically pass `live-calls.user.{id}` to the library's "subscribe to private
channel" method, not `private-live-calls.user.{id}` literally; check your specific library's
convention.

**This channel is yours alone.** Subscribing to any *other* user's channel — even with a
perfectly valid token of your own — is rejected with a `403` at the `/broadcasting/auth` step.
The server checks only that the channel's `{userId}` matches the authenticated token's actual
owner; it does not re-run audience eligibility here (that already happened server-side when the
call was published — see Section 5).

### 6.5 The event

Listen for:

```
.live.call.posted
```

**The leading dot matters.** This is a Pusher "client event naming" convention most libraries
require for a custom-named broadcast event (as opposed to their own internal
connection/subscription events, which don't use a leading dot). Omit it and your listener will
silently never fire, even though the event genuinely arrived over the socket.

**Payload:** identical shape to a single item from `GET /live-calls`'s `data` array — see
Section 3's full field table. This is deliberate: you can reuse exactly one parsing
model/deserializer for both the initial REST fetch and every live event. You never need to tell
the two apart at the parsing layer, only at the "where did this row come from" layer (both cases
just mean "append/prepend to my local list").

### 6.6 Recommended integration flow

1. **On app start/resume/login:** call `GET /live-calls` (Section 4) to populate the feed with
   everything already posted and currently eligible for this user.
2. **Open the Reverb connection** and subscribe to your own private channel (Section 6.4),
   authenticated per Section 6.3.
3. **Every `.live.call.posted` event received while connected:** prepend it to your local list.
   It is always a newly-published call — never something already present in your step-1 fetch.
4. **On reconnect, after any disconnection** (app backgrounded, network drop, socket server
   restart): re-fetch `GET /live-calls` once before resuming the listener. The socket has **no
   "replay missed events" feature** — anything published while you were disconnected is only
   recoverable via the REST endpoint, not resent over the socket once you reconnect.
5. **If the connection can't be established at all** (Reverb unreachable — see the known
   production gap in Section 6.2): this is not fatal to the feature. `GET /live-calls` always
   works independently of the socket and returns the exact same data. A reasonable fallback is
   polling that endpoint on an interval (e.g. every 60 seconds) whenever the socket connection
   is down, and stopping the poll the moment it reconnects — don't leave both the socket and a
   polling loop running simultaneously once the socket is healthy.

### 6.7 What you will never receive over the socket (or the REST endpoint)

- A call whose `audience` you don't currently qualify for — see Section 5. The server never
  sends it to your channel in the first place; there is nothing to filter client-side.
- A `scheduled` call that hasn't gone live yet — see Section 3's note on the `status` field.
- Any admin-only field (who posted it, who marked its outcome) — see Section 3.

---

## 7. Error handling

This module follows the exact same error conventions as the rest of the API — see
`FLUTTER_APP_API_GUIDE.md` Section 6 for the full reference table. In practice, for the one REST
endpoint this feature has:

| Status | When |
|---|---|
| `401` | Missing, invalid, or expired Bearer token |
| `500` | A genuine server-side error |

There is no `422` (this endpoint takes no request body/query params to validate) and no
endpoint-specific `403` (every authenticated user can call `GET /live-calls`; audience filtering
happens transparently within the response, not as an access-denied error).

For the realtime connection specifically, a failed `/broadcasting/auth` call (Section 6.3) is
the one thing to watch for — it fails silently from the socket library's perspective rather than
surfacing as a normal HTTP error your app code sees directly, which is why Section 6.3 calls it
out as the most likely integration trip-up.

---

## 8. Quick integration checklist

- [ ] `GET /live-calls` wired in and called on app start/resume, populating the feed
- [ ] Parsing model built once, reused for both the REST `data[]` items and realtime event payloads (Section 3)
- [ ] **⚠️ Not done as of 18 Aug 2026 — blocks realtime entirely:** Reverb/Pusher client built
      with the *production* `key`/`host`/`port`/`scheme` via `--dart-define` (Section 6.2a,
      point 4) — the currently-shipped build still has `localhost` compiled in, which can never
      work on a real device
- [ ] `/broadcasting/auth` requests carry the `Authorization: Bearer <token>` header (Section 6.3)
- [ ] Subscribed to `live-calls.user.{your_own_user_id}` — never a hardcoded or guessed id
- [ ] Listening for `.live.call.posted` (leading dot included)
- [ ] Reconnect handling re-fetches `GET /live-calls` before resuming the listener (Section 6.6)
- [ ] **⚠️ Not done as of 18 Aug 2026:** a polling fallback for when the socket can't connect at
      all (Section 6.2a point 5, Section 6.6 step 5) — currently the only recovery from any
      socket failure is the user manually pulling to refresh
- [ ] UI treats `risk_level` as an arbitrary string, not a hardcoded 3-way switch (Section 3)
- [ ] `entry_price`/`target_price`/`stop_loss`/`strike_price` parsed as decimals from their string representation, not assumed to be JSON numbers (Section 3)
- [ ] Strike Price/Option Type/Expiry Date UI only shown when `segment` is `"options"` (strike/type) or `"options"`/`"futures"` (expiry) — all three are `null` for every other segment (Section 3)
- [ ] Call History/filter UI accounts for all 5 real outcome values (`target_hit`/`stop_loss_hit`/`expired`/`closed`/`cancelled`), not just 4 (Section 3)
- [ ] No client-side audience filtering logic exists anywhere — trust the server completely (Section 5)

---

## 9. Where this fits in the bigger picture

This document covers Phase 6 only. For everything else this backend exposes (Auth, News,
Certificates, Courses, Exams, Paper Trading subscriptions), see `FLUTTER_APP_API_GUIDE.md` —
the complete, always-current reference for the full API surface. If anything in this document
ever appears to contradict that file, treat `FLUTTER_APP_API_GUIDE.md` as authoritative and flag
the mismatch to the backend developer, since this document is a point-in-time extract of it.

**Not part of this phase, in case you're tempted to build ahead of the backend:**
- Realtime Community Chat — a separate module, not started yet, though it will reuse this same
  Reverb server once it's built.
- Actual live stock-price data feeding into a call's entry/target/stop-loss in real time — a
  Live Call's prices are static values the Admin typed in at post time, not a live market feed.
- Any way for the app itself to *post* a Live Call — this is entirely Admin-only, by design.

---

# Part B — App-side implementation

> Section numbers in Part B are prefixed `B` (e.g. §B6); plain section numbers (e.g. §6.2a) refer to Part A.

## B1. What Live Calls is, from the app's side

An Admin posts a structured trading recommendation (symbol, Buy/Sell, entry/
target/stop-loss, risk level, optional chart image, optional note). Every
eligible logged-in user sees it appear in their feed — once from a REST fetch
on app start, and instantly afterward over a WebSocket if a new one is posted
while they're using the app. There is no app-side gating logic: the backend
decides eligibility per call at publish time, so an ineligible user's feed and
socket simply never contain that call (Part A §5).

This is the app's **first realtime feature** — every other module talks to the
backend over plain request/response HTTP.

## B2. Feature history — why the old files are gone

Live Calls went through two earlier designs before landing on the current one:

1. **Phone-dial categories** (31 Jul 2026) — a list of category → phone-number
   pairs, tap-to-dial. Fully scrapped before anything backend-side was built.
2. **Admin message board** (08 Aug 2026) — a simple broadcast: header +
   description + timestamp, modeled by `AdminMessage` and rendered by
   `AdminMessageCard`, with dummy data in `mock_data/live_call_messages.dart`.
3. **Structured trading-call feed** (14–17 Aug 2026, current) — the backend
   rebuilt the feature around a real `LiveCall` model with segments, time
   frames, prices, and realtime delivery.

The 17 Aug 2026 rebuild deleted the second design's files outright rather than
extending them, since nothing about their shape carried over:

- `lib/features/live_calls/models/admin_message_model.dart` — deleted
- `lib/features/live_calls/widgets/admin_message_card.dart` — deleted
- `lib/mock_data/live_call_messages.dart` — deleted (4 hardcoded dummy
  messages with `publishedAt` relative to `DateTime.now()`, so the feed always
  looked freshly posted — pure Phase 1 placeholder data)

See `REQUIREMENTS.md` §5a for the full client-facing history and
`PROGRESS.md`'s 08 Aug / 17 Aug entries for the dated changelog.

## B3. Data model

`lib/features/live_calls/models/live_call_model.dart` defines `LiveCall` and
six enums (`LiveCallSegment`, `LiveCallTimeFrame`, `LiveCallAction`,
`LiveCallOptionType`, `LiveCallAudience`, `LiveCallValidityType`,
`LiveCallStatus`). It's the single parsing model for **both** delivery paths —
the REST backlog and the realtime event decode through the same
`LiveCall.fromJson`, since the backend sends an identical JSON shape either way
(Part A §6.5).

A few app-side choices worth knowing:

- **`riskLevel` is a raw `String?`, not an enum.** The backend treats risk
  levels as an admin-manageable list (add/rename/remove anytime), so the app
  renders whatever string arrives instead of hardcoding a 3-way switch.
- **Prices arrive as JSON strings and are parsed with `double.parse`.**
  `entryPrice`, `targetPrice`, `stopLoss`, and `strikePrice` are never trusted
  to arrive as JSON numbers.
- **`LiveCallStatus` has no `scheduled` case.** The backend never returns a
  scheduled call to the app-facing API, so the enum only models the 5 states
  the app can ever actually see.
- **`.label` extension getters** (`LiveCallSegmentLabel`, `LiveCallTimeFrameLabel`,
  `LiveCallOptionTypeLabel`, `LiveCallStatusLabel`) provide the human-readable
  strings used in the UI, kept out of the model class itself.

## B4. Repository layer

`lib/features/live_calls/repository/live_calls_repository.dart` defines the
abstract `LiveCallsRepository`:

- `fetchBacklog({token})` → `GET /live-calls`, parses the `data[]` array into
  `List<LiveCall>`.
- `listenForNewCalls({userId, token})` → returns a `Stream<LiveCall>` by
  subscribing to the user's private Reverb channel and mapping each payload
  through `LiveCall.fromJson`.
- `connectionStatus` → a `Stream<bool>` forwarding
  `ReverbSocketService.connectionStatus`, `true` on connect/reconnect and
  `false` on any disconnect. Added 18 Aug 2026 so the provider can drive a
  polling fallback (§B6, §B11) — see Part A §6.2a.

`ApiLiveCallsRepository` is the real implementation — genuinely wired to
`ApiClient` for the REST call and `ReverbSocketService` for the socket, not a
mock. It's the first repository in the app that combines a REST call and a
realtime socket subscription behind one interface, per the pattern in
`ARCHITECTURE.md` ("repository is the only layer that talks to the backend").

`liveCallsRepositoryProvider` exposes it; widget tests override it with
`FakeLiveCallsRepository` (§B9 below) so no real network/socket is ever touched
in tests.

## B5. Realtime infra — `lib/core/realtime/`

This directory is **generic WebSocket infrastructure, not Live-Calls-specific**
— Part A §9 already flags that Community Chat is expected to
reuse this same Reverb server once it's built, so nothing here assumes a
particular channel or event name.

- **`reverb_config.dart`** — `ReverbConfig`, a static class holding the
  connection settings (`key`, `host`, `wsPort`, `wssPort`, `encrypted`,
  `authEndpoint`). Every value is overridable via `--dart-define`, mirroring
  `ApiConfig.baseUrl`'s existing override pattern. The compiled-in defaults are
  the API guide's local-dev values — see the known gap in §B8 below.
  `authEndpoint` derives from `ApiConfig.baseUrl` by stripping the `/api/v1`
  suffix, since `/broadcasting/auth` sits outside the API's versioned prefix.
- **`reverb_socket_service.dart`** — defines abstract `ReverbSocketService`
  (`listenToPrivateChannel({channelName, eventName, token})` →
  `Stream<Map<String, dynamic>>`, plus `disconnect()`), wrapping the
  `pusher_client_socket` package (`pubspec.yaml`, `^0.0.7`). This package was
  chosen over the official `pusher_channels_flutter` because that package only
  supports Pusher Cloud's `cluster` config, not a self-hosted `host`/`port`
  pair like Reverb needs. Concrete `PusherReverbSocketService` lazily creates
  and connects one `PusherClient`, reusing it across every channel
  subscription so only one socket connection is ever open. Its shape
  deliberately mirrors `core/payments/razorpay_checkout_service.dart` — the
  app's existing pattern for wrapping a callback-based third-party SDK behind
  a Dart `Stream`/interface.
  `reverbSocketServiceProvider` exposes it; overridden with a fake in tests.

## B6. Provider / state

`lib/features/live_calls/providers/live_calls_provider.dart` —
`LiveCallsNotifier extends StateNotifier<LiveCallsState>`, exposed as
`liveCallsProvider`.

`LiveCallsState` holds: `calls` (newest first), `isLoading`, `error`, and
`hasUnseenCall`.

Lifecycle:

1. On construction, `_loadAndConnect()` reads `authProvider` for the token and
   user id (bails out silently if either is missing — the provider is watched
   from Home, which can mount before login finishes restoring).
2. `_fetchBacklog(token)` calls the repository's `fetchBacklog`, populating
   `calls`.
3. `_subscribeRealtime(userId, token)` opens the socket subscription; every
   emitted `LiveCall` is **prepended** to `calls` and sets `hasUnseenCall =
   true`. It also subscribes to the repository's `connectionStatus`: while
   disconnected, a `Timer.periodic` polls the backlog every 60s; on
   reconnect, the timer is cancelled and one final backlog fetch runs
   (added 18 Aug 2026, §B11).
4. `refresh()` re-runs the backlog fetch — used for pull-to-refresh, and is
   also the correct move after any reconnect, since the socket has no "replay
   missed events" feature (Part A §6.6 step 4).
5. `markSeen()` clears `hasUnseenCall` — called once by the screen when opened
   (skips the state update if already `false`, to avoid pointless rebuilds of
   every badge listener).
6. `dispose()` cancels the socket subscription, the connection-status
   subscription, and any active poll timer.

No client-side audience/eligibility filtering exists anywhere in this
provider — that's intentional, not an oversight (Part A §5 explains
why).

## B7. Screen

`lib/features/live_calls/screens/live_calls_screen.dart` — `LiveCallsScreen`,
a `ConsumerStatefulWidget`.

- **Entry points:** Home's "Live Calls" `QuickActionBlock`, and a shortcut
  icon in the Market tab's top bar.
- `initState` calls `markSeen()` inside `addPostFrameCallback` — deferred a
  frame because calling it synchronously would mutate `liveCallsProvider`
  mid-build for whatever widget triggered the navigation.
- Body is wrapped in a `RefreshIndicator` calling `refresh()`.
- `_buildBody` picks one of four states: loading spinner, error (`AppInlineMessage`
  + retry button), empty ("No live calls right now. Purchase a course or
  subscribe to Paper Trading to unlock exclusive calls, or check back soon."),
  or a `ListView.separated` of `LiveCallCard`s.
- The non-list states are wrapped in a scrollable (`_scrollable`) so
  pull-to-refresh still works even when there's nothing to scroll.
- There's no lock/upsell screen anymore — the previous design's `_LockedState`
  is gone, since eligibility is now a pure server-side gate (Part A §5
  guide).

## B8. Widget — `LiveCallCard`

`lib/features/live_calls/widgets/live_call_card.dart` renders one `LiveCall`
via private sub-widgets:

| Sub-widget | Shows |
|---|---|
| `_HeaderRow` | Symbol (+ exchange if present) and a colored BUY/SELL pill |
| `_TagsRow` | Segment · time frame, plus (Options only) strike/option-type, plus expiry date if present |
| `_PricesRow` / `_PriceTile` | Entry / Target / Stop Loss side by side — only the non-null ones render |
| `_RiskLevelChip` | `riskLevel` rendered verbatim, only if non-null |
| — | Free-text `description`, if present |
| `_ChartImage` | `Image.network` with a graceful empty fallback (`errorBuilder`) if the chart URL fails to load |
| `_StatusChip` | Current `status`, styled differently when `active` vs. any terminal state |
| — | `publishedAt`, formatted manually (e.g. "Aug 14, 09:15") since the project has no `intl` dependency — same convention the old `AdminMessageCard` used |

This replaces the deleted `AdminMessageCard`, which only rendered a header,
description, and timestamp.

## B9. "New call" UX — the unseen badge (and why it isn't haptic)

`LiveCallsState.hasUnseenCall` drives a small notification-dot badge, rendered
in two places:

- Home's "Live Calls" `QuickActionBlock` (`lib/features/home/widgets/quick_action_block.dart`,
  watched from `lib/features/home/screens/home_screen.dart`)
- The Market tab's top-bar shortcut (`lib/features/shell/widgets/dynamic_top_bar.dart`,
  a `Badge` wrapped around the `Icons.campaign_outlined` icon)

Home watching `liveCallsProvider` is also what keeps the socket connection
alive for the whole session — Home stays mounted in the shell's
`IndexedStack` even while another tab is showing, so the subscription doesn't
depend on the Live Calls screen itself being open.

**This badge is a purely visual indicator — there is no haptic/vibration
alert on a new call arriving.** The app does have a haptics system
(`lib/core/haptics/`, `lib/core/storage/haptics_storage.dart`, a `HapticsMode`
preference configurable on the Profile screen), but it's unrelated: it only
fires `HapticFeedback.selectionClick()` on bottom-nav tab switches
(`lib/features/shell/widgets/bottom_nav_bar.dart`). It was built the same day
as this rebuild but has no reference anywhere in `lib/features/live_calls/`.
Worth flagging explicitly so a future reader doesn't assume the two are wired
together.

## B10. Testing

- **`test/live_calls_ui_test.dart`** — pumps the full `TfnApp` (not
  `LiveCallsScreen` in isolation), since `LiveCallsNotifier` reads
  `authProvider`, and navigates via Home's "Live Calls" quick action. Four
  scenarios:
  1. Backlog renders newest-first (2 cards, both a BUY and a SELL visible).
  2. Empty backlog shows the empty-state message.
  3. A backlog fetch failure shows the error message + a working Retry button.
  4. A realtime-emitted call gets prepended live (card count goes 2 → 3, new
     symbol appears) without needing to re-navigate.
  5. *(Added 18 Aug 2026)* The polling fallback: simulating a socket drop
     (`FakeLiveCallsRepository.setConnected(false)`) and advancing a 60s
     `tester.pump` picks up a backlog change; reconnecting
     (`setConnected(true)`) stops further polling.
- **`test/helpers/fake_live_calls.dart`** — `testLiveCalls` (two canned
  `LiveCall` fixtures covering an Equity/Buy call with target+stop+risk+
  description, and an Options/Sell/PE call with strike+expiry+`tillDate`
  validity), `FakeLiveCallsRepository` (settable `fetchBacklogError`/`calls`,
  plus `emitCall()` to push onto a broadcast stream simulating
  `.live.call.posted` and `setConnected()` to drive `connectionStatus` for
  the polling-fallback scenario), and `liveCallsOverrides()` for wiring the
  fake into a `ProviderScope`. Must be combined with `loggedInAuthOverrides()`
  from
  `test/helpers/fake_auth.dart`, since the provider needs both a token and a
  user id before it fetches anything.
- **`test/helpers/fake_haptics.dart`** exists for the unrelated haptics
  feature (§B9) — Live Calls tests never touch it.

## B11. Known gaps / follow-ups

- **Production Reverb connection values are still local-dev defaults in the
  compiled-in `ReverbConfig` fallbacks** (`key`, `host: localhost`,
  `wsPort: 8080`, `encrypted: false`) — this is expected and fine, since
  every value is `--dart-define`-overridable (§B5 above). What matters is
  that **every real build must actually pass the override flags** — an
  18 Aug 2026 incident (Part A §6.2a) traced a "Live
  Calls isn't updating live" report back to exactly this: the shipped build
  never had them set, so it was trying to reach `localhost` from a physical
  phone. The backend team has since confirmed the real production values
  (Part A §6.2), so any release build needs:
  ```
  --dart-define=REVERB_APP_KEY=6rlxnap1ecklik2hsxig
  --dart-define=REVERB_HOST=tradefornation.tech
  --dart-define=REVERB_WS_PORT=443
  --dart-define=REVERB_WSS_PORT=443
  --dart-define=REVERB_ENCRYPTED=true
  ```
  There's nothing to change in `reverb_config.dart` itself for this — it's a
  build-command discipline issue, not a code gap. Re-confirm these values
  with the backend team before each release in case they're ever rotated.
- **Polling fallback — implemented 18 Aug 2026.** `LiveCallsNotifier` now
  watches `LiveCallsRepository.connectionStatus` (sourced from
  `ReverbSocketService.connectionStatus`, itself driven by the
  `pusher_client_socket` client's `onConnectionStateChange` callback). While
  disconnected it polls `GET /live-calls` every 60s; the moment the socket
  reconnects, the poll timer is cancelled and one final backlog fetch runs
  to pick up anything published during the outage (Part A
  §6.2a point 5 / §6.6 step 5). Covered by a new scenario in
  `test/live_calls_ui_test.dart`.
- This entire rebuild (model, repository, realtime infra, provider/screen
  changes, deletion of the old `AdminMessage` design) is **uncommitted** in
  git as of this writing — confirm it's been committed before treating it as
  landed.

## B12. Where to look next

| Need to know... | Read this |
|---|---|
| Backend contract — fields, endpoints, channel/event names | Part A of this file |
| Client-facing feature history / current scope | `REQUIREMENTS.md` §5a |
| Dated changelog of what shipped when | `PROGRESS.md` |
| Overall repo folder structure and why | `ARCHITECTURE.md` |
