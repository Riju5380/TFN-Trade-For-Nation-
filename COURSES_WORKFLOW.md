# Phase 2 — Courses Section: End-to-End Workflow for the Flutter App Developer

> **Audience:** the Flutter mobile app developer, specifically for building the Courses/Exams/
> Certificates screens (Phase 2 of the backend). **This document is the workflow** — the order
> things happen in, which screen state follows which API call, and the gates a user has to pass
> through. For the exact field-by-field request/response JSON, validation rules, and error
> shapes of every endpoint mentioned here, see `FLUTTER_APP_API_GUIDE.md` Sections 5.12–5.20 and
> Section 9 — this document doesn't repeat that detail, it tells you the *order* to call things
> in and *why*.
>
> Reflects the actual, live code as of **12 August 2026** — verified via a real end-to-end curl
> walkthrough through every step below, not just read from source.

---

## 1. The one rule to internalize before anything else

Every gate in this entire section — module content, ratings, exam listing, exam detail, exam
attempts, module-complete — is decided by **exactly one function on the backend**,
`CoursePurchase::hasAccess()`. No endpoint has its own separate opinion about whether a user
"owns" a course. If you understand the three rules below, you understand every 403 you'll ever
get from this section:

1. An Admin **manually granted** access → the user has access, full stop, no matter what.
2. An Admin **manually revoked** access → the user has no access, full stop.
3. Otherwise: access only if the purchase is `status: completed` **and** either the course has
   no expiry (lifetime) or the purchase's `expires_at` is still in the future.

**There is currently no in-app purchase flow.** Every `course_purchases` row you'll see in a
test environment was created by an Admin from the Enrollments screen — the same mechanism used
for both a real (future) payment and a free/comped enrollment. Don't build a checkout screen yet
— there is no `/courses/{id}/purchase` endpoint to call. Build your UI entirely off the
`has_access` boolean the API gives you.

---

## 2. The full journey, in order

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

## 3. Step-by-step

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

## 4. State reference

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

## 5. A concrete worked example (real values from a verified test run)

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

## 6. Known gaps — don't build against these yet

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
