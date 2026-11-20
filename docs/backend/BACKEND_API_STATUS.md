# TFN — Backend & API Status for the Flutter App

> **As of:** 20 Nov 2026
> **Audience:** Flutter app developer
> **Scope:** Everything the backend has built and deployed to the live server, *except* Paper
> Trading (worked on separately). The one Paper Trading exception: the **subscription payment +
> wallet** endpoints are included, because they share the Razorpay flow with course purchases.
>
> **How this was written:** request/response JSON below was read from the **actual Laravel code**
> (controllers, Form Requests, API Resources, models) on the `main` branch, which is the branch
> Dokploy deploys to production, then cross-checked against the backend's own
> `FLUTTER_APP_API_GUIDE.md` and against this app's `PROGRESS.md`. Where the guide and the code
> disagree, **this file follows the code** and lists the difference in [§12](#12-guide-vs-code-discrepancies).
> The live server was probed on 20 Nov 2026 (read-only requests) to confirm the routes exist.

---

## Contents
1. [Live environment](#1-live-environment)
2. [Status matrix](#2-status-matrix)
3. [Common conventions (headers, errors, pagination, numbers, dates)](#3-common-conventions)
4. [Auth](#4-auth)
5. [Support](#5-support)
6. [News](#6-news)
7. [Courses, Exams, Certificates](#7-courses-exams-certificates)
8. [Payments — Course purchase & Paper Trading subscription](#8-payments)
9. [Live Calls](#9-live-calls)
10. [Community Chat](#10-community-chat)
11. [Realtime (Reverb WebSocket)](#11-realtime-reverb-websocket)
12. [Guide vs code discrepancies](#12-guide-vs-code-discrepancies)
13. [Known backend issues & pending items](#13-known-backend-issues--pending-items)
14. [Admin CRM — what's built (summary)](#14-admin-crm--whats-built-summary)
15. [Endpoint index](#15-endpoint-index)

---

## 1. Live environment

| Item | Value |
|---|---|
| REST base URL | `https://tradefornation.tech/api/v1` |
| Auth | Laravel Sanctum bearer token → `Authorization: Bearer <token>` |
| Required headers | `Accept: application/json` (always), `Content-Type: application/json` (on POST) |
| Server timezone | **UTC** — every timestamp is UTC (`+00:00` or `Z`) |
| Hosting | Self-hosted **Dokploy** on a VPS, Docker container (nginx + php-fpm + Reverb + scheduler + queue worker under `supervisord`), Traefik terminates HTTPS. Every push to backend `main` auto-deploys. **No staging environment.** |
| Live branch (last deploy commit) | `main` @ `bf126b7` (20 Nov 2026, stale payment-order fix) |
| WebSocket (Reverb) | host `tradefornation.tech`, port `443`, scheme `https` (`wss://`), public app key `6rlxnap1ecklik2hsxig` (public key, safe to embed — **never** embed the secret) |
| WebSocket path | `wss://tradefornation.tech/app/{key}?protocol=7` (nginx proxies `/app/` to Reverb) |
| Channel auth endpoint | `POST https://tradefornation.tech/broadcasting/auth` — **site root, NOT under `/api/v1`** |

Build the app for production with the Reverb values passed via `--dart-define` (see
`reverb_config.dart`), e.g.:

```
flutter build apk --dart-define=REVERB_HOST=tradefornation.tech --dart-define=REVERB_PORT=443 \
  --dart-define=REVERB_SCHEME=https --dart-define=REVERB_APP_KEY=6rlxnap1ecklik2hsxig
```
(Use the exact define names that `lib/core/realtime/reverb_config.dart` reads.)

**Live-server probe (20 Nov 2026):** `GET /check-username` → `200 {"available":true}`; every
authenticated route in this doc → `401` without a token (route exists); a Paper Trading trading
route (`/paper-trading/orders`) → `404` (not deployed yet); `POST /broadcasting/auth` without a
token → `302`.

---

## 2. Status matrix

| Module | Backend built | Live on server | Flutter app wired | Notes / blockers |
|---|---|---|---|---|
| Auth (signup, OTP, login, logout, forgot password) | ✅ 31 Jul / MSG91 Widget 08 Aug | ✅ | ✅ (biometric login not started) | 🔒 MSG91 Widget credentials pending from client; no resend-OTP endpoint |
| Support tickets (incl. guest) | ✅ 21 Aug | ✅ | ✅ 21 Aug | Not yet device-tested against live |
| News feed + categories | ✅ 08 Aug | ✅ | ✅ 10 Aug | 🔒 Real News API provider/key pending (stub ingestion). `image_url` bug fixed on backend 10 Aug |
| Courses (browse, detail, rating, progress) | ✅ 12 Aug | ✅ | ✅ 12 Aug | |
| Lesson video streaming (AWS HLS + CloudFront cookies) | ✅ code 12 Oct | ✅ code deployed | ⚠️ Verify — backend `video` block was added **after** the app's last log entry (21 Aug) | 🔒 AWS setup steps pending, so videos currently return `"status":"unavailable"` or `null` |
| Exams + attempts | ✅ 12 Aug | ✅ | ✅ 12 Aug | |
| Certificates | ✅ 08 Aug (reject status 13 Aug) | ✅ | ✅ 13 Aug | Push notification for approval not built — app polls on refresh |
| Course purchase (Razorpay) + free enroll | ✅ 13 Aug | ✅ **Real Razorpay gateway live** (per backend team, Nov 2026) | ✅ 13 Aug | Paid flow now testable end-to-end. ⚠️ Old Stub orders get reused — see §8 |
| Paper Trading subscription + wallet | ✅ 13 Aug | ✅ Real Razorpay | ❌ Out of scope so far (deferred with Paper Trading) | Same stale-order caveat |
| Live Calls (REST + realtime) | ✅ 14–15 Aug | ✅ (Reverb fixed in prod 17–18 Aug) | ✅ 17–18 Aug (+60 s polling fallback) | |
| Community Chat (REST + realtime + moderation) | ✅ 18–21 Aug | ✅ | ✅ 20–21 Aug | No rate limit on sending (backend gap) |
| Push notifications (FCM) | ❌ Not built | — | ❌ | |
| Paper Trading trading features | Separate track | Partially (foundation only) | — | **Out of scope for this doc** |

---

## 3. Common conventions

### 3.1 Response envelopes
| Endpoint type | Shape |
|---|---|
| API Resource (single) | `{ "data": { ... } }` |
| API Resource (list, not paginated) | `{ "data": [ ... ] }` |
| Page-paginated list (news, courses) | `{ "data": [...], "links": {...}, "meta": {...} }` — see 3.4 |
| Cursor-paginated list (chat) | `{ "data": [...], "links": {...}, "meta": {...} }` — see 3.4 |
| Auth endpoints | Plain objects, **no** `data` wrapper (e.g. `{ "user": {...}, "token": "..." }`) |
| `GET /user` | The raw user object, **no** wrapper |

### 3.2 Errors (all `/api/*` errors are JSON)

| Status | Body | When |
|---|---|---|
| `401` | `{"message": "Unauthenticated."}` | Missing / invalid / expired / revoked token |
| `403` | `{"message": "<text>"}` — **sometimes `""` (empty string)** | Forbidden. Some 403s carry extra fields (chat: `required`) |
| `404` | `{"message": ""}` | `abort(404)` cases: inactive course/exam, someone else's ticket, etc. |
| `404` | `{"message": "No query results for model [App\\Models\\Course] 999"}` | Unknown id in the URL |
| `422` validation | `{"message": "<first error>[ (and N more errors)]", "errors": {"field": ["..."]}}` | Form Request failed |
| `422` business rule | `{"message": "<text>"}` — **no `errors` key** | e.g. blocked chat word, payment verification failed, report rejected |
| `429` | `{"message": "Too Many Attempts."}` + headers `Retry-After`, `X-RateLimit-*` | Throttle hit |
| `500` | `{"message": "Server Error"}` | Unexpected (e.g. SMS vendor or Razorpay down) |

**Rules for the app:**
- The top-level 422 `message` is the **first field error**, not `"The given data was invalid."`. Show
  `errors[field][0]` next to the field when `errors` exists; otherwise show `message`.
- Never rely on a 403/404 `message` being non-empty — fall back to your own text.
- Don't string-match 403/422 messages for logic unless this doc says the text is fixed.

### 3.3 Rate limits (throttle)
Only these routes are throttled (requests per minute):

| Route | Limit |
|---|---|
| `GET /check-username` | 30 |
| `POST /register` | 5 |
| `POST /register/verify-otp` | 10 |
| `POST /login` | 5 |
| `POST /forgot-password/otp` | 5 |
| `POST /forgot-password/reset` | 10 |
| `POST /support-tickets/guest` | 5 |

⚠️ **All of these share one counter per IP address** (Laravel's unnamed `throttle:N,1`). Each
route only applies its own max to the shared count. Example: 6 debounced `check-username` calls
in one minute mean the next `/login` returns `429`. Debounce `check-username` generously (≥ 500 ms)
and handle `429` on the login/signup screens using `Retry-After`.

No other endpoint (courses, news, chat, live calls, support, payments) is throttled.

### 3.4 Pagination
**Page-based** (`GET /news`, `GET /courses`) — 20 per page, `?page=N`:
```json
{
  "data": [ ... ],
  "links": {
    "first": "https://tradefornation.tech/api/v1/news?page=1",
    "last":  "https://tradefornation.tech/api/v1/news?page=3",
    "prev":  null,
    "next":  "https://tradefornation.tech/api/v1/news?page=2"
  },
  "meta": {
    "current_page": 1,
    "from": 1,
    "last_page": 3,
    "links": [
      { "url": null, "label": "&laquo; Previous", "page": null, "active": false },
      { "url": "https://tradefornation.tech/api/v1/news?page=1", "label": "1", "page": 1, "active": true },
      { "url": "https://tradefornation.tech/api/v1/news?page=2", "label": "2", "page": 2, "active": false },
      { "url": "https://tradefornation.tech/api/v1/news?page=2", "label": "Next &raquo;", "page": 2, "active": false }
    ],
    "path": "https://tradefornation.tech/api/v1/news",
    "per_page": 20,
    "to": 20,
    "total": 47
  }
}
```
- On an empty page, `from` and `to` are `null`.
- ⚠️ The `links`/`meta.links` URLs **drop your filters** (`category_id`, `q`). Build the next request
  yourself from `meta.current_page + 1` plus your own filters, and stop when
  `current_page >= last_page`.

**Cursor-based** (`GET /chat/messages`) — 50 per page, `?cursor=<opaque>`:
```json
{
  "data": [ ... ],
  "links": { "first": null, "last": null, "prev": null, "next": "https://tradefornation.tech/api/v1/chat/messages?cursor=eyJjcmVh..." },
  "meta": { "path": "https://tradefornation.tech/api/v1/chat/messages", "per_page": 50, "next_cursor": "eyJjcmVh...", "prev_cursor": null }
}
```
Pass `meta.next_cursor` back as `?cursor=`. `next_cursor == null` means there's no older history.

### 3.5 Numbers & dates
- **Floats come with `.0`**: `price: 1499.0`, `amount: 149.0`, `average_rating: 4.0`,
  `pass_marks: 6.0`, `course_progress_percent: 100.0`, wallet `balance: 0.0`. In Dart, parse these as
  `(json['x'] as num).toDouble()`, never `as int`/`as double`.
- **Decimal strings**: Live Call prices (`"120.50"`) are **strings**. Parse with `double.tryParse`.
- **Dates**: two formats exist.
  - Resources: ISO-8601 with offset, e.g. `"2026-11-20T10:15:30+00:00"`.
  - Raw User model (auth endpoints): `"2026-11-20T10:15:30.000000Z"`.
  - Both parse with `DateTime.parse(...)`. Call `.toLocal()` before showing them (server is UTC).
- **Date-only** fields (`expiry_date`, `validity_date`): `"2026-11-27"`.

---

## 4. Auth

### OTP mode — read this first
The backend's `otp.provider` setting decides the OTP flow. **Production is in `msg91_widget`
mode** (switched 09 Aug 2026; the seeder default too):
- The **app** sends and verifies the OTP directly with MSG91 using `sendotp_flutter_sdk`. The
  backend sends nothing.
- The app then sends the MSG91 **`access_token`** to the backend, which confirms it with MSG91.
- In any other mode (stub/msg91/fast2sms/vonage/twilio) the backend sends a 6-digit code and the
  app sends **`code`** instead of `access_token`. Codes are valid 5 min, max 5 attempts (both admin
  settings).
- 🔒 Real MSG91 Widget ID + Auth Key are still pending from the client, so end-to-end signup OTP
  can't fully work until they're set.
- ⚠️ The widget compares **digits only** between the verified number and the stored
  `phone_number`. Always register with the country code (e.g. `+919876543210`). A number stored as
  `9876543210` will never match MSG91's `919876543210`.

### User object (as returned by auth endpoints and `GET /user`)
```json
{
  "id": 42,
  "name": "Raj Patel",
  "username": "trader_raj",
  "email": "raj@example.com",
  "phone_number": "+919876543210",
  "email_verified_at": null,
  "phone_verified_at": "2026-11-20T10:17:02.000000Z",
  "is_active": true,
  "is_system_account": false,
  "terms_accepted_at": "2026-11-20T10:15:30.000000Z",
  "terms_version": "v1.3 — 15 Jul 2026",
  "created_at": "2026-11-20T10:15:30.000000Z",
  "updated_at": "2026-11-20T10:17:02.000000Z"
}
```
Nullable: `email_verified_at`, `phone_verified_at`, `terms_accepted_at`, `terms_version`.
`password` and `remember_token` are never returned.

---

### 4.1 `GET /check-username` — public, throttle 30/min
Request: `GET /check-username?username=trader_raj`
Rule: `username` required, string, max 255. (**No** `alpha_dash` check here, unlike register. Validate
letters/numbers/`-`/`_` client-side so "available" doesn't mislead.)

`200`
```json
{ "available": true }
```
`422` → `{"message":"The username field is required.","errors":{"username":["The username field is required."]}}`

---

### 4.2 `POST /register` — public, throttle 5/min
```json
{
  "name": "Raj Patel",
  "username": "trader_raj",
  "email": "raj@example.com",
  "phone_number": "+919876543210",
  "password": "Password123!",
  "password_confirmation": "Password123!",
  "terms_accepted": true
}
```
| Field | Rules |
|---|---|
| `name` | required, string, max 255 |
| `username` | required, string, max 255, alpha_dash, unique |
| `email` | required, email, max 255, unique |
| `phone_number` | required, string, max 20, unique — stored **exactly as sent** |
| `password` | required, min 8, confirmed (`password_confirmation`) |
| `terms_accepted` | must be accepted (`true`) |

`201` — ⚠️ the user is **not** reloaded, so `email_verified_at`, `phone_verified_at`, `is_active`,
`is_system_account` are **absent** here, and `id` comes last:
```json
{
  "user": {
    "name": "Raj Patel",
    "username": "trader_raj",
    "email": "raj@example.com",
    "phone_number": "+919876543210",
    "terms_accepted_at": "2026-11-20T10:15:30.482913Z",
    "terms_version": "v1.3 — 15 Jul 2026",
    "updated_at": "2026-11-20T10:15:30.000000Z",
    "created_at": "2026-11-20T10:15:30.000000Z",
    "id": 42
  },
  "message": "Registered. Verify the OTP sent to your phone number to activate your account."
}
```
- Side effect: any earlier **guest support ticket** with the identical phone string is attached to
  this account.
- `422` messages: "The username has already been taken.", "The email has already been taken.",
  "The phone number has already been taken.", "The password field confirmation does not match.",
  "The password field must be at least 8 characters.", "The terms accepted field must be accepted."
- `500` (non-widget mode only) if the SMS vendor fails. **The account already exists** at that point,
  so a retry gets 422 "already been taken". Send the user to OTP verification / login instead.
- There is **no resend-OTP endpoint**. In widget mode, resend through the MSG91 SDK.

---

### 4.3 `POST /register/verify-otp` — public, throttle 10/min
Widget mode (production):
```json
{ "phone_number": "+919876543210", "access_token": "eyJhbGciOi..." }
```
Non-widget mode:
```json
{ "phone_number": "+919876543210", "code": "482913" }
```
`phone_number` must exist in `users`.

`200` — marks the phone verified and returns a **non-expiring** token (logs the user in):
```json
{
  "user": { "...": "full User object, see above" },
  "token": "43|Xk9vQ2mR7tY1pL0aBcDeFgHiJkLmNoPqRsTuVwXy3f9a1c2d"
}
```
`422`:
- Widget: `{"message":"That verification could not be confirmed. Please try again.","errors":{"access_token":["That verification could not be confirmed. Please try again."]}}`
- Code: `{"message":"That code is incorrect or has expired.","errors":{"code":["That code is incorrect or has expired."]}}`
- `"The selected phone number is invalid."` (phone not registered)

---

### 4.4 `POST /login` — public, throttle 5/min
```json
{ "login": "raj@example.com", "password": "Password123!", "remember": false, "device_name": "raj-pixel-7" }
```
| Field | Rules |
|---|---|
| `login` | required — exact match on **email OR phone_number** |
| `password` | required |
| `remember` | optional boolean. `true` → token lives **90 days**, `false`/omitted → **3 days** (admin-editable) |
| `device_name` | required, max 255 (becomes the token name) |

`200`
```json
{ "user": { "...": "full User object" }, "token": "44|aBcDeFgHiJkLmNoPqRsTuVwXyZ0123456789abcdEF12ab34cd" }
```
`422` (all under key `login`, checked in this order):
1. `"These credentials do not match our records."`
2. `"Verify your phone number with the OTP sent at signup before logging in."` → send user to OTP screen
3. `"This account has been suspended. Contact support for help."` → offer guest support

When the token expires, every call returns `401`. Clear the token and route to Login.

---

### 4.5 `POST /logout` — auth
No body. `200` → `{ "message": "Logged out." }` (revokes only the current token).

### 4.6 `GET /user` — auth
`200` → the raw User object (no wrapper). Use it on app start to validate a stored token.

---

### 4.7 `POST /forgot-password/otp` — public, throttle 5/min
```json
{ "identifier": "+919876543210" }
```
`identifier` = email or phone, exact match.
- `200` → `{ "message": "OTP sent." }`
- In widget mode with a phone identifier, the backend sends **nothing** (it's only an existence
  check). The app then sends the OTP via the MSG91 SDK.
- `422` → `{"message":"No account matches that email or phone number.","errors":{"identifier":["No account matches that email or phone number."]}}`
- ⚠️ **Email reset doesn't work**: no provider sends email. In non-widget modes the backend tries to
  SMS the email string, which likely fails with `500`. Recommend phone-only reset in the UI for now.

### 4.8 `POST /forgot-password/reset` — public, throttle 10/min
Widget mode + phone identifier:
```json
{ "identifier": "+919876543210", "access_token": "eyJhbGciOi...", "password": "NewPassword456!", "password_confirmation": "NewPassword456!" }
```
Otherwise (email identifier, or non-widget mode):
```json
{ "identifier": "raj@example.com", "code": "719203", "password": "NewPassword456!", "password_confirmation": "NewPassword456!" }
```
(The backend picks `code` vs `access_token` by whether `identifier` contains `@`.)

- `200` → `{ "message": "Password updated." }` — no token is issued, so send the user to Login.
  Existing tokens are **not** revoked.
- `422`: same two OTP messages as 4.3 (`errors.code` or `errors.access_token`), plus password rules.
- `404` `{"message":"No query results for model [App\\Models\\User]."}` — widget mode, when the phone
  string differs from how it was stored (e.g. missing `+91`).

---

## 5. Support
Lead-capture only: there is **no reply thread / message endpoint by design**. Conversations happen on
WhatsApp (text) or by phone (call), handled by the human team.

**Ticket object**
```json
{
  "id": 12,
  "channel": "call",
  "subject": "Refund not received",
  "description": "Paid on the 18th, still nothing.",
  "status": "open",
  "contact_phone_number": "+919888888888",
  "created_at": "2026-11-20T10:15:30+00:00",
  "updated_at": "2026-11-20T10:15:30+00:00"
}
```
- `channel`: `"text"` | `"call"`
- `status`: `"open"` | `"in_progress"` | `"resolved"` | `"rejected"` (⚠️ `closed` was renamed to
  **`rejected`** on 21 Aug. If the app's `SupportTicketStatus` enum still has `closed`, add
  `rejected`.)
- Nullable: `description`, `contact_phone_number`.

### 5.1 `GET /support-tickets` — auth
Own tickets, newest `updated_at` first, **not paginated**.
`200` → `{ "data": [ Ticket, ... ] }` (empty: `{ "data": [] }`)

### 5.2 `POST /support-tickets` — auth
```json
{ "channel": "call", "subject": "Refund not received", "description": "Paid on the 18th, still nothing.", "contact_phone_number": "+919888888888" }
```
| Field | Rules |
|---|---|
| `channel` | required, `text` or `call` |
| `subject` | required, max 255 |
| `description` | optional |
| `contact_phone_number` | optional, max 20 — defaults to the account's phone if empty/omitted |

`201` → `{ "data": Ticket }` (status always `"open"`)

### 5.3 `GET /support-tickets/{id}` — auth
`200` → `{ "data": Ticket }`
`404` → `{"message": ""}` if it's someone else's ticket, `{"message":"No query results for model [App\\Models\\SupportTicket] 999"}` if the id doesn't exist.

### 5.4 `POST /support-tickets/guest` — **public**, throttle 5/min
For users stuck before login (signup/OTP trouble, suspended, no account).
```json
{ "phone_number": "+919888888888", "channel": "call", "subject": "Can't receive the signup OTP", "description": "Tried three times, nothing arrives." }
```
`phone_number` required (max 20), `channel` required, `subject` required (max 255), `description` optional.
`201` → `{ "data": Ticket }` (with `contact_phone_number` = the phone sent). It's linked to an account
automatically if that exact phone string registers later.

---

## 6. News
Admin-approved articles only. **No video fields.** No server-side search (search is client-side in the
app).

### 6.1 `GET /news` — auth
Query: `category_id` (optional), `page` (optional). 20/page, newest `published_at` first.
```json
{
  "data": [
    {
      "id": 13,
      "title": "RBI holds repo rate steady",
      "content": "Full article body text...",
      "image_url": "https://tradefornation.tech/storage/news/images/Xk3h2b9.jpg",
      "category": "Indian Market",
      "published_at": "2026-08-08T06:46:09+00:00"
    }
  ],
  "links": { "...": "see §3.4" },
  "meta":  { "...": "see §3.4" }
}
```
- `category` is the category **name string** (or `null`), not an object.
- Nullable: `image_url`, `category`, `published_at`.
- `image_url` is always **absolute** now: either the external API's own URL, or
  `https://tradefornation.tech/storage/news/images/...` for admin uploads. The relative-URL bug the
  app found on 10 Aug was **fixed on the backend the same day** ("Storage fix"). Any app-side
  workaround for it can be removed.
- ⚠️ Pagination links drop `category_id` (see §3.4).
- There's no `GET /news/{id}` endpoint.

### 6.2 `GET /news-categories` — auth
Sorted by name, not paginated.
```json
{ "data": [ { "id": 8, "name": "Forex" }, { "id": 7, "name": "Global Market" }, { "id": 6, "name": "Indian Market" } ] }
```

---

## 7. Courses, Exams, Certificates

### Course object (`CourseResource`)
```json
{
  "id": 12,
  "title": "Investment Bootcamp",
  "slug": "investment-bootcamp-FunIra",
  "description": "Full course description text.",
  "thumbnail_url": "https://tradefornation.tech/storage/courses/thumb.jpg",
  "price": 1499.0,
  "is_free": false,
  "category": { "id": 4, "name": "Investment" },
  "instructor_name": "TFN",
  "duration": "4 weeks",
  "validity_days": 30,
  "average_rating": 4.5,
  "rating_count": 2,
  "student_count": 17,
  "has_access": false,
  "created_at": "2026-08-11T12:17:25+00:00"
}
```
- Always branch on **`is_free`**, never on `price == 0`.
- Nullable: `description`, `thumbnail_url`, `category`, `instructor_name`, `duration`,
  `validity_days` (`null` = lifetime access), `average_rating` (`null` = no ratings yet), `created_at`.
- `has_access` is computed server-side (completed purchase not expired, or admin override).

### 7.1 `GET /courses` — auth
Query: `q` (title search), `category_id`, `page`. Only active courses, newest first, 20/page.
`200` → `{ "data": [Course, ...], "links": {...}, "meta": {...} }` (pagination per §3.4, links drop `q`/`category_id`)

### 7.2 `GET /course-categories` — auth
`200` → `{ "data": [ { "id": 4, "name": "Investment" }, { "id": 6, "name": "Trading" } ] }` (by name; may include categories with no courses)

### 7.3 `GET /courses/{id}` — auth
`200` → Course fields **plus** `modules`, `course_progress_percent`, `course_completed`:
```json
{
  "data": {
    "id": 12,
    "title": "Investment Bootcamp",
    "...": "all Course fields",
    "has_access": true,
    "modules": [
      {
        "id": 12,
        "title": "Module 1",
        "description": "Intro to markets",
        "order": 1,
        "is_completed": true,
        "contents": [
          {
            "id": 45,
            "title": "Intro video",
            "content_type": "Video",
            "order": 1,
            "locked": false,
            "external_url": null,
            "document_url": null,
            "notes": null,
            "video": {
              "status": "ready",
              "hls_url": "https://dt692wse38lab.cloudfront.net/courses/12/45/v1760260000/source.m3u8",
              "cookies": {
                "CloudFront-Policy": "eyJTdGF0ZW1lbnQiOlt7...",
                "CloudFront-Signature": "Hk9n2c...~",
                "CloudFront-Key-Pair-Id": "K17BUJBV1UHQ16"
              },
              "expires_at": "2026-11-20T13:30:00+00:00"
            }
          },
          {
            "id": 46,
            "title": "Chart basics PDF",
            "content_type": "PDF",
            "order": 2,
            "locked": false,
            "external_url": null,
            "document_url": "https://tradefornation.tech/storage/module-documents/x.pdf",
            "notes": null,
            "video": null
          }
        ]
      }
    ],
    "course_progress_percent": 50.0,
    "course_completed": false
  }
}
```
**Content rules**
- `content_type` is an admin-managed **free string** (seeded: Video, PDF, Notes, Documents, Links,
  Quiz). Don't switch on it. Decide what to render from which payload field is non-null:
  `video` → player, `document_url` → PDF viewer, `external_url` → link, `notes` → text.
- `locked: true` (no access) → `external_url`, `document_url`, `notes` and `video` are all `null`.
- `course_progress_percent` / `course_completed` are `null` when the user has no access.
  `course_completed` turns true at the course's completion threshold (default 100%).

**`video` block (AWS HLS streaming, added 12 Oct 2026)**
| Value | Meaning / app action |
|---|---|
| `null` | Not an uploaded video (or locked) — fall back to `external_url` if present |
| `{"status":"processing"}` | Transcoding — show "Video is processing, check back soon" |
| `{"status":"failed"}` | Transcode failed — show an error |
| `{"status":"unavailable"}` | Ready, but the server can't sign streaming access (CloudFront not configured yet). **This is what production returns until the AWS setup is done.** |
| `{"status":"ready", "hls_url", "cookies", "expires_at"}` | Play `hls_url`, sending **all 3 cookies as one `Cookie` header** (`CloudFront-Policy=...; CloudFront-Signature=...; CloudFront-Key-Pair-Id=...`) on the playlist **and segment** requests |

The cookies cover the whole course (`/courses/{courseId}/*`) and last 180 min by default. Re-fetch
`GET /courses/{id}` shortly before `expires_at`, or on a 403 from CloudFront.

### 7.4 `POST /courses/{id}/enroll` — auth (free courses only)
No body.
`200`
```json
{ "message": "Enrolled — you now have access to this course.", "data": { "...": "Course fields only (no modules/progress)", "has_access": true } }
```
- `403` `{"message":"This course is not free — purchase it instead."}` (even if already owned)
- `404` `{"message":""}` if the course is inactive
- Idempotent (re-enrolling is harmless).

### 7.5 `POST /courses/{id}/rating` — auth
```json
{ "rating": 4 }
```
`rating` required integer 1–5. A repeat rating replaces the old one.
`200` → `{ "message": "Rating saved.", "average_rating": 4.0, "rating_count": 1 }`
`403` → `{"message":"You need access to this course before you can rate it."}`

### 7.6 `POST /courses/{courseId}/modules/{moduleId}/complete` — auth
No body.
`200` → `{ "message": "Module marked complete.", "course_progress_percent": 100.0, "course_completed": true }`
- `403` `{"message":"You need access to this course before you can track progress on it."}`
- `404` `{"message":""}` if the course is inactive or the module isn't in this course.

### Exam object (`ExamResource`)
```json
{
  "id": 5,
  "title": "Final Exam",
  "description": null,
  "duration_minutes": 30,
  "passing_percentage": 60,
  "total_marks": 10,
  "pass_marks": 6.0,
  "total_questions": 5,
  "max_attempts": 3,
  "attempts_used": 1,
  "attempts_remaining": 2,
  "retry_wait_days": 30,
  "unlocked": true
}
```
- `max_attempts: null` = unlimited, in which case `attempts_remaining` is `null`.
- `retry_wait_days` = cooldown after a **failed** attempt (nullable).
- `unlocked` = course completed, or an admin unlocked it early for this user.
- One exam per course (the Final Exam).

### 7.7 `GET /courses/{id}/exams` — auth
`200` → `{ "data": [Exam, ...] }`
`403` → `{"message":"You need access to this course before you can view its exams."}`, `404` `""` if the course is inactive.

### 7.8 `GET /exams/{id}` — auth
`200` → Exam fields + `questions`:
```json
{
  "data": {
    "id": 5,
    "...": "all Exam fields",
    "questions": [
      {
        "id": 10,
        "question_text": "A market order guarantees execution price.",
        "question_type": "true_false",
        "marks": 2,
        "order": 1,
        "options": [ { "id": 43, "option_text": "True" }, { "id": 44, "option_text": "False" } ]
      }
    ]
  }
}
```
- `question_type`: `"mcq"` | `"true_false"`. The correct answer is never sent.
- Option order isn't guaranteed by the server. Don't hard-code "first = True".
- Errors, checked in this order: `404 ""` (exam inactive / detached / course inactive) → `403` course
  access message → `403 {"message":"Complete the course before you can take this exam."}`.

### 7.9 `POST /exams/{id}/attempts` — auth
```json
{ "answers": [ { "question_id": 10, "selected_option_id": 44 }, { "question_id": 11, "selected_option_id": null } ] }
```
`answers` required (≥ 1). `selected_option_id` nullable (skipped question = 0 marks). Scored on the
server.

`200` (not 201)
```json
{ "data": { "id": 7, "score": 8, "total_marks": 10, "pass_marks": 6.0, "is_passed": true, "attempted_at": "2026-11-20T10:15:00+00:00" } }
```
Errors:
- `422` validation (checked first)
- the 404/403 gates from 7.8
- `403` `{"message":"You have used all 3 attempts allowed for this exam."}`
- `403` `{"message":"You did not pass your last attempt. You can retake this exam on 21 Dec 2026."}`
- `422` `{"message":"Question 99 does not belong to this exam.","errors":{"answers":["..."]}}` /
  `"Option 7 does not belong to question 10."`

On a pass, a **pending** certificate is created. It shows up in `GET /certificates` only after an
admin approves or rejects it.

### 7.10 `GET /exams/{id}/attempts` — auth
`200` → `{ "data": [Attempt, ...] }` (own attempts, newest first). Same gates as 7.8.

### 7.11 `GET /certificates` — auth
Own certificates with status `approved` or `rejected` (pending ones are never returned), newest first.
```json
{
  "data": [
    {
      "id": 32,
      "status": "approved",
      "course_title": "Options Trading 101",
      "certificate_number": "TFN-2026-000042",
      "issued_at": "2026-08-12T08:44:36+00:00",
      "approved_at": "2026-08-12T08:44:36+00:00",
      "rejection_reason": null,
      "file_url": "https://tradefornation.tech/storage/certificates/TFN-2026-000042.pdf"
    },
    {
      "id": 33,
      "status": "rejected",
      "course_title": "Options Trading 101",
      "certificate_number": "TFN-2026-000043",
      "issued_at": null,
      "approved_at": null,
      "rejection_reason": "Score does not match.",
      "file_url": null
    }
  ]
}
```
There's no push notification on approval, so refresh on screen open / pull-to-refresh. A public verify
page exists at `https://tradefornation.tech/verify-certificate` (web, not API).

---

## 8. Payments
Razorpay, two steps: **create order → Razorpay Checkout in the app → verify**. A server webhook
(`payment.captured`) is a fallback that completes the purchase even if the app dies mid-checkout.

> ✅ **The real Razorpay gateway is live on the production server** (reported by the backend team,
> Nov 2026). `key` is now the real Razorpay Key ID (`rzp_live_…` or `rzp_test_…`), `order_id` is a
> real `order_…`, and verify checks the HMAC signature for real. Production Checkout therefore takes
> real money (unless the key is `rzp_test_…`).
>
> ⚠️ **Stale Stub orders (real bug, backend fix needed).** `purchase`/`subscribe` reuse the user's
> latest **pending** order **without checking which gateway created it**. A user who tapped "Buy" or
> "Subscribe" while the server was still on Stub gets back `order_id: "stub_order_…"` together with
> the **real** key. Checkout then fails, and verify would fail the real signature check. Fixes:
> - **Backend: fixed and pushed to live `main` on 20 Nov 2026** (commit `bf126b7`).
>   Purchase/subscribe now reuse a pending order only if it came from the current gateway at the
>   current price; otherwise a fresh Razorpay order is created. Old stub rows are left untouched.
>   Once deployed, `purchase_id`/`payment_id` can change between taps, so always use the
>   one from the latest response.
> - **App guard (recommended):** if `order_id` starts with `stub_order_` while `key` starts with
>   `rzp_`, don't open Checkout. Show "Please try again later" and report it.
>
> The Stub gateway still exists as a fallback setting (`payment.gateway_provider = stub`). It returns
> `key: "stub_public_key"` and accepts any signature.

### 8.1 `POST /courses/{id}/purchase` — auth (paid courses)
No body.

`200` — order created (or a pending one reused):
```json
{ "purchase_id": 42, "order_id": "order_Nk8vXyZabc123", "amount": 1499.0, "currency": "INR", "key": "rzp_test_AbCdEf123" }
```
`amount` is in **rupees**. Razorpay Checkout needs paise: `amount * 100` (round to int).

`200` — already has access (no `order_id`, don't open checkout):
```json
{ "message": "You already have access to this course.", "data": { "...": "Course fields" } }
```
- `403` `{"message":"This course is free — use the enroll endpoint instead."}`
- `404` `{"message":""}` if inactive
- `500` `{"message":"Server Error"}` if Razorpay's order API fails

### 8.2 `POST /course-purchases/{purchase_id}/verify` — auth
Send the three values from Razorpay's success callback:
```json
{ "razorpay_order_id": "order_Nk8vXyZabc123", "razorpay_payment_id": "pay_Nk8w12345", "razorpay_signature": "9ef4dffbfd84f1318f6739a3ce19f9d85851857ae648f114332d8401e0949a3d" }
```
`200`
```json
{ "message": "Payment verified — you now have access to this course.", "data": { "...": "Course fields", "has_access": true } }
```
`200` (already done) → `{ "message": "Already verified — you have access to this course.", "data": {...} }`
Errors:
- `403 {"message":""}` (not your purchase)
- `422 {"message":"This payment does not belong to this purchase."}`
- `422 {"message":"Payment verification failed."}`
- `422` validation (missing fields)

### 8.3 `POST /paper-trading/subscribe` — auth
No body. Renewal is allowed (it extends an active quarter).
`200`
```json
{ "payment_id": 7, "order_id": "order_Nk9aBcD123", "amount": 149.0, "currency": "INR", "key": "rzp_test_AbCdEf123" }
```
`404` `{"message":"Paper Trading isn't configured yet."}` (no active admin setting). `500` if Razorpay fails.

### 8.4 `POST /paper-trading/subscriptions/{payment_id}/verify` — auth
Same 3-field body as 8.2.
`200`
```json
{
  "message": "Payment verified — your wallet has been credited.",
  "wallet": { "balance": 1000000.0, "is_active": true, "quarter_start_date": "2026-11-20T10:00:00+00:00", "quarter_end_date": "2027-02-20T10:00:00+00:00" }
}
```
`200` (already done) → `{ "message": "Already verified.", "wallet": {...} }`
Errors: `403 {"message":""}`, `422 {"message":"This payment does not belong to this subscription."}`,
`422 {"message":"Payment verification failed."}`.
The wallet is credited with the admin-set **virtual credit amount**, not the amount paid.

### 8.5 `GET /paper-trading/wallet` — auth
**Live shape today** (`main`):
```json
{ "wallet": { "balance": 1000000.0, "is_active": true, "quarter_start_date": "2026-11-20T10:00:00+00:00", "quarter_end_date": "2027-02-20T10:00:00+00:00" } }
```
No subscription yet:
```json
{ "wallet": { "balance": 0.0, "is_active": false, "quarter_start_date": null, "quarter_end_date": null } }
```
> **Coming with the Paper Trading release (not live yet):** the wallet object gains `blocked_balance`,
> `available_balance`, `unrealized_pnl`, `account_value`, `margin_used` (all **strings**, e.g.
> `"0.00"`) and `maintenance_status` (`"ok"`/`"warning"`/`"critical"`/`null`). It's additive: the
> 4 keys above stay the same. Make the wallet model tolerate missing extra keys.

---

## 9. Live Calls
Admin-posted structured trading calls. Delivered as a REST backlog + realtime push (§11).

### 9.1 `GET /live-calls` — auth
No params, **no pagination**: every non-scheduled call the user is eligible for (including old
expired/closed ones), newest first.
```json
{
  "data": [
    {
      "id": 12,
      "symbol": "NIFTY",
      "exchange": "NSE",
      "segment": "options",
      "time_frame": "intraday",
      "action": "buy",
      "entry_price": "120.50",
      "target_price": "160.00",
      "stop_loss": "95.00",
      "strike_price": "24500.00",
      "option_type": "ce",
      "expiry_date": "2026-11-27",
      "risk_level": "High",
      "description": "Momentum breakout above resistance.",
      "chart_image_url": "https://tradefornation.tech/storage/live-calls/charts/aB12cD.jpg",
      "audience": "paper_trading",
      "validity_type": "till_date",
      "validity_date": "2026-11-21",
      "status": "active",
      "published_at": "2026-11-20T04:15:00+00:00"
    }
  ]
}
```
| Field | Values |
|---|---|
| `segment` | `equity`, `futures`, `options`, `commodity`, `currency` |
| `time_frame` | `intraday`, `swing`, `positional`, `long_term` |
| `action` | `buy`, `sell` |
| `option_type` | `ce`, `pe` (lowercase) or `null` |
| `validity_type` | `today`, `till_date` |
| `audience` | `all`, `paper_trading`, `course`, `paper_trading_or_course` |
| `status` | `active`, `target_hit`, `stop_loss_hit`, `expired`, `closed`, `cancelled` |

- Prices are **decimal strings**.
- Nullable: `exchange`, `target_price`, `stop_loss`, `strike_price`, `option_type`, `expiry_date`,
  `risk_level` (a name string), `description`, `chart_image_url`, `validity_date`, `published_at`.
- Eligibility is decided server-side (`course` means an active **paid** course purchase).

---

## 10. Community Chat
One global room. **Viewing and sending share one admin-configurable access rule** (default: open to
all). Realtime goes over a **private per-user channel** (§11).

**Message object**
```json
{ "id": 42, "user_id": 8, "username": "Pratap21", "message": "Anyone else watching the banking index?", "created_at": "2026-08-18T09:06:31+00:00" }
```
`username` can be `null`. Use `user_id == currentUser.id` for "is me". Admin posts come from a
system user named **"TFN"** (can't be reported).

### 10.1 `GET /chat/messages` — auth
Query: `cursor` (optional). 50 per page, **newest first**, hidden messages excluded.
`200` → cursor-paginated list (§3.4).

`403` — the user doesn't meet the access rule. Stop here: **don't subscribe to realtime**.
```json
{ "message": "You do not currently meet the requirements to view this chat.", "required": "course" }
```
`required` values (only these can appear on a 403; treat unknown values as generic):
| `required` | Meaning | Suggested CTA |
|---|---|---|
| `course` | Needs an active **paid** course purchase | Explore Courses |
| `paper_trading` | Needs an active Paper Trading subscription | Paper Trading |
| `paper_trading_or_course` | Either one | Both buttons |
| `course_and_paper_trading` | Both | Both buttons |

### 10.2 `POST /chat/messages` — auth (no rate limit)
```json
{ "message": "Anyone else watching the banking index?" }
```
`message` required, string, max 1000.

**`201 Created`, wrapped in `data`** (⚠️ the guide says 200 and unwrapped. Accept 200/201 and read
`json['data']`):
```json
{ "data": { "id": 43, "user_id": 8, "username": "Pratap21", "message": "Anyone else watching the ****** index?", "created_at": "2026-11-20T09:06:31+00:00" } }
```
Words on the admin "redact" list come back as `*`s. Render the **returned** text, not what was typed.

Errors, in check order:
1. `422` validation (empty / > 1000 chars), standard `errors` shape
2. `403` access rule: `{"message":"You do not currently meet the requirements to send messages in this chat.","required":"paper_trading_or_course"}`
3. `403` muted/banned (no `required` key). Exactly one of:
   - `"You are muted in the chat until 2026-11-21T11:29:51+00:00."`
   - `"You are banned from the chat until 2026-11-21T11:29:51+00:00."`
   - `"You are muted in the chat permanently."`
   - `"You are banned from the chat permanently."`
4. `422` blocked word, **no `errors` key**: `{"message":"Your message contains restricted content and cannot be sent."}` (keep the input text so the user can edit it)

→ Tell the access 403 apart from the mute/ban 403 by **whether a `required` key is present**.

### 10.3 `POST /chat/messages/{id}/report` — auth
```json
{ "reason": "Promotional spam" }
```
`reason` required, string, max 500.
`200` → `{ "message": "Report submitted." }`
`422` (no `errors` key): `"This message cannot be reported."` (TFN system message) /
`"You cannot report your own message."` / `"You have already reported this message."`
`404` if the message id doesn't exist.

---

## 11. Realtime (Reverb WebSocket)
Self-hosted Laravel Reverb, speaking the **Pusher protocol** (the app uses `pusher_client_socket`). No
pusher.com account is involved.

### 11.1 Connect
`wss://tradefornation.tech:443/app/6rlxnap1ecklik2hsxig?protocol=7` (see §1).

### 11.2 Private-channel auth
All in-scope channels are **private**, so every subscribe needs a signature from:
```
POST https://tradefornation.tech/broadcasting/auth        ← NOT /api/v1/broadcasting/auth
Authorization: Bearer <token>
Accept: application/json
Body (form or JSON): socket_id=<from connection>, channel_name=private-live-calls.user.42
```
`200` → `{ "auth": "6rlxnap1ecklik2hsxig:<hmac_sha256_signature>" }`

⚠️ Failure is **not JSON**:
- A bad or expired token gets a `302` redirect to `/admin/login`.
- Subscribing to another user's channel gets a `403` HTML page.

Treat any non-200 as "auth failed": check the token (call `GET /user`), and rely on the polling
fallback.

### 11.3 Channels & events (non-Paper-Trading)
| Channel | Who may subscribe | Event name (listen with leading dot, e.g. `.live.call.posted` in Echo; plain name in pusher client) | Payload |
|---|---|---|---|
| `private-live-calls.user.{yourUserId}` | Only yourself | `live.call.posted` | One Live Call object (same 20 keys as §9.1, **not** wrapped in `data`) |
| `private-community-chat.user.{yourUserId}` | Only yourself (access rule **not** checked at subscribe time — an ineligible user just receives nothing) | `chat.message.sent` | Message object `{"id","user_id","username","message","created_at"}` |
| same | | `chat.message.hidden` | `{ "id": 42 }` → remove that message from the list |
| same | | `chat.message.unhidden` | Full message object → re-insert in order |

Events are only pushed to users who are **eligible at that moment** (Live Call audience / chat access
rule).

### 11.4 Reliability
- The production Reverb outage (17–18 Aug) is fixed. Reverb runs under supervisord and nginx proxies
  `/app/`.
- Keep the app's **60-second REST polling fallback** while the socket is disconnected (already built
  for Live Calls and Chat), and do one REST refetch on reconnect to fill gaps.

---

## 12. Guide vs code discrepancies
`FLUTTER_APP_API_GUIDE.md` (backend repo) disagrees with the live code in these places. **The code
wins.**

| # | Area | Guide says | Code actually does |
|---|---|---|---|
| 1 | All 422s (§6) | `message` is always `"The given data was invalid."` | `message` = first field error + `" (and N more errors)"` |
| 2 | Business 422s | Read `errors` | Blocked-word, report, and payment-verify 422s have **no `errors` key** |
| 3 | Some 403/404s | Meaningful message | Several return `{"message": ""}` (inactive course/exam, foreign ticket/purchase) |
| 4 | `POST /register` response | Full user with `id` first, `email_verified_at`, `phone_verified_at`, `is_active` | Those 3 keys **absent**, `id` last |
| 5 | User object everywhere | No `is_system_account` | `is_system_account` (bool) is present |
| 6 | Resending signup OTP | "Call /register again" | That fails with 422 "already been taken". No resend endpoint exists |
| 7 | Forgot password by email | Code is emailed | No email provider exists. Effectively phone-only |
| 8 | OTP mode | "Backend running in Stub mode" | Production/seed default is `msg91_widget` (`access_token`) |
| 9 | Rate limits | Independent per endpoint | All public throttled routes **share one per-IP counter** |
| 10 | Guest ticket | "The only endpoint without a Bearer token" | All auth routes and webhooks are public too |
| 11 | `GET /support-tickets/{id}` 404 | Always `{"message":""}` | Non-existent id → model-not-found message |
| 12 | `POST /chat/messages` | `200`, single-message shape | **`201`**, wrapped in `{"data": {...}}` |
| 13 | `/broadcasting/auth` | Under the API, failures `403` JSON | Site root path; bad token → **302**, foreign channel → **HTML 403** |
| 14 | Chat realtime (§11 line ~2174) | Subscription may come back 403 for access rule | Subscription checks ownership only |
| 15 | Numbers | `price: 1499`, `pass_marks: 6`, `balance: 1000000` | Emitted as `1499.0`, `6.0`, `1000000.0` |
| 16 | Pagination | Abbreviated meta | Full meta incl. `links[].page`. Links drop filters |
| 17 | `POST /courses/{id}/purchase` "already owned" | Plain message | `{"message": ..., "data": Course}` |
| 18 | Stub gateway / order reuse | Not documented in guide | Stub returns `stub_order_…` / `"stub_public_key"`. Pending orders are reused regardless of gateway (matters now that Razorpay is live — §8) |
| 19 | Payment endpoints | No 500 documented | Razorpay order failure → `500 {"message":"Server Error"}` |
| 20 | Video `expires_at` example | `+05:30` | UTC `+00:00` |
| 21 | Exam options (T/F) | "True then False" order | No server ordering guaranteed |
| 22 | Course rating on unpublished course | 404 | No active check — allowed if user has access |
| 23 | Wallet (§5.25/5.26) | 4 keys | Live: 4 keys ✅. Paper Trading branch adds 6 more (not live yet) |

---

## 13. Known backend issues & pending items

**✅ Resolved:** Razorpay credentials are in place and the live server uses the real gateway
(Nov 2026). Not yet confirmed: whether the Razorpay **webhook secret** is also set (the webhook is the
fallback that completes payments if the app dies mid-checkout). Ask the backend dev.

**🔒 Blocked on the client (credentials)**
- **MSG91 Widget** ID + Auth Key (+ app widget token) → signup/reset OTP can't fully work end-to-end.
- **News API** provider + key → news ingestion uses stub data; admin-authored news works.
- **AWS video streaming** setup (IAM uploader, Lambda config, CloudFront private key) → uploaded lesson
  videos return `"unavailable"` until done.

**⚠️ Backend bugs / risks worth raising with the backend dev**
1. **No throttle on chat send** (violates the backend's own security checklist), and none on payments/support.
2. **Shared per-IP throttle bucket** across all public routes: chatty `check-username` can lock out login.
3. **Register can 500 after creating the user** (non-widget SMS failure), leaving the account half-created.
4. **No resend-OTP endpoint.**
5. **Email password reset is not implemented** even though the API accepts an email identifier.
6. **verify-otp** issues a fresh token even for already-verified or suspended users.
7. **Chat cursor** uses `created_at` only (second precision), so messages with the same second at a page
   boundary can be skipped or duplicated. De-dupe by `id` on the app side.
8. **`/broadcasting/auth` redirects to `/admin/login`** on a bad token instead of returning JSON 401.
9. **PT subscription verify** can return "wallet credited" even if the admin setting was removed mid-flow
   (nothing is credited).
10. **Purchase/subscribe reuse a pending order without checking its gateway or price.** Now that Razorpay
    is live, any pending `stub_order_…` from before the switch is handed back with the real key, so
    Checkout fails for those users (see §8). A pending order is also returned at the *current* price
    even if the course price changed since → Checkout amount mismatch. **Highest priority now.**
    → **Fixed 20 Nov 2026** (commit `bf126b7`, pushed to live `main`; 6 new tests pass, full suite green).
11. A **refunded** course purchase can be re-completed by verify (only `completed` is skipped).
12. Only the course's **first** exam can generate a certificate (fine today: one exam per course).
13. **`composer audit`** advisories on `laravel/framework` 13.8 and `league/commonmark` (framework bump pending).
14. **No staging environment**: every push to backend `main` goes straight to production.

**App-side follow-ups this implies**
- Payments: Razorpay is now live, so do an on-device paid purchase end-to-end (purchase → Checkout →
  verify → `has_access: true`), add the `stub_order_` guard from §8, and confirm the `razorpay_flutter`
  setup works with the live key.
- Course detail: confirm the video player handles the `video` block + CloudFront cookies (added
  12 Oct, after the app's last progress entry on 21 Aug).
- Support: add `rejected` to the status enum (renamed from `closed`).
- Chat send: accept `201` + `data` wrapper.
- News: drop any relative-`image_url` workaround (fixed on the backend).
- Paginators: build next-page requests from your own filters, not `links.next`.
- Numbers: parse as `num`.
- Still not started: biometric login, push notifications (no backend for them either), the Paper
  Trading subscription screens.

---

## 14. Admin CRM — what's built (summary)
Web panel at `https://tradefornation.tech/admin` (separate admin login with **mandatory 2FA**, Admin /
Editor roles). It's not used by the app, but it's where the app's data comes from:

| Admin module | Feeds app feature |
|---|---|
| Dashboard, Settings (OTP provider, token lifetimes, payment gateway, chat access rule, video cookie lifetime, terms version…) | Global behaviour |
| Admin management, roles & 2FA, activity logs | — |
| App Users (search, verify, suspend) | Auth (suspended → login 422 / 401) |
| Courses, Categories, Modules & Content (incl. AWS video upload), Enrollments, Ratings | Courses |
| Exams, Question Bank, Results (CSV), manual exam unlock | Exams |
| Certificate templates (per course), Certificates approval queue (approve / reject with reason), public Verify page | Certificates |
| News Sources, hourly fetch, Approval queue, Admin-authored news, Categories | News |
| Live Calls (post / schedule / publish-now / outcome), Risk Levels, Call History | Live Calls |
| Chat moderation (post as "TFN", mute/ban, hide/unhide, banned words block/redact), Chat Reports queue | Community Chat |
| Support queue (text & call tickets, status, notes) | Support |
| Paper Trading settings & market-data admin | Out of scope here |

Background jobs running in production (supervisord): scheduler (`news:fetch` hourly,
`live-calls:publish-scheduled` every minute, `live-calls:expire-past-validity` hourly), queue worker,
and Reverb.

---

## 15. Endpoint index
All paths are under `https://tradefornation.tech/api/v1` unless noted. 🔓 = public, 🔐 = Bearer token.

| Method | Path | Auth | Throttle | § |
|---|---|---|---|---|
| GET | `/check-username` | 🔓 | 30/min* | 4.1 |
| POST | `/register` | 🔓 | 5/min* | 4.2 |
| POST | `/register/verify-otp` | 🔓 | 10/min* | 4.3 |
| POST | `/login` | 🔓 | 5/min* | 4.4 |
| POST | `/logout` | 🔐 | — | 4.5 |
| GET | `/user` | 🔐 | — | 4.6 |
| POST | `/forgot-password/otp` | 🔓 | 5/min* | 4.7 |
| POST | `/forgot-password/reset` | 🔓 | 10/min* | 4.8 |
| GET | `/support-tickets` | 🔐 | — | 5.1 |
| POST | `/support-tickets` | 🔐 | — | 5.2 |
| GET | `/support-tickets/{id}` | 🔐 | — | 5.3 |
| POST | `/support-tickets/guest` | 🔓 | 5/min* | 5.4 |
| GET | `/news` | 🔐 | — | 6.1 |
| GET | `/news-categories` | 🔐 | — | 6.2 |
| GET | `/courses` | 🔐 | — | 7.1 |
| GET | `/course-categories` | 🔐 | — | 7.2 |
| GET | `/courses/{id}` | 🔐 | — | 7.3 |
| POST | `/courses/{id}/enroll` | 🔐 | — | 7.4 |
| POST | `/courses/{id}/rating` | 🔐 | — | 7.5 |
| POST | `/courses/{id}/modules/{moduleId}/complete` | 🔐 | — | 7.6 |
| GET | `/courses/{id}/exams` | 🔐 | — | 7.7 |
| GET | `/exams/{id}` | 🔐 | — | 7.8 |
| POST | `/exams/{id}/attempts` | 🔐 | — | 7.9 |
| GET | `/exams/{id}/attempts` | 🔐 | — | 7.10 |
| GET | `/certificates` | 🔐 | — | 7.11 |
| POST | `/courses/{id}/purchase` | 🔐 | — | 8.1 |
| POST | `/course-purchases/{purchaseId}/verify` | 🔐 | — | 8.2 |
| POST | `/paper-trading/subscribe` | 🔐 | — | 8.3 |
| POST | `/paper-trading/subscriptions/{paymentId}/verify` | 🔐 | — | 8.4 |
| GET | `/paper-trading/wallet` | 🔐 | — | 8.5 |
| GET | `/live-calls` | 🔐 | — | 9.1 |
| GET | `/chat/messages` | 🔐 | — | 10.1 |
| POST | `/chat/messages` | 🔐 | — | 10.2 |
| POST | `/chat/messages/{id}/report` | 🔐 | — | 10.3 |
| POST | `https://tradefornation.tech/broadcasting/auth` (site root) | 🔐 | — | 11.2 |
| POST | `/webhooks/razorpay` | server-to-server (Razorpay signature) | — | not called by app |
| POST | `/webhooks/mediaconvert` | server-to-server (HMAC) | 60/min | not called by app |

\* shared per-IP counter (§3.3).

**Excluded (Paper Trading, separate track):** `/paper-trading/segments`, `/prices`, `/instruments*`,
`/underlyings`, `/watchlist*`, `/option-chain`, `/option-analytics`, `/options/scalping/context`,
`/orders*`, `/positions*`, `/holdings`, `/trades`, `/wallet/transactions`, `/ipos*`,
`/ipo-applications*`, and the `paper-trading.*` realtime channels.
