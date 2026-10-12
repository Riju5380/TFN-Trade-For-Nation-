# TFN Backend API — Integration Guide for the Flutter App

> **Audience:** the Flutter mobile app developer. This document is everything needed to connect
> the app to this Laravel backend — base URLs, auth flow, every endpoint that exists today, exact
> request/response shapes, error formats, and rate limits. Sections up to 5.30 reflect the actual
> code as of **12 August 2026** — every example was verified against the real Form Requests,
> Controllers, and Model in this repo (Courses/Exams: verified via a live curl walkthrough with a
> real Sanctum token — browse → detail → rate → mark modules complete → unlock an exam → take it
> → hit its retry cooldown → pass it and confirm a real certificate was generated, then
> approved/revoked/reissued/verified publicly — not just read from source). **Section 5.31–5.34
> (Support) and the `required` field on Chat's 403s (5.28–5.29) were added 21 August 2026**,
> verified directly against the running controllers, not just read from source.
>
> **Read this before writing any networking code.** Two things below are easy to miss and will
> waste your time if skipped: the OTP request shape for signup/reset depends on the backend's
> current mode and **will change** once MSG91 Widget mode goes live (Section 3), and the Admin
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
| **Certificates** | ✅ Complete (template library incl. Activate/Deactivate + Set-default, All Certificates with Reject (13 Aug 2026, replaced Revoke/Reissue), a public Verify page) | ✅ Built 08 Aug 2026 — Section 5.11/9.3 |
| **Courses** | ✅ Complete (Categories, Modules/Content, Enrollments, Ratings, free-course self-enroll, **paid purchases via Razorpay**) | ✅ Built 12 Aug 2026 — Section 5.12–5.15, 5.21 (free), 5.22–5.23 (paid, 13 Aug 2026) |
| **Exams** | ✅ Complete (one exam per course, Question Bank, Results) | ✅ Built 12 Aug 2026 — Section 5.16–5.20. **Passing an exam now generates a real certificate** — see the callout right after this table |
| **Paper Trading** | ✅ Subscription payment flow only (Settings/Wallet/Quarter-reset — Phases 4.1–4.4) | ✅ Built 13 Aug 2026 — Section 5.24–5.26. **Actual stock trading (buy/sell, portfolio, Phase 4.5) is not part of this** — still not built |
| **Live Calls** | ✅ Complete (post/schedule/outcome-tracking, per-call audience) | ✅ Built 14 Aug 2026 — Section 5.27 (backlog) + Section 10 (realtime via Reverb/Echo — **first WebSocket endpoint in this guide**, read Section 10 before integrating) |
| **Realtime Community Chat** | ✅ **Phase 5 fully complete (18–19 Aug 2026)** — message feed, Mute/Ban, Admin post-as-TFN, Hide/Unhide, profanity filter, and reports/review queue all real. **Both viewing and sending can be gated by an Admin-configurable Course-purchase/Paper-Trading-subscription rule (19 Aug 2026)** | ✅ **Global room built 18 Aug 2026** — Section 5.28–5.29 (backlog/send) + Section 11 (realtime). **Mute/Ban** — 5.29's `403` shape. **Hide/Unhide** — Section 11's `.chat.message.hidden`/`.chat.message.unhidden`. **Profanity filter (19 Aug 2026)** — 5.29's `422` "restricted content" shape, silent redaction. **Reports (19 Aug 2026)** — Section 5.30, `POST /chat/messages/{id}/report`. **View+send access rule (19 Aug 2026)** — 5.28/5.29's "Not eligible" `403` shape, checked before Mute/Ban. **`required` field on that 403 (21 Aug 2026)** names exactly which rule is active |
| **Support** | ✅ **Phase 9 built 21 Aug 2026** — merged text-ticket/phone-callback queue (Decisions Log items 24/25), one admin queue, guest (logged-out) ticket creation, auto-link on registration | ✅ Built 21 Aug 2026 — Section 5.31–5.34. **No reply/message endpoint** — real conversations happen outside the app (WhatsApp for `text`, phone for `call`), read Section 5.31's intro before building a detail screen |

**⚠️ Updated 13 Aug 2026 — the payment gateway is chosen (Razorpay) and course purchases are
now fully built. Read this before you build the purchase/checkout screen:**

1. **Check `is_free` on the course object (5.12/5.14) to decide which flow to use.**
   `is_free: true` (`price == 0`) → call `POST /courses/{id}/enroll` (5.21), no payment involved
   at all. `is_free: false` → call `POST /courses/{id}/purchase` (5.22) to get a real Razorpay
   order, open Razorpay's Checkout SDK with it, then call `POST
   /course-purchases/{id}/verify` (5.23) with Checkout's own success-callback fields.
2. **Real Razorpay credentials are still pending from the client.** The endpoints are fully
   built and work correctly against the Stub gateway (verified end-to-end), but `POST
   /courses/{id}/purchase` won't return a *real*, payable Razorpay order until the Admin enters
   real Key ID/Key Secret/Webhook Secret in Settings — until then, treat this as "ready to
   integrate against, not yet ready to take real money."
3. **The Admin's manual Enrollments screen still exists too** — an Admin can still comp any
   course (priced or free) for a specific user without a real payment, independent of
   everything in this section. Nothing about the new purchase flow changed that.

**Resolved 12 Aug 2026 (Phase 2.4):** passing an exam now generates a real, pending certificate
automatically once the course's modules are also complete — see Section 9.3. It still needs an
Admin's approval before it's visible/downloadable (unchanged, by design), so don't build a
"certificate earned!" moment triggered directly off a passing attempt.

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

## 3. ⚠️ OTP mode: MSG91 Widget is the target — not live yet, request shape will change

**Read this before building the OTP screens — the request shape for two endpoints
(5.3 and 5.8) depends on which OTP mode the backend has active, and that's a moving target
right now.**

The confirmed production plan is **MSG91's OTP Widget** — meaning **your app**, not this
backend, sends and verifies the OTP directly against MSG91's own servers via MSG91's native
Widget SDK. Once the widget confirms the code was correct, it hands your app an
**access token** (not the raw code), and your app sends *that* to this backend instead of a
6-digit code. This backend then does one more server-side check with MSG91 (confirming the
token is genuine) before trusting it.

**Practically, this means for signup verification (5.3) and phone-based password reset (5.8):**
- Request body field is **`access_token`**, not `code`, once Widget mode is active.
- Your app never sees or handles a raw 6-digit code for these two flows at all — the widget UI
  handles that entirely, MSG91-side.
- Email-based password reset is unaffected — MSG91's Widget is phone/SMS-only, so resetting via
  email still uses the `code` field exactly as documented below, regardless of Widget mode.

**Right now, while the MSG91 Widget account/credentials are still being set up, the backend is
running in "Stub" mode** — every OTP is generated and stored correctly, but instead of any
widget or SMS being involved, the code is written to the **backend's own server log**
(`storage/logs/laravel.log`):
```
[StubOtpProvider] OTP for +91XXXXXXXXXX (signup): 482913
```
In Stub mode, 5.3/5.8 both still take a `code` field exactly as documented below — **ask the
backend developer for the code from that log** while testing. The backend will tell you
explicitly when it switches to Widget mode in production, since that's the point your app needs
the widget SDK wired in and stops expecting a manually-entered code for these two flows.

**Action item for you:** get the MSG91 **Widget ID** and your app's **client-safe widget
token** from the backend/client team (configured in the MSG91 dashboard) to initialize the
widget SDK on your end — these are separate from the server-side Auth Key the backend uses, and
safe to embed in the app.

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

**⚠️ Request field depends on OTP mode (see Section 3):**

**Stub mode (current, local testing only) — `code`:**
```json
{ "phone_number": "+919876543210", "code": "482913" }
```

| Field | Rules |
|---|---|
| `phone_number` | required, must belong to an existing user |
| `code` | required, string |

**MSG91 Widget mode (target production mode) — `access_token`:**
```json
{ "phone_number": "+919876543210", "access_token": "<token the widget SDK returned>" }
```

| Field | Rules |
|---|---|
| `phone_number` | required, must belong to an existing user |
| `access_token` | required, string — whatever MSG91's Widget SDK hands back after it verifies the user's typed code on its own servers |

Only one of `code`/`access_token` is ever expected at a time — sending the wrong one for the
backend's current mode gets a normal `422` telling you which field is actually required.

**Response — 200 (success), same in both modes:**
```json
{
  "user": { "...": "same shape as 5.2, but phone_verified_at is now a real timestamp" },
  "token": "3|abcXYZ...restOfTheTokenString"
}
```
**This is the token to store.** The user is now fully logged in — no separate login call needed
right after signup.

**Response — 422, Stub mode (wrong or expired code):**
```json
{ "message": "The given data was invalid.", "errors": { "code": ["That code is incorrect or has expired."] } }
```
The current OTP defaults (admin-editable, see this repo's Settings screen) are **5-minute
validity** and **5 attempts per code**. Once a code has been guessed wrong 5 times, it's
permanently dead — that same code will never verify again even if the correct digits are
retried, and every response looks identical (`"That code is incorrect or has expired."`; expired,
wrong, and locked-out all return this exact same text, with no way to tell them apart
programmatically). **The only way forward once a code is dead is to request a brand new one**
(call 5.2/register again) — build your UI so "wrong code" always offers a visible "Resend code"
action rather than just "try again," since blind retries past attempt 5 can never succeed.

**Response — 422, Widget mode (token rejected or already used):**
```json
{ "message": "The given data was invalid.", "errors": { "access_token": ["That verification could not be confirmed. Please try again."] } }
```
This means the widget SDK returned an access token this backend couldn't confirm with MSG91 —
have the user retry the widget flow from scratch (a fresh code) rather than resubmitting the
same token.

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

**Being suspended mid-session (added 12 Aug 2026):** an Admin suspending a user doesn't just
block their *next* login — it immediately deletes every Sanctum token that user currently holds,
on every device. That means an already-logged-in app that's mid-session the moment an Admin
suspends it will get a real **401 `{"message": "Unauthenticated."}`** on the very next request to
*any* `auth:sanctum` endpoint (`/user`, `/courses`, `/exams`, `/news`, everything), not a 403 and
not a graceful "you're suspended" message — Sanctum can't tell "token was revoked because you got
suspended" apart from any other reason a token stopped existing. **The app should already be
treating a 401 from any endpoint as "log this user out and show the login screen"** (the normal
expired/invalid-token case) — suspension rides on that exact same handling, no separate case to
add. If you want to show a suspension-specific message rather than a generic "session expired,
please log in again," the only way to learn *why* is to attempt `POST /login` afterward and check
for the `"This account has been suspended..."` text above — the 401 itself carries no reason.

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
SMS if it matched their phone.

**⚠️ If `identifier` is a phone number and the backend is in MSG91 Widget mode (see Section 3),
this call is a no-op** — it still returns `200 {"message": "OTP sent."}` so your app doesn't
need special-case logic around whether to call it, but nothing is actually sent, because in
Widget mode **your app launches the MSG91 Widget SDK directly** instead of asking this backend
to send anything. Only launch the widget for a phone `identifier`; for an email `identifier`,
this call always behaves as documented (Stub-mode log, or a real vendor once one besides MSG91
Widget is activated — MSG91's Widget itself is phone/SMS-only, so email resets never use it).

**Response — 422** (no account matches):
```json
{ "message": "The given data was invalid.", "errors": { "identifier": ["No account matches that email or phone number."] } }
```

Rate limit: 5 requests/minute per IP.

---

### 5.8 `POST /forgot-password/reset` — submit the code + new password

No auth required.

**⚠️ Request field depends on OTP mode and identifier type (see Section 3):**

**Email identifier — always `code`, regardless of OTP mode** (MSG91's Widget is phone-only):
```json
{
  "identifier": "raj@example.com",
  "code": "719203",
  "password": "NewPassword456!",
  "password_confirmation": "NewPassword456!"
}
```

**Phone identifier, Stub mode (current, local testing only) — `code`:**
```json
{
  "identifier": "+919876543210",
  "code": "719203",
  "password": "NewPassword456!",
  "password_confirmation": "NewPassword456!"
}
```

**Phone identifier, MSG91 Widget mode (target production mode) — `access_token`:**
```json
{
  "identifier": "+919876543210",
  "access_token": "<token the widget SDK returned>",
  "password": "NewPassword456!",
  "password_confirmation": "NewPassword456!"
}
```

Sending the wrong field for the identifier type/current mode gets a normal `422` naming the
field that's actually required — check which one before assuming the request is malformed some
other way.

**Response — 200, all cases:**
```json
{ "message": "Password updated." }
```
The user is **not** automatically logged in after this — send them to the normal login screen
(5.4) with their new password.

**Response — 422** (bad/expired code, Stub mode / email):
```json
{ "message": "The given data was invalid.", "errors": { "code": ["That code is incorrect or has expired."] } }
```

**Response — 422** (rejected token, Widget mode):
```json
{ "message": "The given data was invalid.", "errors": { "access_token": ["That verification could not be confirmed. Please try again."] } }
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

### 5.11 `GET /certificates` — list your own approved and rejected certificates — requires auth

**Headers:** `Authorization: Bearer <token>`

**Response — 200:**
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
      "rejection_reason": "Score does not match your submitted exam attempt.",
      "file_url": null
    }
  ]
}
```

- This only ever returns **your own** certificates (whichever user the Bearer token belongs to)
  that are **approved or rejected** — a certificate still awaiting admin review (`pending`)
  never appears here at all (Decisions Log item 15).
- **Updated 13 Aug 2026 — Revoke replaced with Reject.** The Revoke action (which previously
  made an already-approved certificate silently vanish from this list, per the old text here)
  is removed entirely. In its place, a still-pending certificate can be **rejected** by an
  Admin, with a required reason — a rejected row **does** appear in this list (`status:
  "rejected"`), with `rejection_reason` populated, so the app can actually tell the user why
  instead of the certificate just never showing up. `rejection_reason` is `null` for every
  non-rejected certificate. A rejected certificate has no `file_url` (nothing was ever
  approved/rendered) until an Admin corrects and approves it, at which point it reappears here
  with `status: "approved"` and a real `file_url` — the same row, not a new one.
- Not paginated — a single user isn't expected to accumulate enough certificates to need it.
- `file_url` is a direct link to the rendered PDF — you can hand this straight to a downloader/
  webview, no extra auth needed on the file URL itself (it's served from public storage). The
  file is only ever the final, approved version — it's re-rendered at approval time with the
  real issue date baked in (Section 9.3), so what you download always matches `issued_at`.
- **Fixed 12 Aug 2026**: `issued_at` is always set by the time an **approved** certificate
  reaches this endpoint (it's set at the moment of approval) — the two timestamps will
  typically match, both representing "when an Admin approved it." Both are `null` for a
  `rejected` row, since it was never approved.
- `course_title` is real course data once the certificate was earned through a real course/exam
  completion (Section 9's Phase 2.4 flow) — it just isn't a *linkable* field (no `course_id`
  exposed here), so still don't build a "tap to open the course" action off it directly.

---

### 5.12 `GET /courses` — list published courses — requires auth

**Headers:** `Authorization: Bearer <token>`

**Query params (all optional):**

| Param | Notes |
|---|---|
| `category_id` | Filter to one category's courses only. |
| `q` | Search by title (partial match). |
| `page` | Standard Laravel pagination — 20 per page. |

**Response — 200:**
```json
{
  "data": [
    {
      "id": 12,
      "title": "Investment Bootcamp",
      "slug": "investment-bootcamp-FunIra",
      "description": "Full course description text.",
      "thumbnail_url": null,
      "price": 1499,
      "is_free": false,
      "category": { "id": 4, "name": "Investment" },
      "instructor_name": "TFN",
      "duration": "4 weeks",
      "validity_days": 30,
      "average_rating": null,
      "rating_count": 0,
      "student_count": 0,
      "has_access": false,
      "created_at": "2026-08-11T12:17:25+00:00"
    }
  ],
  "links": { "first": "...", "last": "...", "prev": null, "next": null },
  "meta": { "current_page": 1, "last_page": 1, "per_page": 20, "total": 1, "...": "standard Laravel pagination metadata" }
}
```

- Only **published** (`is_active = true`) courses ever appear here, same "only public-ready
  content reaches the API" rule News/Certificates already follow.
- `thumbnail_url` is a real, absolute URL (or `null` if no thumbnail was uploaded) — hand it
  straight to an image widget, no path-joining needed on your end.
- `category` is `null` if the course has no category assigned.
- `validity_days` is `null` for a **lifetime-access** course, or the number of days a purchase
  stays valid otherwise. This is a *course* property (set once by an Admin), not the same thing
  as any individual purchase's own `expires_at` — see Section 9.1.
- `average_rating` is `null` (not `0`) when the course has no ratings yet — this is a deliberate
  choice server-side so you can show "No ratings yet" instead of a misleading "★ 0.0". When not
  `null`, it's already rounded to 1 decimal place.
- `has_access` reflects **the authenticated user making this request** — the exact same
  `CoursePurchase::hasAccess()` rule the Admin panel's own Enrollments screen uses (Section 9.1).
  Use this to decide whether to show "Continue learning" vs. "View course" (no purchase flow
  exists yet — see the callout above) on a course card.

No rate limit beyond requiring a valid token.

---

### 5.13 `GET /course-categories` — list categories — requires auth

**Headers:** `Authorization: Bearer <token>`

**Response — 200:**
```json
{
  "data": [
    { "id": 4, "name": "Investment" },
    { "id": 6, "name": "Trading" }
  ]
}
```
Not paginated. Use these IDs as the `category_id` filter on 5.12.

---

### 5.14 `GET /courses/{id}` — course detail, with modules and content — requires auth

**Headers:** `Authorization: Bearer <token>`

**Response — 200, no access to this course:**
```json
{
  "data": {
    "id": 12,
    "title": "Investment Bootcamp",
    "...": "same fields as the list item in 5.12",
    "has_access": false,
    "course_progress_percent": null,
    "course_completed": null,
    "modules": [
      {
        "id": 12,
        "title": "Module 1",
        "description": "...",
        "order": 1,
        "is_completed": false,
        "contents": [
          {
            "id": 15,
            "title": "doc1",
            "content_type": "Documents",
            "order": 1,
            "locked": true,
            "external_url": null,
            "document_url": null,
            "notes": null,
            "video": null
          }
        ]
      }
    ]
  }
}
```

**Response — 200, user has access:** identical shape, except every content item now has
`"locked": false` and its real `external_url`/`document_url`/`notes` filled in (whichever the
content type actually uses — see Section 9.2 for which fields apply to which type).
`course_progress_percent` becomes a real number (e.g. `50.0`) and `course_completed` becomes a
real boolean once the user has access — both `null` without access, same "degrades to null, not
a fake 0" treatment as the locked content fields. `course_progress_percent` reaches
`course_completed = true` once it's ≥ the course's own (dynamic, admin-set) completion
threshold — see Section 9.1's update below for what that unlocks. Each module's `is_completed`
comes from the same underlying progress data — use it to show a checkmark per module, and mark
one complete via 5.20 below as the user finishes it.

**This is the key behavior to build your UI around:** the course's **structure** (every module
and content item's title/type/order) is always visible to everyone, purchased or not — this is
what lets you show "5 modules · 22 lessons" and a syllabus preview before someone buys. Only the
**content itself** (`external_url`/`document_url`/`notes`) is locked, replaced with `null` and
`"locked": true`, until `has_access` is `true` for that user. Use `content_type` (`"Video"`,
`"PDF"`, `"Notes"`, `"Documents"`, `"Links"`, `"Quiz"`, or any type an Admin has added — this is
an admin-managed list, not a fixed enum, so don't hardcode a switch over every possible value)
to decide how to render an unlocked item.

**Response — 404:** the course doesn't exist, or isn't published (`is_active = false`) —
identical treatment either way, so you can't use this to detect "unpublished" vs. "never
existed."

No rate limit beyond requiring a valid token.

---

### 5.14a The `video` object — lesson video streaming (added 12 Oct 2026)

Every content item of type `"Video"` now carries a `video` field in place of the old
`external_url`-as-a-link approach. This is a real change to how Video-type content works — not
an addition alongside the old behavior.

**`video` is `null`** when the admin hasn't uploaded anything for this content item yet (same
treatment whether or not the user has access — there's simply nothing to show).

**Otherwise `video` is an object with a `status`:**

| `status` | Meaning | Other fields present |
|---|---|---|
| `"processing"` | Admin uploaded a file; MediaConvert hasn't finished transcoding it yet | none |
| `"failed"` | Transcoding failed | none — show a generic "video unavailable" message, not a technical error |
| `"unavailable"` | Transcoded and ready, but CloudFront signing isn't currently configured on the backend (should not happen in production) | none |
| `"ready"` | Fully playable | `hls_url`, `cookies`, `expires_at` (see below) |

**Response — Video content item, status `"ready"`, user has course access:**
```json
{
  "id": 15,
  "title": "Lesson 1 — Introduction",
  "content_type": "Video",
  "order": 1,
  "locked": false,
  "external_url": null,
  "document_url": null,
  "notes": null,
  "video": {
    "status": "ready",
    "hls_url": "https://dt692wse38lab.cloudfront.net/courses/12/15/v1760269876/source.m3u8",
    "cookies": {
      "CloudFront-Policy": "eyJTdGF0ZW1lbnQ...",
      "CloudFront-Signature": "Nalm3...",
      "CloudFront-Key-Pair-Id": "K17BUJBV1UHQ16"
    },
    "expires_at": "2026-10-12T21:30:00+00:00"
  }
}
```

**Response — Video content item, still processing:**
```json
{ "...": "same shape", "video": { "status": "processing" } }
```

**Response — user has no access to the course (`locked: true`):** `video` is `null`, exactly like
`external_url`/`document_url`/`notes` are — same "degrades to null until purchased" rule as every
other content field in this endpoint.

**Why `cookies` is a set of three, and why it covers the whole course, not just this lesson:**
CloudFront rejects every request to this distribution — the master playlist, every quality
rendition, every video segment — unless it carries a valid signed cookie. Laravel signs all
three cookie values together, scoped to every video in **this entire course**
(`courses/{course_id}/*`), not just this one lesson. Practically: fetch course detail once,
attach the same three cookies to every video player you open for any lesson in that course —
you do **not** need to re-fetch per lesson, only when the user opens a *different* course, or
after `expires_at` has passed (default 3 hours, admin-configurable).

**How to actually play it (Flutter):** use `better_player` — plain `video_player`/`chewie` don't
support attaching custom headers to the data source, which is required here since the
authorization lives in a `Cookie` header, not the URL itself.

```dart
Map<String, String> buildVideoHeaders(Map<String, dynamic> cookies) {
  final cookieHeader = cookies.entries
      .map((e) => '${e.key}=${e.value}')
      .join('; ');
  return {'Cookie': cookieHeader};
}

final video = content['video'];
if (video != null && video['status'] == 'ready') {
  final dataSource = BetterPlayerDataSource(
    BetterPlayerDataSourceType.network,
    video['hls_url'],
    headers: buildVideoHeaders(video['cookies']),
  );
  // ... hand this to BetterPlayerController as usual
} else if (video != null) {
  // show "Processing" / "Unavailable" / "Failed" state based on video['status']
} else {
  // no video uploaded for this content item yet
}
```

**Expiry handling:** before resuming a previously-opened video (e.g. app returned from
background), compare the current time against the stored `expires_at`. If it has passed,
re-fetch `GET /courses/{id}` to get a fresh cookie set before resuming playback — an expired
cookie makes CloudFront return `403` on every request (playlist and segments alike), which looks
like a broken/corrupted stream if the app doesn't catch it ahead of time.

---

### 5.15 `POST /courses/{id}/rating` — rate a course — requires auth + course access

**Headers:** `Authorization: Bearer <token>`

**Request body:**
```json
{ "rating": 4 }
```

| Field | Rules |
|---|---|
| `rating` | required, integer, 1–5 |

**Response — 200:**
```json
{ "message": "Rating saved.", "average_rating": 4, "rating_count": 1 }
```
Submitting again **replaces** your previous rating for this course rather than adding a second
one — there's a real database-level unique constraint on `(user_id, course_id)`, so this is
guaranteed, not just an app-side convention.

**Response — 403** (no access to this course):
```json
{ "message": "You need access to this course before you can rate it." }
```
Note this is a plain `{"message": ...}` shape, **not** the `errors`-map shape 422s use (see
Section 6) — a 403 here means "you're not allowed," not "your request was malformed."

**Response — 422** (bad rating value):
```json
{ "message": "The rating field must not be greater than 5.", "errors": { "rating": ["The rating field must not be greater than 5."] } }
```

No rate limit beyond requiring a valid token.

---

### 5.16 `GET /courses/{id}/exams` — list a course's exams — requires auth + course access

**Headers:** `Authorization: Bearer <token>`

**Response — 200:**
```json
{
  "data": [
    {
      "id": 5,
      "title": "Module 1–3 Checkpoint",
      "description": null,
      "duration_minutes": 30,
      "passing_percentage": 60,
      "total_marks": 10,
      "pass_marks": 6,
      "total_questions": 1,
      "max_attempts": 10,
      "attempts_used": 0,
      "attempts_remaining": 10,
      "retry_wait_days": 30,
      "unlocked": false
    }
  ]
}
```

- Only **published** (`is_active = true`) exams for this course ever appear.
- **Gated by course access, exactly like module content** — this call **403**s with
  `{"message": "You need access to this course before you can view its exams."}` if the
  requesting user doesn't currently have access to the course, same rule as 5.14/5.15. This
  means you should only surface an "Exams" tab once `has_access` is `true` on the course detail
  response — showing this list to a non-purchaser would just get a wall of 403s.
- `pass_marks` and `total_questions` are computed live server-side — never compute a passing
  threshold yourself from `total_marks`/`passing_percentage`, use this field directly so you can
  never disagree with what the Admin panel (and the scoring in 5.18) actually use.
- `max_attempts` is `null` for **unlimited attempts** — in that case `attempts_remaining` is
  also `null` (not some large number), so check for `null` explicitly before doing arithmetic
  on it or rendering "X attempts left."
- `attempts_used`/`attempts_remaining` reflect the authenticated user's own history for this
  specific exam.
- **`unlocked` (added 12 Aug 2026, Phase 2.4)** — `true` once you've completed enough of the
  course's modules (`course_completed` on 5.14, or check `course_progress_percent` yourself), or
  an Admin has manually unlocked this exam for you regardless of progress. **The exam still
  appears in this list even when `unlocked` is `false`** — show it locked/greyed out with a
  "complete the course to unlock" message rather than hiding it, since course access (above) and
  exam unlock (this field) are two separate, independent gates. Attempting to open a locked
  exam's detail (5.17) or submit an attempt (5.18) both `403` — see below.
- **`retry_wait_days`** — how long you must wait after a **failed** attempt before retaking this
  exam (`null` = no cooldown). Purely informational here; the actual enforcement happens at
  5.18's `403`.

No rate limit beyond requiring a valid token.

---

### 5.17 `GET /exams/{id}` — exam detail with questions — requires auth + course access

**Headers:** `Authorization: Bearer <token>`

**Response — 200:**
```json
{
  "data": {
    "id": 5,
    "title": "Module 1–3 Checkpoint",
    "...": "same fields as the list item in 5.16",
    "questions": [
      {
        "id": 10,
        "question_text": "A market order guarantees execution price.",
        "question_type": "true_false",
        "marks": 2,
        "order": 1,
        "options": [
          { "id": 43, "option_text": "True" },
          { "id": 44, "option_text": "False" }
        ]
      }
    ]
  }
}
```

**⚠️ Every option's `id`/`option_text` is included — its `is_correct` flag is never sent to the
app, for the obvious reason that it's the answer key.** Build your quiz UI entirely off
`options[].id` — when the user picks an answer, you send that option's `id` back in 5.18, you
never send or compute correctness client-side.

`question_type` is either `"mcq"` (2 or more options, pick one) or `"true_false"` (always
exactly 2 options, "True" then "False" in that order — see Section 9.2's note on the recent
True/False fix). Render both the same way (a single-select list) — the only practical
difference is `true_false` always has exactly 2 rows.

**Response — 403/404:** same rules as 5.16 (no course access → 403; exam doesn't exist or isn't
published → 404) **plus a new 403 (Phase 2.4)**: `{"message": "Complete the course before you
can take this exam."}` if `unlocked` was `false` on 5.16 and you open this anyway — always check
`unlocked` first rather than relying on this error as your primary UX signal.

No rate limit beyond requiring a valid token.

---

### 5.18 `POST /exams/{id}/attempts` — submit an exam attempt — requires auth + course access

**Headers:** `Authorization: Bearer <token>`

**Request body:**
```json
{
  "answers": [
    { "question_id": 10, "selected_option_id": 44 },
    { "question_id": 11, "selected_option_id": null }
  ]
}
```

| Field | Rules |
|---|---|
| `answers` | required, array, at least 1 entry |
| `answers[].question_id` | required, integer — must actually belong to this exam (see the 422 case below) |
| `answers[].selected_option_id` | nullable, integer — send `null` (or omit the question entirely) for a question the user skipped; must belong to the *named* question specifically, not just to the exam somewhere |

You don't have to include every question — an omitted `question_id` is simply scored as
unanswered (0 marks for that question), same as sending it with `selected_option_id: null`.

**Response — 200 (scored immediately, synchronously — no polling needed):**
```json
{
  "data": {
    "id": 1,
    "score": 2,
    "total_marks": 10,
    "pass_marks": 6,
    "is_passed": false,
    "attempted_at": "2026-08-12T06:38:19+00:00"
  }
}
```
`score` is the sum of `marks` for every question you got right — compare it directly to
`pass_marks` (not a re-derived percentage) if you want to show a progress bar; `is_passed` is
already computed for you the same way (`score >= pass_marks`), so you never need to re-derive it.

**Passing this (with the course already 100%/threshold complete) generates a real certificate
automatically (added 12 Aug 2026, Phase 2.4)** — there's no separate "claim your certificate"
call. The new certificate starts `pending` and won't appear in 5.11's list until an Admin
approves it — this response doesn't tell you a certificate was created, so don't build a
"certificate earned!" screen off this call directly; poll 5.11 (or prompt the user to check
their Certificates tab) instead.

**Response — 403** (attempts exhausted):
```json
{ "message": "You have used all 2 attempts allowed for this exam." }
```
Check `attempts_remaining` from 5.16/5.17 before even showing the "Start exam" button, so this
is a rare case rather than the normal way a user discovers they're out of attempts.

**Response — 403** (retry cooldown still active — added 12 Aug 2026, Phase 2.4):
```json
{ "message": "You did not pass your last attempt. You can retake this exam on 11 Sep 2026." }
```
Only triggers if your **most recent** attempt at this exam failed and the exam's
`retry_wait_days` (5.16/5.17) isn't `null` — the date is that many days after your last
`attempted_at`. Parse the date out of the message if you want to show a countdown (there's no
separate machine-readable field for it today) or just show the message text directly.

**Response — 403** (no course access, or exam not yet unlocked): same shape as 5.15/5.16/5.17.

**Response — 422** (a `question_id`/`selected_option_id` doesn't actually belong where you said):
```json
{ "message": "Option 7 does not belong to question 10.", "errors": { "answers": ["Option 7 does not belong to question 10."] } }
```
This should never happen from a client built correctly off 5.17's own `questions[].options[].id`
values — if you see this, it means stale question/option ids are being resubmitted (e.g. the
exam was edited by an Admin between when you fetched it and when the user submitted), not a
normal validation case to design UI around.

No rate limit beyond requiring a valid token — `max_attempts` (above) is the real limiting
factor, not a rate limit.

---

### 5.19 `GET /exams/{id}/attempts` — your own attempt history for one exam — requires auth + course access

**Headers:** `Authorization: Bearer <token>`

**Response — 200:**
```json
{
  "data": [
    { "id": 1, "score": 2, "total_marks": 10, "pass_marks": 6, "is_passed": false, "attempted_at": "2026-08-12T06:38:19+00:00" }
  ]
}
```
Newest attempt first. Only ever returns **your own** attempts (whichever user the Bearer token
belongs to) — there's no way to see another user's attempt history through this API. Not
paginated — a user isn't expected to accumulate enough attempts at one exam to need it, bounded
naturally by `max_attempts` when one is set.

No rate limit beyond requiring a valid token.

---

### 5.20 `POST /courses/{id}/modules/{moduleId}/complete` — mark a module complete — requires auth + course access (added 12 Aug 2026)

**Headers:** `Authorization: Bearer <token>`

No request body needed.

**Response — 200:**
```json
{ "message": "Module marked complete.", "course_progress_percent": 100, "course_completed": true }
```
Call this once the user has actually finished a module (however your UI defines "finished" for
that content type — reaching the end of a video, opening a document, etc.) — it's a plain
mark-done action, not itself gated by anything beyond course access. `course_progress_percent`
and `course_completed` reflect the **whole course's** state immediately after this module, so
you can use this response directly to flip a locked exam to unlocked in your UI without a
separate `GET /courses/{id}` round trip. Calling it again for an already-completed module is
harmless (no error, no duplicate effect).

**Response — 403** (no course access):
```json
{ "message": "You need access to this course before you can track progress on it." }
```

**Response — 404:** the course/module doesn't exist, isn't published, or the module doesn't
actually belong to the given course.

No rate limit beyond requiring a valid token.

---

### 5.21 `POST /courses/{id}/enroll` — self-enroll into a free course — requires auth (added 13 Aug 2026)

**Headers:** `Authorization: Bearer <token>`

No request body needed.

**Response — 200:**
```json
{
  "message": "Enrolled — you now have access to this course.",
  "data": { "id": 12, "title": "Investment Bootcamp", "...": "same fields as 5.12/5.14, but has_access is now true" }
}
```

- Only works for a course whose `is_free` (5.12/5.14) is `true` — i.e. `price == 0`. Check
  `is_free` before showing an "Enroll" button; don't call this on a priced course expecting it
  to work as a purchase, see point 1 in the callout above 5.12.
- **Idempotent** — calling it again for a course you already have access to (whether from an
  earlier call to this same endpoint, or an Admin manually enrolling you) just returns success
  with the current state, no error and no duplicate effect. Safe to call defensively, e.g. right
  before opening a free course's detail screen.
- Access granted this way behaves exactly like any other access — the returned course's
  `has_access` becomes `true` immediately, its `validity_days` (if the course has one) applies
  the same way, and every gate that already checks `has_access` (module content, exams, ratings,
  module-complete) treats it identically to an Admin-granted or (once it exists) a paid
  enrollment.

**Response — 403** (the course is priced, not free):
```json
{ "message": "This course is not free — purchase it instead." }
```

**Response — 404:** the course doesn't exist, or isn't published (`is_active = false`).

No rate limit beyond requiring a valid token.

---

### 5.22 `POST /courses/{id}/purchase` — create a Razorpay order for a priced course — requires auth (added 13 Aug 2026)

**Headers:** `Authorization: Bearer <token>`

No request body needed.

**Response — 200:**
```json
{
  "purchase_id": 42,
  "order_id": "order_Nk8vXyZ...",
  "amount": 1499,
  "currency": "INR",
  "key": "rzp_live_..."
}
```
- Only works for a course whose `is_free` (5.12/5.14) is `false`. For a free course, call 5.21
  (`/enroll`) instead — this endpoint `403`s on a `price == 0` course.
- Pass `order_id`, `amount` (in rupees — the SDK expects paise, so multiply by 100 yourself),
  `currency`, and `key` straight into Razorpay's Checkout SDK to open the payment sheet.
- **Idempotent-ish**: calling this again before completing checkout returns the *same*
  `purchase_id`/`order_id` rather than creating a second Razorpay order — safe to call again if
  the user backs out of checkout and retries.
- If the user already has access to the course (e.g. an Admin already granted it), this returns
  a plain success message instead of an order — check for the presence of `order_id` in the
  response before trying to open the checkout SDK.

**Response — 403** (course is free): `{ "message": "This course is free — use the enroll endpoint instead." }`

**Response — 404:** the course doesn't exist or isn't published.

No rate limit beyond requiring a valid token.

---

### 5.23 `POST /course-purchases/{purchaseId}/verify` — verify a paid checkout — requires auth (added 13 Aug 2026)

**Headers:** `Authorization: Bearer <token>`

**Request body** (from Razorpay Checkout's own success callback — pass these three fields
straight through, don't construct them yourself):
```json
{
  "razorpay_order_id": "order_Nk8vXyZ...",
  "razorpay_payment_id": "pay_Nk8w2A...",
  "razorpay_signature": "9ef4dffbfd84f1318f6739a3ce19f9d85851..."
}
```

**Response — 200:**
```json
{
  "message": "Payment verified — you now have access to this course.",
  "data": { "id": 12, "title": "Investment Bootcamp", "...": "same fields as 5.12/5.14, has_access is now true" }
}
```
- Call this the moment Razorpay Checkout's success callback fires, with exactly the 3 fields it
  gives you. Don't assume the purchase is done just because Checkout's callback fired without
  also calling this — the signature check here is what actually proves the payment happened.
- **You don't strictly have to call this at all** — a server-side webhook independently
  completes the same purchase as a fallback (e.g. if the app crashes right after payment,
  before this call goes out), so `has_access` will still eventually become `true` even without
  it. Calling it is what makes that happen *immediately* instead of on the next webhook.
- Calling this again on an already-verified purchase is safe — returns "Already verified" with
  the current (already-unlocked) course data, not an error.

**Response — 422** (either the payment doesn't match this specific purchase, or the signature
itself is invalid): `{ "message": "This payment does not belong to this purchase." }` or
`{ "message": "Payment verification failed." }`. Either way, the purchase stays unpaid — you can
retry `verify()` again with corrected data, or start over with a fresh 5.22 call.

**Response — 403:** the `purchase_id` in the URL doesn't belong to the authenticated user.

No rate limit beyond requiring a valid token.

---

### 5.24 `POST /paper-trading/subscribe` — create a Razorpay order for the current subscription fee — requires auth (added 13 Aug 2026)

**Headers:** `Authorization: Bearer <token>`

No request body needed.

**Response — 200:**
```json
{
  "payment_id": 7,
  "order_id": "order_Nk9aBcD...",
  "amount": 149,
  "currency": "INR",
  "key": "rzp_live_..."
}
```
Same shape and same reuse/idempotent-ish behavior as 5.22 — pass `order_id`/`amount`/`currency`/
`key` into Razorpay Checkout. `amount` is whatever the Admin has currently configured as the
subscription fee (never hardcode ₹149 in the app — always read it from this response).

**Response — 404:** no Admin has configured Paper Trading yet
(`{ "message": "Paper Trading isn't configured yet." }`) — Paper Trading itself is a brand new
module as of 13 Aug 2026, so don't assume this endpoint always succeeds.

No rate limit beyond requiring a valid token.

---

### 5.25 `POST /paper-trading/subscriptions/{paymentId}/verify` — verify a subscription payment — requires auth (added 13 Aug 2026)

**Headers:** `Authorization: Bearer <token>`

**Request body:** identical 3-field shape as 5.23 (`razorpay_order_id`/`razorpay_payment_id`/
`razorpay_signature`), straight from Razorpay Checkout's success callback.

**Response — 200:**
```json
{
  "message": "Payment verified — your wallet has been credited.",
  "wallet": {
    "balance": 1000000,
    "is_active": true,
    "quarter_start_date": "2026-08-13T08:10:03+00:00",
    "quarter_end_date": "2026-11-13T08:10:03+00:00"
  }
}
```
- **Renewing early doesn't lose paid-for time**: if you already have an active, unexpired
  wallet and subscribe again, `quarter_end_date` *extends* from your existing end date rather
  than resetting from today — the response's `quarter_end_date` reflects the new, later date.
- Same "you don't strictly have to call this — a webhook completes it too" and
  "safe to call again on an already-verified payment" behavior as 5.23.

**Response — 422:** same two possible messages as 5.23 (order/payment mismatch, or signature
verification failed).

**Response — 403:** the `paymentId` in the URL doesn't belong to the authenticated user.

No rate limit beyond requiring a valid token.

---

### 5.26 `GET /paper-trading/wallet` — your own wallet balance and quarter status — requires auth (added 13 Aug 2026)

**Headers:** `Authorization: Bearer <token>`

**Response — 200:**
```json
{ "wallet": { "balance": 1000000, "is_active": true, "quarter_start_date": "2026-08-13T08:10:03+00:00", "quarter_end_date": "2026-11-13T08:10:03+00:00" } }
```
Before ever subscribing, this returns a zeroed/inactive wallet (`balance: 0, is_active: false,
quarter_start_date: null, quarter_end_date: null`) rather than a `404` — always safe to call.
`is_active` reflects both the stored flag **and** `quarter_end_date` still being in the future —
a wallet whose quarter has silently expired (the server resets it once daily, not instantly the
moment it lapses) will correctly show `is_active: false` even before that daily reset job runs.

No rate limit beyond requiring a valid token.

---

### 5.27 `GET /live-calls` — your Live Calls feed — requires auth (added 14 Aug 2026)

> **A dedicated, complete guide to this entire feature (this endpoint + Section 10's realtime
> delivery + the audience/eligibility rules + a full field reference) lives in
> `LIVE_CALLS_GUIDE.md`.** Read that file if you're integrating Live Calls specifically —
> this section and Section 10 remain here as part of the full API reference, but the dedicated
> guide is the easier starting point for this one feature.

**Headers:** `Authorization: Bearer <token>`

**Response — 200:**
```json
{
  "data": [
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
  ]
}
```
This is the **backlog** list — every call this account currently qualifies for, newest-published
first, regardless of whether you were online when it went live. `status` is one of `active`,
`target_hit`, `stop_loss_hit`, `expired`, `closed`, `cancelled` (added 15 Aug 2026) — a
`scheduled` call (not live yet) never appears here. `segment` is one of `equity`/`futures`/
`options`/`commodity`/`currency`; `time_frame` is one of `intraday`/`swing`/`positional`/
`long_term` — both fixed lists. `strike_price`/`option_type`/`expiry_date` are only ever
populated when `segment` is `options` (all three) or `futures` (`expiry_date` only) — `null`
otherwise. `validity_date` is only populated when `validity_type` is `till_date`. A call whose
Validity window has passed is auto-flagged `expired` by an hourly server-side check, same as an
Admin manually marking it — you never need to compute this yourself. `risk_level`/`description`/
`chart_image_url`/`target_price`/`stop_loss` can all be `null` — they're optional when the admin
posts a call. Eligibility (`audience`) is decided entirely server-side from your account's own
Paper Trading/Course status on every call — there's no way to request a different filter, and no
`audience` value you send would do anything even if you tried.

> **For the full field-by-field reference and worked examples, see the dedicated
> `LIVE_CALLS_GUIDE.md`** (Section 3) — this section stays a quick summary.

Call this once on app start/resume to populate the feed, then rely on Section 10's realtime
socket for anything posted while you're connected — don't poll this endpoint on a timer.

No rate limit beyond requiring a valid token.

---

### 5.28 `GET /chat/messages` — the global community chat room's backlog — requires auth (added 18 Aug 2026)

> **Updated 19 Aug 2026** — Phase 5 is fully complete (mute/ban, hide/unhide, profanity filter,
> reports all real, see Section 5's status table above) and **viewing is now also gated** — see
> the `403` case below. This section documents current behavior, not just the original 5.1/5.2
> room-only pass.

**Headers:** `Authorization: Bearer <token>`

**Response — 200:**
```json
{
  "data": [
    {
      "id": 42,
      "user_id": 8,
      "username": "Pratap21",
      "message": "Anyone else watching the banking index?",
      "created_at": "2026-08-18T09:06:31+00:00"
    }
  ],
  "links": { "first": null, "last": null, "prev": null, "next": null },
  "meta": { "path": "https://tradefornation.tech/api/v1/chat/messages", "per_page": 50, "next_cursor": null, "prev_cursor": null }
}
```

This is **cursor-paginated**, newest message first, 50 per page — not a plain array like most of
this API's other list endpoints. There is exactly **one global room**; every eligible logged-in
user shares it, so there's no room/channel id to pass. To load older history, follow
`meta.next_cursor` as a `?cursor=` query parameter on a repeat request; `next_cursor: null` means
you've reached the oldest available message. Call this once on app start/resume to populate the
feed, then rely on Section 11's realtime socket for anything sent while you're connected — same
pattern as Live Calls (5.27), don't poll this on a timer while the socket is healthy.

**Not eligible to view — 403 (added 19 Aug 2026):**
```json
{ "message": "You do not currently meet the requirements to view this chat.", "required": "course" }
```
An Admin-configurable setting can require an active Course purchase and/or an active Paper
Trading subscription before a user is allowed to even view the room, not just send into it —
see 5.29's identical case for sending. **This also affects the realtime side** — see Section 11,
which changed from a single shared public channel to a private per-user one specifically because
of this. The setting defaults to "any logged-in user," so this won't occur unless an Admin has
actively changed it.

**`required` (added 21 Aug 2026)** names exactly which rule is active, so you can show a
targeted call to action instead of a generic one:

| `required` value | What it means | Suggested UI |
|---|---|---|
| `course` | Needs an active **paid** course purchase (free/comped enrollments don't count) | Show only "Explore Courses" |
| `paper_trading` | Needs an active Paper Trading subscription | Show only "Subscribe to Paper Trading" |
| `paper_trading_or_course` | Needs **either** one | Show both buttons |
| `course_and_paper_trading` | Needs **both** | Show both, and say both are required, not either/or |

`required` will never be `"all"` in practice — that value means everyone qualifies, so it can
never be the reason for a `403`. Treat an unrecognized value as "show both buttons," the same
safe fallback you'd have used before this field existed.

No rate limit beyond requiring a valid token.

### 5.29 `POST /chat/messages` — send a message to the global room — requires auth (added 18 Aug 2026)

**Headers:** `Authorization: Bearer <token>`

**Body:**
```json
{ "message": "Anyone else watching the banking index?" }
```
`message` — required, string, max 1000 characters.

**Response — 200:** the same single-message shape as one item from 5.28's `data` array.

**Validation errors — 422** (see Section 6 for the general shape): `message` missing, or over
1000 characters.

**Not eligible to send — 403 (added 19 Aug 2026):**
```json
{ "message": "You do not currently meet the requirements to send messages in this chat.", "required": "course" }
```
Returned instead of a `200` if the Admin-configured `chat.access_rule` setting currently
requires an active Course purchase and/or an active Paper Trading subscription, and you don't
meet it — **checked first, before the mute/ban check below.** The same rule also gates
`GET /chat/messages` (5.28) — a user could in principle be allowed to view but not send, or vice
versa, so check both independently, don't assume one implies the other. As of 19 Aug 2026 the
setting defaults to "any logged-in user," so this case won't occur unless an Admin has actively
changed it — ask the backend team whether it's currently active in your environment before
assuming this can't happen. `required` (added 21 Aug 2026) names which specific requirement is
active — see 5.28's note above for the full breakdown.

**Restricted — 403 (added 18 Aug 2026, later same day):**
```json
{ "message": "You are muted in the chat until 2026-08-21T11:29:51+00:00." }
```
Returned instead of a `200` if an Admin has currently muted or banned you from the room —
checked *after* the access-rule case above (a user who isn't even eligible to send never
reaches this check). The
message text distinguishes muted ("You are muted in the chat until ...") from banned ("You are
banned from the chat until ..."), and a permanent restriction says "... permanently" instead of
a timestamp — build your error UI off the status code (`403`), not by parsing the message text
itself, since the exact wording isn't a stable contract. There's no separate field telling you
*which* type or expiry directly — if you need that structured (rather than just showing the
message), ask the backend team; it wasn't part of this pass since nothing asked for it yet.

**Restricted content — 422 (added 19 Aug 2026, Phase 5.3):**
```json
{ "message": "Your message contains restricted content and cannot be sent." }
```
Returned instead of a `200` if your message matched an admin-configured "block" word — checked
*after* the mute/ban check above (a restricted user never even reaches this check). The message
is never saved or broadcast in this case. **A message matching only a "redact" word is not an
error at all** — it returns a normal `200`, just with that word replaced by asterisks in the
`message` field of the response (and in the broadcast every other connected user receives) —
compare what you sent to what came back if you want to detect this happened, there's no
separate flag for it.

### 5.30 `POST /chat/messages/{id}/report` — report a message — requires auth (added 19 Aug 2026)

**Headers:** `Authorization: Bearer <token>`

**Body:**
```json
{ "reason": "Promotional spam" }
```
`reason` — required, string, max 500 characters.

**Response — 200:**
```json
{ "message": "Report submitted." }
```

**Validation errors — 422** (see Section 6 for the general shape): `reason` missing, or over
500 characters.

**Rejected — 422**, in three cases, each with a plain `{ "message": "..." }` body:
- The message was sent by the shared "TFN" system account (Section 11 — same exemption
  principle as it already has from mute/ban) — `"This message cannot be reported."`
- The message is your own — `"You cannot report your own message."`
- You've already reported this exact message before — `"You have already reported this
  message."` (enforced by a real unique constraint server-side, not just client-side
  good-faith — don't rely on your own UI to prevent a duplicate tap, the server will reject
  it either way).

There's no way to un-report, and no response field telling you the report's current
review status — reports are one-directional from the app's point of view; whatever an Admin
does with it afterward (dismiss it, or hide the message) happens entirely server-side. If the
message gets hidden as a result, you'll find out the same way you always do: it stops appearing
in `GET /chat/messages` and (if you had it open live) you'll receive `.chat.message.hidden`
(Section 11).

---

### 5.31–5.34 Support (added 21 Aug 2026, Phase 9)

**Read this before building anything here — a support ticket is a lead-capture record, not an
in-app conversation.** Once raised, a human support team reaches out to the person entirely
**outside this app**: over WhatsApp if the ticket's `channel` is `text`, or by phone if it's
`call`. There is no reply/message endpoint anywhere in this feature — don't build a chat-style
detail screen for a ticket. `status` (`open`/`in_progress`/`resolved`/`rejected`) is purely
informational, driven by the support team's own admin panel; you never set it directly.

The genuinely unusual part of this feature: **one of the four endpoints below needs no login at
all.** Build a "Contact support" entry point reachable on your login/registration screens (or a
persistent help link) for someone who's stuck and can't log in yet — see 5.34.

### 5.31 `GET /support-tickets` — list your own tickets — requires auth

**Headers:** `Authorization: Bearer <token>`

**Response — 200:** a plain array (not paginated — a user's own ticket count stays small),
newest-first by last update:
```json
{
  "data": [
    {
      "id": 12,
      "channel": "call",
      "subject": "Refund not received",
      "description": "Paid on the 18th, still nothing.",
      "status": "in_progress",
      "contact_phone_number": "+919999999999",
      "created_at": "2026-08-20T10:15:00+00:00",
      "updated_at": "2026-08-21T06:30:00+00:00"
    }
  ]
}
```

No rate limit beyond requiring a valid token.

### 5.32 `POST /support-tickets` — raise a ticket — requires auth

**Headers:** `Authorization: Bearer <token>`

**Body:**
```json
{
  "channel": "call",
  "subject": "Refund not received",
  "description": "Paid on the 18th, still nothing.",
  "contact_phone_number": "+919888888888"
}
```

| Field | Rules |
|---|---|
| `channel` | required, one of `text`, `call` |
| `subject` | **required**, string, max 255 — required for both channels, not just `text` |
| `description` | optional, string |
| `contact_phone_number` | optional, string, max 20 — **omit entirely** to use the account's own verified phone number; only send it when the user wants a *different* number contacted for this specific ticket |

**Response — 201:** same single-ticket shape as 5.31's `data` items, wrapped in `{"data": {...}}`.
`contact_phone_number` in the response reflects what actually got saved, so you can read it back
here instead of separately calling 5.6 (`GET /user`).

**Validation errors — 422** (see Section 6): `channel`/`subject` missing or invalid.

No rate limit beyond requiring a valid token.

### 5.33 `GET /support-tickets/{id}` — one of your own tickets — requires auth

**Headers:** `Authorization: Bearer <token>`

**Response — 200:** same single-ticket shape as 5.32's response.

**Response — 404:** the ticket doesn't exist, **or belongs to someone else** — both cases return
the identical empty body below, deliberately, so this endpoint can't be used to probe whether a
given ticket id exists:
```json
{ "message": "" }
```

No rate limit beyond requiring a valid token.

### 5.34 `POST /support-tickets/guest` — raise a ticket while logged out — **no auth required**

**This is the one endpoint in the entire API that needs no Bearer token.** Build a "Contact
support" form reachable on your login/registration screens that posts here — for someone stuck
at the OTP/registration step, or without an account at all.

**Headers:** none required — specifically, no `Authorization` header. (Sending one anyway is
harmless; this endpoint never reads it.)

**Body:**
```json
{
  "phone_number": "+919888888888",
  "channel": "call",
  "subject": "Can't receive the signup OTP",
  "description": "Tried three times, nothing arrives."
}
```

| Field | Rules |
|---|---|
| `phone_number` | **required** here (unlike 5.32 — there's no account to fall back to), string, max 20 |
| `channel` | required, one of `text`, `call` |
| `subject` | required, string, max 255 |
| `description` | optional, string |

**Response — 201:** same shape as 5.32's response, except there is no way for the app to read
this ticket back later — the guest has no token to call 5.33 with. Show a simple confirmation
("We'll be in touch") rather than navigating to a detail screen.

**If this same phone number later completes registration** (5.2), this ticket is automatically
attached to that new account, no action needed from your app — it'll simply appear in 5.31's list
once they're logged in.

**Validation errors — 422** (see Section 6): any field missing/invalid, most commonly
`phone_number`.

**Rate limit — 5 requests per minute per IP** (same as 5.2/5.4), returning the standard `429`
shape (Section 7). This is per-**IP**, not per-device — expected if you're hammering this
endpoint from one network during a testing sprint, not a bug.

---

## 6. Error handling — one shape for everything

Every error from this API, regardless of cause, is JSON — there is no HTML error page you'll
ever accidentally parse. The shapes you'll actually see:

| Status | When | Body shape |
|---|---|---|
| `422` | Validation failure (bad/missing field, business-rule rejection like "already taken" or "credentials don't match") | `{"message": "The given data was invalid.", "errors": {"field_name": ["Human-readable message.", "..."]}}` — `errors` can have multiple fields, each an array of one-or-more messages |
| `401` | Missing, invalid, or expired Bearer token on an endpoint that requires one | `{"message": "Unauthenticated."}` |
| `403` | You *are* authenticated, but you're not allowed to do this specific thing right now — e.g. rating/viewing exams for a course you don't have access to (Section 5.15–5.19), an exam not yet unlocked or its retry cooldown still active (Section 5.16–5.18), or an exam's attempt cap is used up (Section 5.18) | `{"message": "Human-readable reason."}` — **no `errors` key** — a 403 is never a validation failure, so don't route it through the same "read `errors`" code path a 422 uses |
| `429` | Rate limit exceeded (see per-endpoint limits above) | `{"message": "Too Many Attempts."}` plus a `Retry-After` header (seconds) |
| `404` | Wrong URL/typo, or a course/exam that doesn't exist or isn't published (Section 5.14/5.16/5.17) — both cases look identical, deliberately, so the API can't be used to detect "this exists but isn't published yet" | `{"message": "..."}` |
| `500` | Server-side bug | `{"message": "Server Error"}` in production (no stack trace leaks — `APP_DEBUG=false`) |

**Practical parsing advice:** always check the HTTP status code first, then for `422`s read
`errors` (a map of field name → array of strings) rather than trying to parse `message` — the
top-level `message` on a 422 is a generic "The given data was invalid." in every case; the
actually useful, specific text is inside `errors`. A `403`'s `message` **is** the actual reason
(there's no generic wrapper text for it the way 422 has) — safe to show directly to the user.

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
| `GET /courses`, `GET /course-categories`, `GET /courses/{id}`, `POST /courses/{id}/rating` | none (only requires a valid token) |
| `GET /courses/{id}/exams`, `GET /exams/{id}`, `POST /exams/{id}/attempts`, `GET /exams/{id}/attempts` | none — `max_attempts`/`retry_wait_days` (Section 5.16–5.18) are the real limiting factors for attempts, not a rate limit |
| `POST /courses/{id}/modules/{moduleId}/complete` | none (only requires a valid token) |
| `GET /support-tickets`, `POST /support-tickets`, `GET /support-tickets/{id}` | none (only requires a valid token) |
| `POST /support-tickets/guest` | 5/minute per IP — the one endpoint here that needs no token at all |

This table doesn't yet cover Paper Trading, Live Calls, or Chat's endpoints (added 13–19 Aug
2026) — none of them carry a rate limit beyond requiring a valid token, but this table itself
hasn't been backfilled for them; ask the backend team to confirm if it matters for your case.

These are per-**IP**, not per-user or per-device — heavy testing from one office/NAT'd network
can hit them faster than expected; that's expected behavior, not a bug, if you see a `429`
during a testing sprint.

---

## 8. Questions / when something doesn't match this doc

This document is generated from and verified against the actual backend code as of the date at
the top. If a live response ever doesn't match what's written here, that's either a backend bug
worth reporting, or this doc has gone stale after a backend change — either way, flag it to the
backend developer rather than silently coding around a mismatch, since the next module's
endpoints (Paper Trading, Chat, Live Calls) will be documented the same way as they're built,
and keeping this file trustworthy matters more than any one endpoint.

**Known pending change (08 Aug 2026):** the backend currently runs in Stub OTP mode (Section 3)
— 5.3 and 5.8 both still take `code` for every case right now, even though this doc already
documents the `access_token` shape for MSG91 Widget mode ahead of time. Confirm with the backend
developer before building against `access_token` that Widget mode is actually live — check by
attempting Stub mode's `code` flow first if unsure, or just ask.

---

## 9. Courses, Exams & Certificates — how the whole lifecycle fits together

Section 5.12–5.20 documented the *mechanics* of each endpoint. This section is the bigger
picture — the data model and business rules behind them — since understanding *why* the API is
shaped this way will save you from designing a UI around an assumption that doesn't hold.

### 9.1 Courses: structure, access, and the one access rule everything shares

A course (`courses` table) optionally belongs to one **category** (`course_categories` — a
plain admin-managed list, e.g. "Trading," "Investment") and has a `price`, an `instructor_name`
(a free-text display name, not a linked instructor account), a `duration` (also free text, e.g.
"4 weeks" — there's no rigid numeric unit), and a `validity_days` (`null` = lifetime access
once purchased, otherwise the number of days a purchase stays valid).

A course has many **modules** (`course_modules`, ordered), and each module has many **content
items** (`module_contents`) — each one typed via an admin-managed `content_types` list
(currently seeded with Video, PDF, Notes, Documents, Links, Quiz, but an Admin can add more
without a backend code change, so never hardcode a switch over every possible type name). A
content item's actual payload depends on its type, but the schema doesn't enforce that
rigidly — all three value fields exist on every row, and only the relevant one is filled in:

| Content type (typical) | Which field holds the real content |
|---|---|
| Video | **Changed 12 Oct 2026 — see Section 5.14a.** No longer `external_url`. An admin uploads the raw file through the admin panel; it's transcoded to HLS and streamed from a private CloudFront distribution. The `video` object in 5.14a replaces anything this row previously said about `external_url`/pasted links for Video items |
| Links | `external_url` — a plain link, same field Video used to share before the 12 Oct 2026 change above |
| PDF / Documents | `document_url` — a real, uploaded file on this backend's own storage |
| Notes | `notes` — plain text, typed directly into the admin panel, no file at all |
| Quiz | none of the above yet — a Quiz-type content item is currently just a labeled placeholder row (still not linked to a real Exam — that reuse mechanism isn't built) |

**Access — the one rule every gate in this API shares:** whether a given user currently has
access to a course is decided by exactly one function, `CoursePurchase::hasAccess()`, and every
endpoint above (module content unlocking in 5.14, rating in 5.15, the exam endpoints in
5.16–5.20) calls it the same way, so you will never see one endpoint disagree with another about
whether a user has access. In order of precedence:

1. If an Admin has manually **granted** access to this purchase → access, full stop, regardless
   of anything else.
2. If an Admin has manually **revoked** access → no access, full stop.
3. Otherwise: access only if the purchase's `status` is `completed` **and** either it has no
   expiry (`validity_days` was `null`, lifetime) or its `expires_at` is still in the future.

**Updated 13 Aug 2026 — a `course_purchases` row can now be created three ways**, all of which
satisfy rule 3 above the same way: an Admin manually enrolling a user (Enrollments screen, any
price), the app itself for a free course (`POST /courses/{id}/enroll`, 5.21, `price == 0` only),
or the app itself for a priced course via the real Razorpay flow (`POST
/courses/{id}/purchase` + `/course-purchases/{id}/verify`, 5.22–5.23). Build your "has this user
bought this course" UI off `has_access` (5.12/5.14) regardless of which path created the
purchase — never try to infer it from `price`/`is_free` directly, and never assume a purchase
exists just because Checkout's own success callback fired (see 5.23's own note on why).

**Completion (added 12 Aug 2026, Phase 2.4)** is a second, separate layer on top of access:
having access lets you *see* module content; completion is what unlocks the course's exam.
`course_progress_percent` (5.14) is `completedModules ÷ totalModules × 100` for the current
user, computed live — never cached, so mark modules complete via 5.20 as the user actually
finishes them rather than trying to precompute this yourself. `course_completed` is `true` once
that percentage reaches the course's own `completion_threshold_percent` — a per-course,
admin-set value (default 100, so most courses genuinely do require every module). A course with
zero modules is treated as vacuously 100% complete.

### 9.2 Exams: question types, scoring, attempt limits, and unlocking

**A course now has exactly one exam — its Final Exam (confirmed directly, 12 Aug 2026).**
Before this, multiple exams per course were allowed; that's no longer possible going forward
(enforced with real validation on the Admin side), so you can safely assume `GET
/courses/{id}/exams` (5.16) returns at most one item per course going forward — a course you
tested against before this change might still show as having had more, but no course can
newly acquire a second one.

**An Admin can also remove an exam from a course without deleting it** (added 12 Aug 2026) — the
exam becomes "Unassigned" (`course_id: null`) rather than being destroyed, so it can be attached
to a different course later. While an exam is unassigned, `GET /courses/{id}/exams` (5.16)
simply returns an empty list for that course (design your "no exam yet" empty state to handle
this, not just "the course was just created") and directly requesting the exam by its old ID via
`GET /exams/{id}` (5.17) `404`s — treat that identically to the exam never having existed.

An exam has its own `duration_minutes`, `passing_percentage`, `total_marks`, `max_attempts`
(`null` = unlimited), and `retry_wait_days` (`null` = no cooldown, default 30 for a new exam).
Two numbers you'll want on every exam screen are **computed live, server-side, every time** —
never derive them yourself:
- `pass_marks` = `total_marks × passing_percentage ÷ 100`
- `total_questions` = a live count of the exam's questions

Each question is one of two types:
- **`mcq`** — 2 or more admin-typed options, exactly one correct.
- **`true_false`** — always exactly 2 options, always literally `"True"` then `"False"` in
  that order (index 0/1). **This is a recent fix (12 Aug 2026)** — before it, the admin panel's
  True/False form incorrectly showed 4 free-text boxes with nothing stopping an admin typing
  arbitrary text into what should have been a fixed choice; it's now enforced server-side too,
  so every `true_false` question you'll ever receive from this API genuinely has exactly those
  two options, in that order. Treat both types identically in your UI (a single-select list) —
  the only difference is the fixed row count for `true_false`.

**Scoring happens entirely server-side, synchronously, the moment you `POST` an attempt** — the
response already contains the final score, so there's no "attempt submitted, check back later"
polling step to build. An unanswered question (omitted from `answers[]`, or sent with
`selected_option_id: null`) simply scores 0 for that question, it doesn't invalidate the whole
attempt. `is_passed` is `score >= pass_marks` — the same numbers you already have from 5.16/5.17,
computed identically, so your own pass/fail UI logic (if you want to render one client-side
before the server responds) will always agree with the server's answer.

**Attempts are capped per user, per exam, by `max_attempts`** (`null` = unlimited) — once used
up, `POST /exams/{id}/attempts` (5.18) starts returning a `403`. Always check
`attempts_remaining` from 5.16/5.17 before showing a "Start exam" button, so a real user only
ever sees that 403 in a genuine race (e.g. two devices submitting at once), not as the normal
way they discover they're locked out.

**Unlocking and the retry cooldown (both added 12 Aug 2026, Phase 2.4)** are two independent
gates on top of the attempt cap:
- **Unlock** — the exam only becomes attemptable (`unlocked: true` on 5.16, otherwise 5.17/5.18
  `403`) once `course_completed` (9.1) is `true` for that user, **or** an Admin has manually
  granted them a one-off unlock for that specific exam regardless of their progress. A manual
  unlock never expires and never auto-revokes — it stays in effect until an Admin explicitly
  removes it.
- **Retry cooldown** — independent of unlock. If your **most recent** attempt at an exam failed
  (`is_passed: false`) and `retry_wait_days` isn't `null`, a new attempt is refused until that
  many days have passed since that attempt's `attempted_at` — see 5.18's cooldown `403`. A
  manual unlock does **not** bypass this — an unlocked-but-recently-failed user still has to
  wait out the cooldown like anyone else, since unlock and cooldown answer two different
  questions ("can you touch this exam at all" vs. "can you attempt it again right now").

### 9.3 Certificates: template assignment, the approval gate, and how a real exam result now triggers one

**This section previously described a real gap — nothing called `generateForUser()`
automatically. That gap is closed as of 12 Aug 2026 (Phase 2.4).** A certificate
(`user_certificates`) is generated automatically the moment a user (a) has `course_completed:
true` for a course (9.1) and (b) has at least one passing attempt on that course's exam — see
5.18's note on this. It's created against the real course (`course_id`, not just a display-only
`course_title` string anymore) and the passing attempt's actual score percentage —
`CertificateService::generateForUser($user, $courseTitle, $scorePercent, $courseId)`. Only one
certificate is ever generated per `(user, course)` pair — passing again, or finishing remaining
modules after already having passed via an Admin-granted unlock, never creates a duplicate.

**Corrected 12 Aug 2026 — the earlier score-based tier system (Good/Better/Best) was removed
entirely.** A template is no longer picked by score percentage; an Admin assigns a certificate
template directly to whichever course(s) it should render for (`certificate_template_course`, a
many-to-many table — a template can be assigned to several courses at once, and if more than one
active template is assigned to the same course, the one linked to it first wins). Whichever
active template is assigned to the completed course is used to render a real PDF (via `dompdf`)
merging in the student's name, the course title, the course duration, the issue date, and the
certificate number at that template's admin-configured token positions — falling back to
whichever template an Admin has marked the general **default**, if the completed course has no
template of its own assigned. If neither exists, the certificate row is still created (so it can
be approved and backfilled with a template later) but no PDF is rendered yet. `score_percent` is
still recorded on the certificate row for reference, but no longer affects which template is
used. The `tier` field is gone from every certificate response this API returns (see 5.11).

**`completed_at` vs. `issued_at` (added 12 Aug 2026)** — these are two genuinely different
moments internally, not the same timestamp under two names: `completed_at` is set the instant
the certificate is generated (the real moment the course was completed); `issued_at` is set only
when an Admin approves it (the real moment it becomes "issued"). Neither of these two raw
column names is exposed in the App API today — `GET /certificates` (5.11) only exposes
`issued_at`/`approved_at`, which by the time a certificate reaches that endpoint will always be
set and (in practice) identical, since approval sets both together. **Corrected 12 Aug 2026:**
Completion Date was briefly a printable certificate-template token alongside Issue Date; it's
been removed from the template's token set on request (a template can no longer print it) —
`completed_at` itself still exists and still drives the business logic above, it's just not
offered as something a template can render onto the PDF anymore. A template can now print
**Course Duration** instead (the course's own free-text `duration` field, e.g. "4 weeks") — this
is a Certificate Template admin-configuration detail, not a field this API exposes to you
directly.

**Every certificate is created with `status = pending` and is invisible to the app until an
Admin explicitly approves (or rejects) it** — `GET /certificates` (Section 5.11) never returns
a still-`pending` row, by design (Decisions Log item 15: a certificate is never auto-issued to
the user the moment it's earned). This is still true after Phase 2.4 — the certificate is
generated the instant it's earned, but stays invisible/undownloadable until an Admin acts on
it, so **don't build a "you just earned a certificate!" moment triggered directly off a passing
exam score** — the certificate isn't actually visible to the user yet at that moment. The safe
pattern is prompting the user to check their Certificates tab (or periodically polling 5.11)
rather than assuming 5.18's response means one is immediately downloadable.

**Reject, replacing Revoke and Reissue (updated 13 Aug 2026)** — the Revoke action (which
briefly existed, added 12 Aug 2026) and the Reissue action (also added 12 Aug 2026, removed
13 Aug 2026 before this note was updated to say so — flagging the gap) are both **gone**.
Neither exists anymore. In their place: a still-**pending** certificate can be **rejected** by
an Admin, with a required reason. Unlike the old Revoke behavior, a rejected certificate does
**not** disappear from `GET /certificates` — it appears with `status: "rejected"` and a real
`rejection_reason` (see 5.11), so the app can actually tell the user why. An Admin can then
correct the certificate (Admin-side Edit) and approve it — at that point the exact same row
flips to `status: "approved"` with a real `file_url`, not a new certificate. There is no way to
create a second certificate for the same course the way Reissue used to (Decisions Log item 24
is superseded here) — correcting and re-approving the existing one is now the only path.

**Certificates can now also be verified independently of the app**, via a public,
unauthenticated web page (`/verify-certificate?certificate_number=...`) anyone can open in a
browser — not an API endpoint, and not something the Flutter app needs to call itself, but worth
knowing about if a support flow ever needs to point a user at "go check your certificate is
real" outside the app.

**An Admin's "Generate test certificate" action still exists** and still creates a certificate
against manually-entered stub course/score data with no real course behind it (`course_id:
null`) — useful for testing the template/approval flow in isolation, but don't confuse a
certificate created this way with one earned through the real exam flow above; both show up in
the same `GET /certificates` list once approved, with no field distinguishing how they were
created.

---

## 10. Realtime delivery — Live Calls (added 14 Aug 2026)

**This is the first WebSocket-based delivery in this API.** Every other endpoint in this guide
is a plain request/response HTTP call — Live Calls adds a second, always-open connection so a
newly-posted call reaches you instantly instead of waiting for your next poll. Read this whole
section before wiring it in; the connection setup is genuinely different from anything else here.

**Server:** Laravel Reverb, which speaks the same wire protocol as Pusher Channels — any Pusher-
compatible client library (including the official `pusher_channels_flutter` package, or a raw
WebSocket client following the Pusher protocol) works against it. You do **not** need an actual
Pusher account or API key from pusher.com — this is entirely self-hosted.

**Connection details** (ask the backend team to reconfirm before every build that ships — Reverb
credentials are per-environment and can be rotated):

| Setting | Local dev value | Production value (set 18 Aug 2026) |
|---|---|---|
| `key` (public app key — safe to embed) | `6rlxnap1ecklik2hsxig` | `6rlxnap1ecklik2hsxig` (same value, reused deliberately — see the incident note below) |
| `host` | `localhost` | `tradefornation.tech` — **the public domain, not an internal server address** |
| `port` | `8080` | `443` |
| `scheme` | `http` | `https` (connect over `wss://`) |

**Never ask for or embed the Reverb app *secret*** — server-side-only, signs broadcasts from
the backend itself, has no role in the app's connection.

**⚠️ 18 Aug 2026 incident — read this if Live Calls ever stops updating live again.** A real
incident traced the entire chain end to end when an admin's "Publish Now" call never reached the
app. Backend-side, three things were wrong and are now fixed: Reverb wasn't running in
production at all (nothing ran `php artisan reverb:start` — fixed by adding `supervisord`,
`docker/supervisord.conf`, to run nginx/php-fpm/Reverb together as three supervised processes);
nginx had no route to Reverb exposed outside the container (fixed with an `/app/` location block
in `docker/nginx.conf` proxying WebSocket upgrades to Reverb's internal port — this is why the
production `host`/`port` above is the same public domain/port as the REST API, not a separate
address); and `REVERB_APP_KEY` was never actually set in the production environment (Reverb's
app registry, `config/reverb.php`, is keyed strictly off it — unset, Reverb still *accepts* the
WebSocket upgrade, so you'd see a `101 Switching Protocols` in dev tools, then immediately closes
the connection once it checks the key and finds no match, which looks identical to a routing
problem from the outside but isn't).

**App-side, two things were found that are still not fixed as of 18 Aug 2026** — both already
tracked as known gaps in the app repo's own `LIVE_CALLS_GUIDE.md` §B11: (1) the shipped
app is compiled with local-dev connection defaults (`host: localhost`, `wsPort: 8080`,
`encrypted: false`) — **`localhost` on a phone means the phone itself**, so a build with these
defaults can never connect no matter what the backend does; every real build needs the production
values above passed via `--dart-define` (check `lib/core/realtime/reverb_config.dart` for the
exact flag names it reads); and (2) there is still no polling fallback for when the socket can't
connect at all — see the "If the connection can't be established" paragraph below, which
recommends exactly this fix but it isn't built yet.

**To verify the connection chain independently of the rest of the app**, open a browser console
anywhere and run:
```js
new WebSocket('wss://tradefornation.tech/app/6rlxnap1ecklik2hsxig?protocol=7&client=js&version=8&flash=false')
```
`readyState` of `1` (OPEN) after a moment means key/routing/Reverb are genuinely working end to
end. `3` (CLOSED) right after a `101` in the Network tab means the key doesn't match production's
current value (ask the backend team to reconfirm it wasn't rotated); anything other than `101` at
all means the routing itself is broken (a backend problem, not an app one).

**Authenticating the connection — this is the part most likely to trip you up.** Every private
channel subscription (see below) triggers the client library to call
`POST /broadcasting/auth` with `channel_name`/`socket_id` in the body. This endpoint requires the
exact same `Authorization: Bearer <token>` header as every other authenticated endpoint in this
guide — **not** a session cookie, not a separately-issued socket token. Whatever Pusher/Reverb
client library you use, you must configure it to attach your existing Sanctum bearer token as an
`Authorization` header on its internal auth requests (most Pusher client libraries expose an
`authEndpoint` + custom `auth.headers` option for exactly this). If the header is missing or the
token is invalid/expired, the auth request fails and the subscription silently never receives
anything — check this first if calls aren't arriving.

**Channel to subscribe to:** `private-live-calls.user.{your_user_id}` — a **private** channel
(note the `private-` prefix your client library adds automatically when you request a "private"
subscription; you don't type that prefix yourself), one per user, using your own numeric user id
from `GET /user` (Section 5.6). Subscribing to any other user's channel will fail (`403`) even
with a perfectly valid token of your own — the server checks that the channel's `{userId}`
matches the token's actual owner, nothing else.

**Event to listen for:** `.live.call.posted` (the leading dot matters — this is a Pusher
"client event naming" convention most libraries require for a custom-named broadcast event; omit
it and your listener silently never fires even though the event genuinely arrived).

**Payload — identical shape to a single item from `GET /live-calls`'s `data` array** (Section
5.27):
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
(See Section 5.27's note above, or `LIVE_CALLS_GUIDE.md` Section 3, for the full field
reference — `segment`/`strike_price`/`option_type`/`expiry_date`/`validity_type`/`validity_date`
were added 15 Aug 2026.)
This is deliberately the same shape both ways so you can reuse one parsing model for both the
initial backlog fetch and every live event — you never need to tell the two apart at the parsing
layer, only at the "where did I get this row from" layer (append to your local list either way).

**Recommended flow:**
1. On login/app start, call `GET /live-calls` (5.27) to populate the feed with everything already
   posted.
2. Open the Reverb connection and subscribe to your own private channel.
3. Every `.live.call.posted` event received while connected: prepend it to your local list
   (it's always newly published, never something already in your Section 5.27 fetch).
4. On reconnect after any disconnection (app backgrounded, network drop), re-fetch `GET
   /live-calls` once to pick up anything posted while you were disconnected, then resume
   listening — the socket has no "replay missed events" feature, the REST endpoint is your
   catch-up mechanism.

**What you will never receive:** a call whose `audience` you don't currently qualify for (an
active Paper Trading subscription and/or an accessible course purchase, decided entirely
server-side — see the Admin-side docs for the exact rule) — the server never even sends it to
your channel, so there's nothing to filter client-side. A `scheduled` call (not live yet) is
never broadcast at all until its scheduled time arrives or an Admin publishes it early.

**If the connection can't be established** (Reverb unreachable, wrong credentials): this is not
fatal to the feature — `GET /live-calls` (5.27) always works independently and returns the exact
same data as a plain list. A reasonable fallback is polling that endpoint on an interval (e.g.
every 60 seconds) whenever the socket connection is down, and stopping the poll once it
reconnects.

---

## 11. Realtime delivery — Community Chat (added 18 Aug 2026, **changed to a private channel 19 Aug 2026**)

**Same Reverb server as Section 10 — one connection, subscribed to more than one channel if
you're doing both features at once.** You do not open a second WebSocket connection for Chat;
the Live Calls connection details (Section 10's "Connection details") are identical here.

**Updated 19 Aug 2026 — this is now a private per-user channel, exactly like Live Calls, not a
public one.** Originally, Phase 5's entire scope was a single global room every logged-in user
shared with no eligibility check, so a public channel made sense. Now that viewing (not just
sending — see 5.28/5.29's `403` cases) can be gated by an Admin-configured rule, a public channel
can no longer be used — there's no way to stop an ineligible client from simply connecting to a
public channel directly, bypassing whatever the app's own UI shows. **You must do the exact same
`/broadcasting/auth` setup Section 10 walked through** — read that section's "Authenticating the
connection" paragraph if you haven't already; it applies here verbatim.

**Channel to subscribe to:** `private-community-chat.user.{your_user_id}` — a **private**
channel (the `private-` prefix is added automatically by your client library when you request a
"private" subscription, same as Live Calls), one per user, using your own numeric user id from
`GET /user` (Section 5.6). Subscribing to any other user's channel fails (`403`) even with a
valid token of your own — the server only checks that the channel's `{userId}` matches your
token's actual owner; it does **not** re-check eligibility at the channel-auth layer (eligibility
is decided separately, server-side, by which users' channels a given event is even broadcast to
— see below). In practice this means: if you're eligible, your channel receives events; if you're
not, your channel exists and you can subscribe to it, but nothing is ever sent there.

**Event to listen for:** `.chat.message.sent` (same leading-dot requirement as Live Calls'
`.live.call.posted` — most Pusher-protocol libraries need it for a custom broadcast event name).

**Payload — identical shape to a single item from `GET /chat/messages`'s `data` array** (Section
5.28):
```json
{
  "id": 42,
  "user_id": 8,
  "username": "Pratap21",
  "message": "Anyone else watching the banking index?",
  "created_at": "2026-08-18T09:06:31+00:00"
}
```
Same "one parsing model either way" reasoning as Live Calls — you never need to distinguish a
socket-delivered message from a backlog-fetched one at the parsing layer, only prepend vs. append
at the "where does this go in my list" layer.

**Recommended flow:**
1. On login/app start, call `GET /chat/messages` (5.28) to populate the room with recent history
   — if this comes back `403`, you're not currently eligible to view the room at all; don't
   proceed to subscribe (see the note at the end of this section).
2. Open the Reverb connection (same connection as Live Calls, if both are in use) and subscribe
   to your own private `community-chat.user.{your_user_id}` channel.
3. Every `.chat.message.sent` event received while connected: prepend it to your local list.
4. Every `.chat.message.hidden` / `.chat.message.unhidden` event (added 19 Aug 2026, Phase 5.5
   — see below): update that one message in your local list rather than re-fetching everything.
5. On reconnect after any disconnection: re-fetch `GET /chat/messages` once before resuming the
   listener — same reasoning as Live Calls, the socket has no "replay missed events" feature.

**If `GET /chat/messages` (or the channel subscription) comes back `403`:** this means the
Admin-configured `chat.access_rule` currently excludes you — don't retry, don't treat it as a
connection problem, and don't show the chat UI at all until/unless the user's eligibility changes
(e.g. they purchase a course or subscribe to Paper Trading) and you re-check. There's no push
notification telling you when this changes — you'll only find out the next time you call
`GET /chat/messages` or try to reconnect.

**`.chat.message.hidden` (added 19 Aug 2026)** — fires the instant an Admin hides a message.
Payload is deliberately minimal, just the id:
```json
{ "id": 42 }
```
Remove (or grey out, your call) the message with this id from your local list — it's also
already excluded from `GET /chat/messages` going forward, so a fresh fetch would never show it
either way. There's no reason given (a banned-word match, a report, an Admin's own judgment) —
none of that is exposed to the app.

**`.chat.message.unhidden` (added 19 Aug 2026)** — fires if an Admin reverses a hide. Payload is
the **full** message shape (same as `.chat.message.sent`, not just an id):
```json
{
  "id": 42,
  "user_id": 8,
  "username": "Pratap21",
  "message": "Anyone else watching the banking index?",
  "created_at": "2026-08-18T09:06:31+00:00"
}
```
Sent as a full payload rather than just an id because the backend can't know whether your app
removed the message entirely (needing the content back to restore it) or only greyed it out
(needing just the id) — the full shape works either way. Treat it like a fresh `.chat.message.sent`
for that id: insert/restore it in your local list at the right position.

**What you will never receive:** a hidden message in `GET /chat/messages` or in the initial
`.chat.message.sent` broadcast — it's excluded at the query/broadcast level, not filtered
client-side.

**If the connection can't be established:** not fatal — `GET /chat/messages` (5.28) always works
independently. Same polling-fallback recommendation as Live Calls (Section 10's last paragraph)
applies here — and as of 18 Aug 2026, **neither feature actually has this fallback implemented
in the app yet** (see `LIVE_CALLS_GUIDE.md` Section 6.2a for the fuller incident writeup);
worth building once, shared by both features, rather than twice.
