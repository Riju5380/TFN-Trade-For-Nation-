# Phase 2 — Courses Section: complete developer guide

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

"Courses Section" in this project's build plan (`DEVELOPMENT_WORKFLOW.md` Phase 2) is not just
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
| Video | `external_url` | **Always a link, never an uploaded file.** Videos live on YouTube/Vimeo/S3/etc.; there is no video-upload path anywhere in this backend, by design. |
| Links | `external_url` | Same field as Video — conceptually "any external link." |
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
