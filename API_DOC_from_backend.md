# TFN Backend API — Integration Guide for the Flutter App

> **Audience:** the Flutter mobile app developer. This document is everything needed to connect
> the app to this Laravel backend — base URLs, auth flow, every endpoint that exists today, exact
> request/response shapes, error formats, and rate limits. It reflects the actual code as of
> **08 August 2026**, not a plan — every example below was verified against the real Form
> Requests, Controllers, and Model in this repo.
>
> **Read this before writing any networking code.** Two things below are easy to miss and will
> waste your time if skipped: OTPs are not actually sent by SMS yet (Section 3), and the Admin
> Panel/Blade side of this backend is completely separate from everything documented here —
> nothing about sessions, cookies, or CSRF applies to you.

---

## 1. What's built today vs. not yet

This backend is built module-by-module, and each module has **two separate halves** that don't
land at the same time: the **Admin side** (Blade panel, where staff manage content) and the
**App API side** (what you, the Flutter developer, can actually call). A module being finished
on the Admin side does **not** automatically mean an endpoint exists for you — as of 08 Aug
2026 the two are supposed to ship together (see the note below the table), but that wasn't
always true, which is exactly why News and Certificates had a gap until today.

| Area | Admin side (Blade panel) | App API (what you can call) |
|---|---|---|
| **Authentication** | — (App Users have no Blade presence at all) | ✅ Fully built — Section 5.1–5.8 |
| **News** | ✅ Complete (Sources, Ingestion, Approval Queue, Admin-Authored, Categories) | ✅ Built 08 Aug 2026 — Section 5.9–5.10 |
| **Certificates** | ✅ Complete (template library, approval queue) | ✅ Built 08 Aug 2026 — Section 5.11 |
| Courses, Exams | Not started | ⏳ Not built yet — no `/api/v1/courses` etc. exist |
| Paper Trading | ⏳ Not started | ⏳ Not built yet |
| Realtime Community Chat | ⏳ Not started | ⏳ Not built yet |
| Live Calls | ⏳ Not started (redesigned 08 Aug 2026 — admin-posted trading calls, not a phone directory; see `PROJECT_PLANNING_REPORT.md` Decisions Log item 19) | ⏳ Not built yet |

**As of 08 Aug 2026, a module's API endpoint now ships in the same pass as its Admin-side work**
(a standing rule — see `CLAUDE.md` Workflow expectations) — so "Admin complete" and "App API
built" should track each other closely from here on, unlike the News/Certificates gap that
existed until today. For everything still ⏳ above, there is genuinely nothing for the app to
call yet. Don't build networking code against guessed endpoints for those; this document gets a
new subsection under Section 5, following the same format as 5.9–5.11 below, the moment each
one is real. If you
need to start UI work before its backend exists, ask for the planned request/response shape
rather than guessing — the shapes are designed up front (see this repo's
`PROJECT_PLANNING_REPORT.md`) before being built, so a reasonably firm contract may already
exist on paper even if the endpoint doesn't yet.

---

## 2. Base URL and versioning

| Environment | Base URL |
|---|---|
| Local (backend dev running on their machine) | `http://<their-ip>:8000/api/v1` |
| Production | `https://tradefornation.tech/api/v1` |

Every endpoint in this document is relative to that base — e.g. "`POST /register`" means
`POST https://tradefornation.tech/api/v1/register` in production.

The `v1` in the path is a real version prefix, not decoration — if the API ever needs a
breaking change, it'll appear as `/api/v2/...` alongside the old one, not by silently changing
`/v1/` under you.

---

## 3. ⚠️ OTP codes are not actually sent by SMS yet

The client hasn't chosen an SMS/OTP vendor. Right now, every OTP (signup verification, password
reset) is generated correctly and stored correctly, but instead of being sent to a phone, it's
written to the **backend's own server log** (`storage/logs/laravel.log`), like:
```
[StubNewsProvider... ] OTP for +91XXXXXXXXXX (signup): 482913
```
**During development and testing, you will need to ask the backend developer for the code from
that log** — no code on your end can make an SMS arrive, because none is being sent. This is
not a bug to work around; it's an explicit stand-in (a `StubOtpProvider`, same pattern used for
a couple of other not-yet-integrated vendors in this project) until a real SMS provider is
wired in. Nothing about the request/response shapes in Section 4 will change when that happens
— only the delivery mechanism swaps out behind the scenes.

---

## 4. Authentication model — Bearer tokens, no cookies, no CSRF

This API uses **Laravel Sanctum personal access tokens**, not session cookies:

- There is no login "session" the way a browser has one. After a successful login or
  signup-verification, the backend returns a long **token string**. Store it securely on the
  device (e.g. `flutter_secure_storage`), and send it back on **every** authenticated request as
  a header:
  ```
  Authorization: Bearer <token>
  ```
- **Do not** implement any cookie handling, CSRF token fetching, or `Sec-Fetch-Site` headers —
  none of that applies to `/api/*`. (It matters elsewhere in this backend for the separate,
  Blade-based Admin Panel, which you will never talk to.)
- Always send `Accept: application/json` on every request, and `Content-Type: application/json`
  on every request with a JSON body. This isn't strictly required for error responses (every
  `/api/*` response is JSON regardless, by URL prefix alone — see Section 6), but it avoids
  ambiguity and is good practice.
- **One user can be logged in on multiple devices at once**, each with its own independent
  token. Logging out on one device (Section 4.5) never affects another device's token. There is
  currently no "log out everywhere" endpoint.
- **Token lifetimes differ by how the token was issued** — this matters for your session
  handling:
  - The token issued right after **signup OTP verification** (`/register/verify-otp`) **never
    expires**.
  - The token issued by **login** (`/login`) expires after either **90 days** (if
    `remember: true`) or **3 days** (if `remember: false`/omitted) — both numbers are
    admin-editable in the backend's Settings screen, so treat them as *current defaults*, not
    hardcoded constants to rely on.
  - There is no automatic "refresh token" flow. When a token expires, the app gets a `401` on
    the next authenticated request (see Section 6) — handle that by sending the user back to
    the login screen, don't try to silently refresh.

---

## 5. Endpoint reference

### 5.1 `GET /check-username` — live username availability

No auth required. Call this as the user types a username during signup.

**Request:** query string, e.g. `GET /api/v1/check-username?username=trader_raj`

| Param | Required | Notes |
|---|---|---|
| `username` | yes | Missing/empty → `422` (see Section 6) |

**Response — 200:**
```json
{ "available": true }
```
or
```json
{ "available": false }
```
That's the entire shape — no suggestions list, no echo of the submitted value.

Rate limit: 30 requests/minute per IP — comfortable for as-you-type checking, but debounce your
keystrokes (e.g. 300–500ms) rather than firing one request per keypress.

---

### 5.2 `POST /register` — create an account

No auth required. Creates the account in an **unverified, unusable** state — no token is
returned here. The account can't log in until Section 5.3 (OTP verify) succeeds.

**Request body:**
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
| `username` | required, string, max 255, **letters/numbers/dashes/underscores only** (`alpha_dash`), must be unique |
| `email` | required, valid email, max 255, must be unique |
| `phone_number` | required, string, max 20, must be unique — store with country code, e.g. `+91...`; the backend does no formatting/normalization of this value, it's stored exactly as sent |
| `password` | required, must match `password_confirmation`, **minimum 8 characters** (Laravel's un-customized default — no uppercase/number/symbol requirement is currently enforced, but design your UI as if there might be, since this is admin/backend-controlled and could tighten later) |
| `terms_accepted` | required, must be truthy (`true`) — a real checkbox tap, not a default |

**Response — 201:**
```json
{
  "user": {
    "id": 42,
    "name": "Raj Patel",
    "username": "trader_raj",
    "email": "raj@example.com",
    "phone_number": "+919876543210",
    "email_verified_at": null,
    "phone_verified_at": null,
    "terms_accepted_at": "2026-08-08T10:15:00.000000Z",
    "terms_version": "v1.3 — 15 Jul 2026",
    "is_active": true,
    "created_at": "2026-08-08T10:15:00.000000Z",
    "updated_at": "2026-08-08T10:15:00.000000Z"
  },
  "message": "Registered. Verify the OTP sent to your phone number to activate your account."
}
```
Immediately after this, an OTP is generated for `phone_number` (see Section 3's caveat) — move
the user straight to an "enter the code we sent you" screen.

**Failure — 422** (duplicate email/username/phone, weak password, terms not accepted, etc.) —
standard shape, see Section 6.

Rate limit: 5 requests/minute per IP.

---

### 5.3 `POST /register/verify-otp` — confirm the signup code

No auth required (the user isn't logged in yet — this endpoint is what logs them in for the
first time).

**Request body:**
```json
{ "phone_number": "+919876543210", "code": "482913" }
```

| Field | Rules |
|---|---|
| `phone_number` | required, must belong to an existing user |
| `code` | required, string |

**Response — 200 (success):**
```json
{
  "user": { "...": "same shape as 5.2, but phone_verified_at is now a real timestamp" },
  "token": "3|abcXYZ...restOfTheTokenString"
}
```
**This is the token to store.** The user is now fully logged in — no separate login call needed
right after signup.

**Response — 422 (wrong or expired code):**
```json
{ "message": "The given data was invalid.", "errors": { "code": ["That code is incorrect or has expired."] } }
```
The current OTP defaults (admin-editable, see this repo's Settings screen) are **5-minute
validity** and **5 attempts per code**. Once a code has been guessed wrong 5 times, it's
permanently dead — that same code will never verify again even if the correct digits are
retried, and every response looks identical (`"That code is incorrect or has expired."`; expired,
wrong, and locked-out all return this exact same text, with no way to tell them apart
programmatically). **The only way forward once a code is dead is to request a brand new one**
(call 5.7/register again) — build your UI so "wrong code" always offers a visible "Resend code"
action rather than just "try again," since blind retries past attempt 5 can never succeed.

Rate limit: 10 requests/minute per IP.

---

### 5.4 `POST /login`

No auth required.

**Request body:**
```json
{
  "login": "raj@example.com",
  "password": "Password123!",
  "remember": false,
  "device_name": "raj-pixel-7"
}
```

| Field | Rules |
|---|---|
| `login` | required — **either** the email **or** the phone number, one field handles both |
| `password` | required |
| `remember` | optional boolean, defaults to `false` if omitted — controls token lifetime, see Section 4 |
| `device_name` | required, max 255 — pick something identifying, e.g. the device model or a generated device ID; this is stored alongside the token and is how a future "manage your devices" screen would label it, though no such screen exists in the Admin Panel yet |

**Response — 200:**
```json
{
  "user": { "...": "full User object, same shape as 5.2" },
  "token": "5|defGHI...restOfTheTokenString"
}
```

**Response — 422**, for **three different reasons**, all returned under the same `errors.login`
key — **you cannot distinguish them programmatically by an error code, only by message text**:

| Situation | `errors.login[0]` text |
|---|---|
| Wrong email/phone or wrong password | `"These credentials do not match our records."` |
| Phone never OTP-verified (account exists but signup wasn't completed) | `"Verify your phone number with the OTP sent at signup before logging in."` |
| Account suspended by an Admin | `"This account has been suspended. Contact support for help."` |

If you want the app to show a distinct UI for "you never finished signup — verify your phone" vs.
a generic wrong-password error, match on that exact message string for now (fragile, but it's
the only signal available today) — or ask the backend team to add a distinct field/code if this
becomes a real UX problem worth a backend change.

Rate limit: 5 requests/minute per IP.

---

### 5.5 `POST /logout` — requires auth

**Headers:** `Authorization: Bearer <token>`

No request body.

**Response — 200:**
```json
{ "message": "Logged out." }
```
This revokes **only the token used to make this request** — i.e. only the current device gets
logged out. Other devices' tokens for the same user keep working.

---

### 5.6 `GET /user` — get the current user — requires auth

**Headers:** `Authorization: Bearer <token>`

**Response — 200:** the raw `User` object, **not wrapped** in a `{"user": ...}` envelope (this
is the one inconsistency in the API right now — every other endpoint above wraps the user object,
this one returns it bare):
```json
{
  "id": 42,
  "name": "Raj Patel",
  "username": "trader_raj",
  "email": "raj@example.com",
  "phone_number": "+919876543210",
  "email_verified_at": null,
  "phone_verified_at": "2026-08-08T10:17:30.000000Z",
  "terms_accepted_at": "2026-08-08T10:15:00.000000Z",
  "terms_version": "v1.3 — 15 Jul 2026",
  "is_active": true,
  "created_at": "2026-08-08T10:15:00.000000Z",
  "updated_at": "2026-08-08T10:17:30.000000Z"
}
```
Useful for a "restore session on app launch" check: send this with the stored token; a `200`
means the token is still valid and here's the fresh user data, a `401` means it's expired/revoked
— send the user to login.

---

### 5.7 `POST /forgot-password/otp` — request a reset code

No auth required.

**Request body:**
```json
{ "identifier": "raj@example.com" }
```
`identifier` accepts either an email or a phone number (same idea as `login` in 5.4).

**Response — 200:**
```json
{ "message": "OTP sent." }
```
The code is sent to whichever channel matches — email if `identifier` matched the user's email,
SMS if it matched their phone (subject to the same Section 3 caveat — no real SMS/email sending
is wired in yet either way, check the server log).

**Response — 422** (no account matches):
```json
{ "message": "The given data was invalid.", "errors": { "identifier": ["No account matches that email or phone number."] } }
```

Rate limit: 5 requests/minute per IP.

---

### 5.8 `POST /forgot-password/reset` — submit the code + new password

No auth required.

**Request body:**
```json
{
  "identifier": "raj@example.com",
  "code": "719203",
  "password": "NewPassword456!",
  "password_confirmation": "NewPassword456!"
}
```

**Response — 200:**
```json
{ "message": "Password updated." }
```
The user is **not** automatically logged in after this — send them to the normal login screen
(5.4) with their new password.

**Response — 422** (bad/expired code):
```json
{ "message": "The given data was invalid.", "errors": { "code": ["That code is incorrect or has expired."] } }
```

Rate limit: 10 requests/minute per IP.

---

### 5.9 `GET /news` — list approved news articles — requires auth

**Headers:** `Authorization: Bearer <token>`

**Query params (all optional):**

| Param | Notes |
|---|---|
| `category_id` | Filter to one category's articles only. Omit for all categories. |
| `page` | Standard Laravel pagination — this endpoint is paginated, 20 per page. |

**Response — 200:**
```json
{
  "data": [
    {
      "id": 13,
      "title": "RBI holds repo rate steady",
      "content": "Full article body text goes here...",
      "image_url": "https://tradefornation.tech/storage/news/images/abc123.jpg",
      "category": "Indian Market",
      "published_at": "2026-08-08T06:46:09+00:00"
    }
  ],
  "links": { "first": "...", "last": "...", "prev": null, "next": null },
  "meta": { "current_page": 1, "last_page": 1, "per_page": 20, "total": 1, "...": "standard Laravel pagination metadata" }
}
```

- Only **approved** articles ever appear here — an article awaiting admin review or rejected is
  never returned, regardless of any filter you pass.
- `image_url` is either a remote URL (article pulled from an external News API) or a URL on this
  backend's own storage (admin-uploaded thumbnail) — you don't need to tell the two apart, just
  load whatever URL is given. Can be `null` if the article has no image at all.
- `category` is the category name as a plain string, or `null` if the article has no category
  assigned. If you need to filter by category (`?category_id=`), get the ID from 5.10 first.
- `published_at` can in rare cases be `null` for older data (a display-ordering bug that existed
  briefly for admin-authored articles was fixed 08 Aug 2026 — any article approved from that
  date onward always has this set). Sort by it, but don't assume it's never `null` on very old
  rows.

---

### 5.10 `GET /news-categories` — list categories — requires auth

**Headers:** `Authorization: Bearer <token>`

**Response — 200:**
```json
{
  "data": [
    { "id": 6, "name": "Indian Market" },
    { "id": 7, "name": "Global Market" },
    { "id": 8, "name": "Forex" }
  ]
}
```
Not paginated — this list is always short. Use these IDs as the `category_id` filter on 5.9.

---

### 5.11 `GET /certificates` — list your own approved certificates — requires auth

**Headers:** `Authorization: Bearer <token>`

**Response — 200:**
```json
{
  "data": [
    {
      "id": 32,
      "course_title": "Options Trading 101",
      "tier": "better",
      "certificate_number": "TFN-2026-000042",
      "issued_at": null,
      "approved_at": "2026-08-08T06:46:09+00:00",
      "file_url": "https://tradefornation.tech/storage/certificates/TFN-2026-000042.pdf"
    }
  ]
}
```

- This only ever returns **your own** certificates (whichever user the Bearer token belongs to)
  that are **approved** — a certificate generated but still awaiting admin approval never
  appears here at all (by design: it isn't supposed to be visible or downloadable yet).
- Not paginated — a single user isn't expected to accumulate enough certificates to need it.
- `file_url` is a direct link to the rendered PDF — you can hand this straight to a downloader/
  webview, no extra auth needed on the file URL itself (it's served from public storage).
- `issued_at` can be `null` in current data — it's a separate field from `approved_at` that
  isn't consistently populated yet; treat `approved_at` as the reliable "when this became
  available" timestamp for display/sorting.
- Courses don't exist as a real module yet (see Section 1), so `course_title` is currently
  free text rather than a link to a real course record — don't build a "tap to open the course"
  action from this field yet, it doesn't correspond to any `/api/v1/courses/{id}` that exists.

---

## 6. Error handling — one shape for everything

Every error from this API, regardless of cause, is JSON — there is no HTML error page you'll
ever accidentally parse. The shapes you'll actually see:

| Status | When | Body shape |
|---|---|---|
| `422` | Validation failure (bad/missing field, business-rule rejection like "already taken" or "credentials don't match") | `{"message": "The given data was invalid.", "errors": {"field_name": ["Human-readable message.", "..."]}}` — `errors` can have multiple fields, each an array of one-or-more messages |
| `401` | Missing, invalid, or expired Bearer token on an endpoint that requires one | `{"message": "Unauthenticated."}` |
| `429` | Rate limit exceeded (see per-endpoint limits above) | `{"message": "Too Many Attempts."}` plus a `Retry-After` header (seconds) |
| `404` | Wrong URL/typo | `{"message": "..."}` |
| `500` | Server-side bug | `{"message": "Server Error"}` in production (no stack trace leaks — `APP_DEBUG=false`) |

**Practical parsing advice:** always check the HTTP status code first, then for `422`s read
`errors` (a map of field name → array of strings) rather than trying to parse `message` — the
top-level `message` on a 422 is a generic "The given data was invalid." in every case; the
actually useful, specific text is inside `errors`.

---

## 7. Rate limits — summary table

| Endpoint | Limit |
|---|---|
| `GET /check-username` | 30/minute per IP |
| `POST /register` | 5/minute per IP |
| `POST /register/verify-otp` | 10/minute per IP |
| `POST /login` | 5/minute per IP |
| `POST /forgot-password/otp` | 5/minute per IP |
| `POST /forgot-password/reset` | 10/minute per IP |
| `POST /logout`, `GET /user` | none (only requires a valid token) |
| `GET /news`, `GET /news-categories`, `GET /certificates` | none (only requires a valid token) |

These are per-**IP**, not per-user or per-device — heavy testing from one office/NAT'd network
can hit them faster than expected; that's expected behavior, not a bug, if you see a `429`
during a testing sprint.

---

## 8. Questions / when something doesn't match this doc

This document is generated from and verified against the actual backend code as of the date at
the top. If a live response ever doesn't match what's written here, that's either a backend bug
worth reporting, or this doc has gone stale after a backend change — either way, flag it to the
backend developer rather than silently coding around a mismatch, since the next module's
endpoints (Courses, News, Paper Trading, Chat, Live Calls) will be documented the same way as
they're built, and keeping this file trustworthy matters more than any one endpoint.
