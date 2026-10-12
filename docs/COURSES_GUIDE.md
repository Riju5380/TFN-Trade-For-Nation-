# Courses, Exams & Certificates — Complete Guide

> One file for everything Courses / Exams / Certificates on the app side.
> **Part A** is the feature-by-feature developer guide (data model, access rule, exams,
> certificates, free vs. premium, endpoint quick reference) — current as of 13 Aug 2026,
> including the Razorpay purchase flow.
> **Part B** is the step-by-step user journey (which call drives which screen state, in order),
> a verified 12 Aug 2026 walkthrough. ⚠️ Part B predates in-app purchase: wherever it says
> "no purchase/checkout endpoint" or "an Admin enrolls the user", read Part A §6 and
> `RAZORPAY_PAYMENT_GATEWAY_GUIDE.md` instead — purchases now happen in-app.
>
> Exact request/response JSON for every endpoint: `FLUTTER_APP_API_GUIDE.md` §5.11–5.26, §9.

---

# Part A — Developer guide by feature area

_Originally: Phase 2 — Courses Section: complete developer guide_

> **Audience:** the Flutter app developer building the Courses/Exams/Certificates screens.
> This document is self-contained — you shouldn't need any other file in this repo to build
> against it. For the raw request/response contract of every endpoint mentioned here, the
> authoritative reference is `FLUTTER_APP_API_GUIDE.md` Sections 5.12–5.26 and 9.1–9.3 — this
> guide organizes and explains the same facts by feature area instead of by endpoint number, and
> adds the dedicated Free-vs-Premium walkthrough at the end.
>
> **Last updated:** 13 August 2026, covering everything built in Phase 2 through the Razorpay
> paid-purchase flow. Base URL, auth headers, error shapes, and rate limits are exactly as
> described in `FLUTTER_APP_API_GUIDE.md` Sections 2–7 — not repeated here.

---

## 1. What Phase 2 actually covers

"Courses Section" in this project's backend build plan (Phase 2) is not just
the course list — it's five sub-modules that build on each other:

| Sub-phase | What it is | Built |
|---|---|---|
| 2.1 Courses CRUD | Course catalogue, categories, purchases/enrollments, ratings | ✅ |
| 2.2 Modules + Content | A course's syllabus — modules, and typed content items inside them | ✅ |
| 2.3 Exams | One Final Exam per course, questions, scoring | ✅ |
| 2.4 Completion Logic | Module progress → exam unlock → automatic certificate generation | ✅ |
| 2.5 Certificates | Templates, admin approval gate, the public Verify page | ✅ |

All five are fully built on both the Admin side and the App API side. Nothing in this document
describes a planned-but-not-built feature — everything here is live today (against the Stub
payment gateway for the two paid flows; see Section 6).

---

## 2. The data model, in plain terms

```
CourseCategory (optional grouping, e.g. "Trading", "Investment")
   └── Course (title, price, instructor_name, duration, validity_days, category)
          ├── CourseModule (ordered)
          │      └── ModuleContent (typed: Video/PDF/Notes/Documents/Links/Quiz/…)
          ├── Exam (at most ONE per course — the course's Final Exam)
          │      └── ExamQuestion (mcq or true_false)
          │             └── ExamQuestionOption
          ├── CoursePurchase (one row per user who has ever bought/enrolled/been granted access)
          ├── CourseRating (one row per user, 1–5 stars)
          └── UserCertificate (generated once completed + exam passed)
```

Key things to internalize before writing any UI:

- **A course's structure is always public.** Every module's title, every content item's title
  and type, and the exam's existence are visible to *every* authenticated user, purchased or
  not — this is what lets you render a syllabus/preview before someone buys. Only the actual
  *payload* of a content item (the video link, the document file, the notes text) is locked.
- **A course has at most one exam.** This used to allow multiple; it doesn't anymore (enforced
  server-side). Design your "Exams" tab around "zero or one exam," not a list.
- **Content type is admin-managed, not a fixed enum.** The seeded defaults are Video, PDF,
  Notes, Documents, Links, Quiz — but an Admin can add more without any backend code change.
  Never write a `switch` that assumes those are the only six values; render unknown types with
  a sensible generic fallback.
- **A content item exposes three raw value fields** (`external_url`, `document_url`, `notes`),
  and only the one relevant to its type is ever filled in — the others are always `null`. This
  is intentional (matches how the Admin panel's own form works), not something to "fix" on your
  end.

### 2.1 Content type → which field holds the real value

| Content type (typical) | Field | Notes |
|---|---|---|
| Video | `video` | **Changed 12 Oct 2026.** The Admin uploads the file; it's converted to HLS and streamed from a private CloudFront distribution with signed cookies. `video` is `null` or `{status: processing/failed/unavailable/ready}`; when `ready` it has `hls_url`, `cookies`, `expires_at`. Full contract: `FLUTTER_APP_API_GUIDE.md` §5.14a. |
| Links | `external_url` | A plain external link (Video used to share this field before 12 Oct 2026). |
| PDF / Documents | `document_url` | A real file uploaded to and served from this backend. |
| Notes | `notes` | Plain text, typed directly by the Admin — no file at all. |
| Quiz | *(none yet)* | A placeholder row today — not linked to a real Exam. Treat it as informational only. |

---

## 3. Access — the one rule everything is gated by

Every gate in the Courses/Exams API (module content, ratings, exam list/detail/attempts, module
completion) is decided by exactly **one** server-side rule, so you will never see two endpoints
disagree about whether a user has access to a course. In order of precedence:

1. An Admin manually **granted** access → access, full stop, regardless of anything else below.
2. An Admin manually **revoked** access → no access, full stop.
3. Otherwise: access exists only if a `CoursePurchase` row's `status` is `completed` **and**
   either the course has no expiry (`validity_days` was `null` → lifetime) or that specific
   purchase's `expires_at` is still in the future.

**A `CoursePurchase` row (the thing rule 3 checks) can be created three different ways** — all
of them satisfy the rule identically once created:

1. An Admin manually enrolls the user from the Admin panel's Enrollments screen (works for a
   course of any price — this is how an Admin comps access).
2. The app calls `POST /courses/{id}/enroll` for a **free** course (Section 6.1 below).
3. The app runs the real Razorpay purchase flow for a **priced** course (Section 6.2 below).

**Build your "does this user have this course" UI off the `has_access` boolean the course
endpoints return — never try to infer it from `price`/`is_free` yourself, and never assume a
purchase is done just because a payment SDK's success callback fired** (see Section 6.2's note
on why the verify call still matters even then).

### 3.1 Completion — a second, separate layer on top of access

Having access lets a user *see* module content. **Completion** is what unlocks the exam, and
it's tracked independently:

- `course_progress_percent` = (completed modules ÷ total modules) × 100 for the current user,
  computed live on every request — never cached, never something you should precompute
  client-side. Mark a module complete by calling
  `POST /courses/{id}/modules/{moduleId}/complete` as the user actually finishes it (however
  your UI defines "finished" for that content type). Calling it again for an
  already-completed module is a safe no-op.
- `course_completed` becomes `true` once `course_progress_percent` reaches the course's own
  `completion_threshold_percent` — an admin-set value **per course** (default 100, so most
  courses genuinely require every module, but an Admin can lower it for a specific course). A
  course with zero modules is treated as vacuously 100% complete.
- `course_completed` is what flips the course's exam from locked to unlocked — see Section 4.3.

---

## 4. Exams

### 4.1 One exam per course

A course has **at most one** exam — its Final Exam. `GET /courses/{id}/exams` returns a list
purely for shape-consistency with other list endpoints, but you can safely design your UI
around "zero or one item." An Admin can also detach an exam from a course without deleting it
(it becomes "Unassigned"); while that's the case, the course's exam list is simply empty — don't
special-case this differently from "no exam was ever created."

### 4.2 Question types

Every question is one of:

- **`mcq`** — 2 or more admin-typed options, exactly one correct.
- **`true_false`** — always exactly 2 options, always literally `"True"` then `"False"` in that
  exact order (index 0/1, guaranteed server-side).

Render both identically (a single-select list) — the only practical difference is the fixed
2-row count for `true_false`. **The correct answer is never sent to the app** — a question's
`options[]` only ever contains `id`/`option_text`. Build your quiz UI entirely off `id` values;
correctness is decided exclusively server-side when you submit.

### 4.3 Unlocking, attempts, and the retry cooldown

Three independent gates stack on top of each other, in this order:

1. **Course access** (Section 3) — no access → every exam endpoint `403`s.
2. **Unlock** — the exam becomes attemptable only once `course_completed` is `true` for that
   user, **or** an Admin has manually granted a one-off unlock for that specific exam
   regardless of real progress. Check the `unlocked` field on the exam list/detail response
   before letting a user tap into it — an exam still *appears* in the list even when locked, so
   show it greyed out with a "complete the course to unlock" message rather than hiding it.
3. **Attempt cap** (`max_attempts`, `null` = unlimited) and, independently, a **retry
   cooldown** (`retry_wait_days`, `null` = none) that kicks in only after a *failed* attempt —
   a user whose most recent attempt failed can't retry until that many days have passed, even
   if they're otherwise unlocked. Unlock and cooldown answer two different questions ("can you
   touch this exam at all" vs. "can you attempt it again right now") and never bypass each
   other.

Scoring is synchronous — the submit response already contains the final `score`/`is_passed`,
there is no polling step. `pass_marks` and `total_questions` are always computed live
server-side; never re-derive them from `total_marks`/`passing_percentage` yourself.

### 4.4 Passing triggers a certificate automatically

The moment a user has `course_completed: true` **and** at least one passing exam attempt, a
certificate is generated automatically — there is no separate "claim your certificate" call.
It starts `pending` and is invisible to the app until an Admin approves it (see Section 5), so
**don't build a "certificate earned!" screen directly off a passing exam response** — prompt the
user to check their Certificates tab instead, or poll it.

---

## 5. Certificates

A certificate becomes visible to the app only once an Admin has explicitly reviewed it —
`GET /certificates` never returns a still-`pending` row, by design (this project never
auto-issues a certificate the instant it's earned). Once reviewed, it's one of:

- **`approved`** — has a real `file_url` (a direct, no-extra-auth-needed link to the rendered
  PDF) and a real `issued_at`.
- **`rejected`** — has a real `rejection_reason` you should surface to the user, and no
  `file_url`. An Admin can later correct and approve the *same* row (not a new certificate),
  at which point it flips to `approved` with a real file.

There is no Revoke or Reissue action anymore — both existed briefly and were removed; Reject
(for a still-pending certificate) is the only negative outcome you'll ever see. The template
used to render the PDF is chosen by which course it was earned for (an Admin assigns templates
to courses directly, with an org-wide default as a fallback) — this is an Admin-configuration
detail with no bearing on what you consume from the API.

---

## 6. Free vs. Premium courses — the part you asked about specifically

Every course has a single `price` field. There is **no separate "is this course free" flag set
by an Admin** — a course is free purely because its price is `0`, and every response that
returns a course also returns a derived convenience field, **`is_free`**, computed server-side
as `price == 0`. Always branch your purchase UI off `is_free`, never off comparing `price`
yourself, so you can never drift out of sync with how the server actually decides it.

**The two paths lead to the exact same outcome** — a `CoursePurchase` row with
`status: completed` — and every downstream gate (module content, ratings, exam access, module
completion) treats access granted either way completely identically. The only difference is
*how* that row gets created.

### 6.1 Free courses (`is_free: true`, `price == 0`) — self-enroll, no payment

Call `POST /courses/{id}/enroll` with no request body. This is a genuine "flip access on"
action, not a purchase in disguise — no money changes hands, no Razorpay involvement at all.

```
POST /api/v1/courses/12/enroll
Authorization: Bearer <token>

200 →
{
  "message": "Enrolled — you now have access to this course.",
  "data": { "id": 12, "title": "Investment Bootcamp", "has_access": true, "...": "rest of the course object" }
}
```

- **Idempotent.** Calling it again for a course you already have access to (from this same
  call, or an Admin grant) just returns success with the current state — no error, no
  duplicate row. Safe to call defensively right before opening a free course's detail screen.
- Rejects with `403` (`"This course is not free — purchase it instead."`) if you call it on a
  priced course — don't rely on this as your primary check; gate the button itself on `is_free`.
- `validity_days` (if the course has one) is applied exactly the same way a paid purchase would
  apply it — a "free" course can still have a limited-time access window if the Admin set one.

### 6.2 Priced courses (`is_free: false`, `price > 0`) — Razorpay checkout

This is a real two-step flow: create an order, then verify the payment.

**Step 1 — create the order:**
```
POST /api/v1/courses/12/purchase
Authorization: Bearer <token>

200 →
{
  "purchase_id": 42,
  "order_id": "order_Nk8vXyZ...",
  "amount": 1499,
  "currency": "INR",
  "key": "rzp_live_..."
}
```
Pass `order_id`, `amount × 100` (the SDK wants paise, the API gives you rupees), `currency`, and
`key` straight into Razorpay's Checkout SDK to open the payment sheet. Calling this again before
finishing checkout is safe — it returns the *same* `purchase_id`/`order_id` instead of creating
a second Razorpay order, so retry freely if the user backs out and comes back.

**Step 2 — verify the checkout, the instant Razorpay's success callback fires:**
```
POST /api/v1/course-purchases/42/verify
Authorization: Bearer <token>
{
  "razorpay_order_id": "order_Nk8vXyZ...",
  "razorpay_payment_id": "pay_Nk8w2A...",
  "razorpay_signature": "9ef4dffbfd84f1318f6739a3ce19f9d85851..."
}

200 →
{
  "message": "Payment verified — you now have access to this course.",
  "data": { "id": 12, "title": "Investment Bootcamp", "has_access": true, "...": "rest of the course object" }
}
```
Pass through exactly the three fields Razorpay Checkout's own callback gives you — don't
construct or guess them.

**Two things worth understanding, not just implementing:**

- **You don't strictly have to call `verify()` for the purchase to eventually complete.** A
  server-side Razorpay webhook independently completes the same purchase as a fallback (in case
  the app crashes right after payment, before this call goes out) — `has_access` will still
  become `true` eventually even if you never call `verify()`. Calling it is what makes the
  unlock happen *immediately* for the user waiting on your screen, instead of on the next
  webhook delivery. So: always call it when you can, but don't treat its absence as "the
  purchase failed."
- **A successful Checkout callback firing is not proof the purchase is recorded.** The
  signature check inside `verify()` is what actually proves the payment happened server-side —
  don't unlock UI state client-side just because Razorpay's SDK reported success; wait for this
  call's `200`.

Calling `verify()` again on an already-verified purchase is safe (`"Already verified"`, current
unlocked data, not an error).

### 6.3 Real money isn't live yet

The full purchase flow above is built and verified end-to-end against a Stub payment gateway,
but real Razorpay credentials (Key ID/Key Secret/Webhook Secret) are still pending from the
client — until an Admin enters them in Settings, `POST /courses/{id}/purchase` won't return a
*real*, chargeable order. Treat the flow as **ready to integrate against today**, not yet ready
to take real money in production.

### 6.4 The Admin's manual enrollment path still exists, separately

Independent of everything above, an Admin can still manually grant (comp) access to **any**
course — free or priced — from the Admin panel's Enrollments screen, with no payment involved.
This is unaffected by and unrelated to the app-facing flows in 6.1/6.2; you don't call anything
for this path, a user granted access this way will simply already show `has_access: true` the
next time your app checks.

---

## 7. Quick reference — every Courses-related endpoint

| Method | Endpoint | Purpose | Gate |
|---|---|---|---|
| GET | `/courses` | List published courses | auth |
| GET | `/course-categories` | List categories | auth |
| GET | `/courses/{id}` | Course detail — modules/content, locked unless access | auth |
| POST | `/courses/{id}/rating` | Rate a course (1–5, replaces your own prior rating) | auth + access |
| GET | `/courses/{id}/exams` | This course's exam (0 or 1 item) | auth + access |
| GET | `/exams/{id}` | Exam detail with questions (no answer key) | auth + access + unlocked |
| POST | `/exams/{id}/attempts` | Submit and score an attempt | auth + access + unlocked + not-cooldown |
| GET | `/exams/{id}/attempts` | Your own attempt history | auth + access + unlocked |
| POST | `/courses/{id}/modules/{moduleId}/complete` | Mark a module done | auth + access |
| POST | `/courses/{id}/enroll` | Self-enroll into a **free** course | auth, `is_free` only |
| POST | `/courses/{id}/purchase` | Create a Razorpay order for a **priced** course | auth, priced only |
| POST | `/course-purchases/{id}/verify` | Verify a paid checkout | auth |
| GET | `/certificates` | Your own approved/rejected certificates | auth |

Full request/response bodies, every error shape, and rate limits: `FLUTTER_APP_API_GUIDE.md`
Sections 5.12–5.23 and 5.11.

---

# Part B — End-to-end workflow, step by step

> Section numbers in Part B are prefixed `B` (e.g. §B3); plain numbers refer to Part A.

## B1. The one rule to internalize before anything else

Every gate in this section is decided by `CoursePurchase::hasAccess()` on the backend — see
**Part A §3** for the three rules (Admin grant / Admin revoke / completed + not expired).
Build your UI entirely off the `has_access` boolean the API gives you.

---

## B2. The full journey, in order

This is the path a real user takes, start to finish. Each numbered step names the endpoint that
drives it (see `FLUTTER_APP_API_GUIDE.md` for the exact contract) and what changes in your UI.

```
 1. Browse courses                     GET /courses
 2. Open a course (locked)             GET /courses/{id}
        │  has_access: false → structure visible, content locked
        ▼
 3. (Admin enrolls the user — outside the app, no endpoint for this yet)
        │
 4. Open the course again (unlocked)   GET /courses/{id}
        │  has_access: true → content unlocked, course_progress_percent becomes a number
        ▼
 5. Consume content, mark modules done POST /courses/{id}/modules/{moduleId}/complete
        │  repeat per module — course_progress_percent climbs toward 100
        ▼
 6. Course reaches its threshold        (course_completed flips true — no extra call needed,
        │                                it's a side effect of the last module-complete response)
        ▼
 7. Exam unlocks                        GET /courses/{id}/exams  → unlocked: true
        │  (or an Admin manually unlocked it early, regardless of progress)
        ▼
 8. Open the exam, see questions        GET /exams/{id}
        ▼
 9. Submit an attempt                   POST /exams/{id}/attempts
        │
        ├─ FAILED → cooldown starts (retry_wait_days) → user must wait, then retry from step 9
        │
        └─ PASSED → a certificate is generated automatically, status: pending
                    (nothing in this response tells you that — see step 11)
        ▼
10. (Admin approves the certificate — outside the app, no user action triggers this)
        ▼
11. Certificate becomes visible          GET /certificates
        │  now appears with issued_at set and a real file_url
        ▼
12. (Optional) Anyone can verify it      the public, no-login web page /verify-certificate
                                          (not an API call — a web URL you could deep-link to)
```

Steps 3 and 10 are the two places a human Admin acts outside your app — everything else is a
direct API call you make. The rest of this document walks through each numbered step in detail.

---

## B3. Step-by-step

### Step 1–2: Browse and preview, before purchase

`GET /courses` and `GET /courses/{id}` never require course access to call — only a valid
Bearer token. A course's **structure** (every module's title, and every content item's title,
type, and order) is always visible to everyone, purchased or not. This is what lets you build a
"5 modules · 22 lessons" syllabus preview on a course's landing/detail page before anyone buys.

Only the **content itself** is locked pre-purchase: a content item's `external_url` /
`document_url` / `notes` (whichever field its type actually uses) comes back as `null`, with
`"locked": true`, until `has_access` is `true` for that user. `course_progress_percent` and
`course_completed` are also `null` (not `0`/`false`) without access — treat `null` as "not
applicable yet," never as a fake zero.

**UI guidance:** show the full module/content list always. Render each locked content row with
a lock icon and no tap action; render unlocked rows normally based on `content_type`. Don't wait
for a second call to know whether to show the syllabus — one `GET /courses/{id}` call gives you
everything needed for both the locked and unlocked states.

### Step 3: Getting access (outside your app, for now)

There is nothing to build here. An Admin enrolls the test user from the Admin panel's
Enrollments screen. Once that happens, the *same* `GET /courses/{id}` call you already built for
step 2 will simply start returning unlocked content — no separate "purchase confirmed" endpoint
or webhook to listen for. Poll or re-fetch the course detail after whatever your app's natural
refresh point is (returning to the screen, pull-to-refresh, etc.).

### Step 4–5: Consuming content and tracking progress

Once `has_access` is `true`, every content item's real value is populated and `locked` is
`false` for all of them. As the user finishes a module — however your UI defines "finished" for
that content type (watched a video to the end, opened a document, read the notes) — call
`POST /courses/{id}/modules/{moduleId}/complete`. There's no request body.

This call is **not itself gated by anything beyond course access** — it's a plain mark-done
action, not conditioned on actually having viewed the content (the backend trusts your app's own
"finished" definition). Calling it again for an already-completed module is harmless — no error,
no duplicate effect, so you don't need to track client-side whether you've already called it.

The response gives you the **whole course's** updated state immediately:
```json
{ "message": "Module marked complete.", "course_progress_percent": 100, "course_completed": true }
```
Use this directly to update your progress bar and to flip the exam tab from locked to unlocked
in your UI — you don't need a separate `GET /courses/{id}` round trip just to see the new
percentage.

**UI guidance:** show a progress bar/percentage driven by `course_progress_percent` from either
this response or the course detail call. Don't compute the percentage yourself from module
completion flags you're tracking locally — the server is the only source of truth, and it's
computed live every time, never cached.

### Step 6–7: Completion unlocks the exam

`course_completed` becomes `true` once `course_progress_percent` reaches the course's own
completion threshold — an admin-set, per-course value (default 100%, so most courses genuinely
require every module). A course with zero modules is vacuously already 100% complete.

There is no separate "exam unlocked!" push or event. The moment `course_completed` flips `true`,
the *next* time you call `GET /courses/{id}/exams`, that course's exam will have
`"unlocked": true`. **The exam still appears in this list even while locked** — don't hide it
entirely; show it greyed out with a "complete the course to unlock" message. Two independent
paths can flip `unlocked` to `true`:

1. `course_completed` is `true` for this user (the normal path), **or**
2. An Admin has manually granted this specific user an unlock for this specific exam, regardless
   of their real progress (a support/override action on the Admin side — you'll just see
   `unlocked: true` with no other explanation available through the API).

**A course has exactly one exam** (its "Final Exam") — `GET /courses/{id}/exams` will never
return more than one item per course going forward. Design your "Exams" tab as showing that one
exam's card, not a list UI built for many.

### Step 8: Opening the exam

`GET /exams/{id}` only succeeds if both course access **and** the unlock gate (step 6–7) pass —
otherwise it's a `403` (`"Complete the course before you can take this exam."`). Always gate the
UI on `unlocked` from step 7's response rather than relying on this 403 as your primary signal —
a real user should basically never see this error if your "Start exam" button only appears when
unlocked.

Every question comes back with its options' `id`/`option_text`, but **never `is_correct`** — the
answer key never leaves the server. Build your quiz screen entirely off `options[].id`: when the
user taps an answer, remember that option's `id` to send back in step 9. There are exactly two
question types, `mcq` (2+ options) and `true_false` (always exactly 2 options, "True" then
"False" in that fixed order) — render both as a single-select list, no special-casing needed
beyond the row count.

### Step 9: Submitting an attempt

`POST /exams/{id}/attempts` scores the attempt **synchronously** — the response already has the
final `score`/`is_passed`, there's no "submitted, check back later" polling step. You don't have
to send an answer for every question; an omitted question or one sent with
`selected_option_id: null` simply scores 0 for that question rather than failing the whole
submission.

Before this call even becomes reachable, two independent gates already had to pass, and both can
still produce a `403` here if your UI let the user reach this screen incorrectly:

- **`max_attempts` exhausted** — check `attempts_remaining` from step 7/8's response before ever
  showing "Start exam"; this should be a rare/impossible path in a correctly built UI, not the
  normal way a user discovers they're locked out.
- **Retry cooldown active** — if the user's most recent attempt at this exam failed and the
  exam's `retry_wait_days` isn't `null`, a new attempt is refused until that many days have
  passed since the failed attempt. The 403 message includes the exact date they can retry
  (`"You did not pass your last attempt. You can retake this exam on 11 Sep 2026."`) — there's
  no separate machine-readable date field today, so parse it out of the message if you want a
  countdown, or just show the text.

**Important: an Admin-granted unlock (step 6–7) never bypasses the retry cooldown.** They answer
two different questions — "can you touch this exam at all" vs. "can you attempt it again right
now" — so a manually-unlocked user who just failed still has to wait out the same cooldown as
anyone else.

**If the attempt passes and the course was already complete, a certificate is generated
automatically** — this is the one place in the whole flow where something happens that this
specific API response doesn't tell you about. The new certificate starts `pending`; nothing in
the `POST /exams/{id}/attempts` response indicates a certificate now exists. **Do not build a
"certificate earned!" celebration screen triggered directly off this call** — instead, prompt the
user to check their Certificates tab, or poll `GET /certificates` afterward (see step 11).

If the attempt fails, nothing else happens automatically — no certificate, and the cooldown
above starts counting from this attempt's timestamp.

### Step 10: Approval (outside your app)

Same shape as step 3 — nothing to build. An Admin reviews the pending certificate and approves
it from the Admin panel. There is no user-facing "request review" action and no notification
API for this — the only way your app finds out is by asking (step 11).

### Step 11: The certificate becomes real

`GET /certificates` only ever returns the authenticated user's own **approved** certificates — a
`pending` or later-`revoked` one never appears here at all, by design (this is the same rule the
public verify page uses to decide Valid/Invalid, so the two can never disagree). Once an Admin
approves it, this list starts including it, now with a real `issued_at` timestamp and a
`file_url` you can hand straight to a downloader or PDF viewer — no extra auth needed on the file
URL itself.

**UI guidance:** since there's no push/webhook for "your certificate was approved," poll this
endpoint on a natural cadence (opening the Certificates tab, pull-to-refresh) rather than trying
to time it around the exam-pass moment from step 9.

### Step 12: Public verification (optional, not an API call)

`https://tradefornation.tech/verify-certificate?certificate_number=...` is a genuinely public,
unauthenticated **web page** (not a JSON endpoint) — anyone with a certificate number can check
it's genuine, no login of any kind. If your app wants a "Share certificate" action, this URL
(built from the certificate's own `certificate_number`, which `GET /certificates` already gives
you) is what you'd share — opening it in a browser shows Name/Course/Issue Date and a
Valid/Invalid badge. A missing, still-`pending`, or `revoked` certificate number all show an
identical generic "Invalid" message on that page — it's deliberately impossible to use this page
to fish for which certificates exist but aren't approved yet.

---

## B4. State reference

**Course access** (`has_access` on 5.12/5.14):
| State | Meaning |
|---|---|
| `false` | No qualifying purchase, or one that's expired/revoked. Structure visible, content locked. |
| `true` | A completed, non-expired, non-revoked purchase — or an Admin override grant. Content unlocked. |

**Course completion** (`course_completed` on 5.14, or the module-complete response):
| State | Meaning |
|---|---|
| `null` | User has no access yet — completion isn't meaningful without access. |
| `false` | Has access, but `course_progress_percent` hasn't reached the course's threshold yet. |
| `true` | Threshold reached — the course's exam is now unlockable via this path. |

**Exam unlock** (`unlocked` on 5.16/5.17):
| State | Meaning |
|---|---|
| `false` | Neither `course_completed` nor a manual Admin unlock applies yet. Exam visible but not attemptable. |
| `true` | Either the course is complete for this user, or an Admin manually unlocked this exam for them. |

**Exam attempt outcome** (`is_passed` on 5.18/5.19):
| State | What happens next |
|---|---|
| `false` (failed) | Retry cooldown starts (if `retry_wait_days` isn't `null`); no certificate. |
| `true` (passed) | If the course is complete, a certificate is generated automatically, `pending`. |

**Certificate status** (never directly exposed as a field — inferred from which list it's in):
| State | Where you'll see it |
|---|---|
| `pending` | Nowhere in the app API — `GET /certificates` never returns a non-approved certificate. |
| `approved` | Appears in `GET /certificates`, with `issued_at` set and a working `file_url`. Shows "Valid" on the public verify page. |
| `revoked` | Disappears from `GET /certificates` again (same filter as pending). Shows "Invalid" on the public verify page, indistinguishable from a made-up number. |

---

## B5. A concrete worked example (real values from a verified test run)

This mirrors an actual end-to-end curl walkthrough run against this backend — useful as a sanity
check that your own client-side sequence produces the same shape of results.

1. `GET /courses/18` (no access yet) → `has_access: false`, `course_progress_percent: null`.
2. *(Admin enrolls the test user.)*
3. `GET /courses/18` again → `has_access: true`, `course_progress_percent: 0`.
4. `GET /courses/18/exams` → one exam, `unlocked: false`.
5. `POST /courses/18/modules/17/complete` → `course_progress_percent: 50`, `course_completed: false`.
6. `POST /courses/18/modules/18/complete` → `course_progress_percent: 100`, `course_completed: true`.
7. `GET /courses/18/exams` → the same exam now shows `unlocked: true`.
8. `POST /exams/13/attempts` with a wrong answer → `score: 0`, `is_passed: false`.
9. `POST /exams/13/attempts` again immediately → `403`, "You did not pass your last attempt. You
   can retake this exam on [date 30 days later]."
10. *(30 days pass.)* `POST /exams/13/attempts` with the correct answer → `score: 10`,
    `is_passed: true`.
11. `GET /certificates` → still empty (certificate exists, but `pending` — not returned).
12. *(Admin approves the certificate.)*
13. `GET /certificates` → now returns it, `issued_at` set, `file_url` present.
14. The public verify page for that certificate's number shows "Valid" with the correct Name and
    Course.

---

## B6. Known gaps — don't build against these yet

- **No in-app purchase/checkout endpoint.** Blocked on payment gateway credentials. Every test
  enrollment needs an Admin to create it manually.
- **No push notification for certificate approval, or for anything else in this flow.** Every
  state change (access granted, exam unlocked, certificate approved) is discovered by *asking*
  (re-fetching the relevant endpoint), not by being told. Design your refresh points around
  natural UI moments (screen open, pull-to-refresh) rather than expecting a live update.
- **No machine-readable retry-cooldown date.** The exact date is embedded in the 403 error
  message text (step 9) — there's no separate `retry_available_at` field today.
- **Quiz-type content items inside a module are still just placeholder rows** — not linked to a
  real Exam yet. Don't build a "take this quiz inline in the module" feature; exams are a
  separate top-level flow (steps 7–9 above), reached via `GET /courses/{id}/exams`, not through
  module content.

---

For the exact request/response JSON, headers, query parameters, and error shapes referenced
throughout this document, see `FLUTTER_APP_API_GUIDE.md` Sections 5.12–5.20 (endpoint-by-endpoint
contract) and Section 9 (the same data-model background, written from the API-contract angle
rather than the workflow angle covered here).
