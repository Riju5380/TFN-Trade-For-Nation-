# Razorpay Payment Gateway — how it works, and how to go live

> **Audience:** whoever is wiring up real Razorpay credentials and testing the payment flow —
> the Admin/operator entering keys into Settings, the Flutter developer integrating the
> Checkout SDK, and anyone verifying it end-to-end before real money is involved. Self-contained
> — no other file in this repo is required to follow it.
>
> **Scope:** this backend uses Razorpay for exactly two things — **paid Course purchases** and
> **Paper Trading subscription payments**. Both share the exact same underlying mechanism
> described in Section 1; Sections 5–6 cover each flow's own specifics.

---

## 1. How the pieces fit together

There is **no Razorpay SDK/Composer package installed** in this backend. It talks to Razorpay's
plain REST API directly via Laravel's `Http` facade, and verifies every signature with PHP's
native `hash_hmac()` — the same "no vendor SDK, call the REST API directly" pattern already used
for every other third-party vendor in this project (MSG91, Vonage, Fast2SMS).

```
                     ┌─────────────────────────────────────────────┐
                     │   Admin Panel → Settings → Payment Gateway   │
                     │  (Key ID / Key Secret / Webhook Secret)      │
                     └───────────────────┬───────────────────────────┘
                                          │ read at request time
                                          ▼
 Flutter app                    Laravel backend                    Razorpay
 ───────────                    ───────────────                    ────────
 1. "Buy this"  ───POST /purchase──▶  creates an Order  ────────────▶ Orders API
                ◀── order_id, amount, key ───┘  (Http::withBasicAuth)

 2. opens Razorpay Checkout SDK with (key, order_id, amount)
    user pays inside Razorpay's own UI — this backend never touches card/UPI details

 3. Checkout's success callback fires in the app
    app ───POST /verify (order_id, payment_id, signature)───▶ backend
                                          │ hash_hmac verify against Key Secret
                                          ▼
                                  marks the purchase "completed"
                                  grants access / credits wallet

                     (meanwhile, independently, at any time)
 Razorpay ──POST /api/v1/webhooks/razorpay (payment.captured event)──▶ backend
                                          │ hash_hmac verify against Webhook Secret
                                          ▼
                          same "mark completed" logic — safe no-op if step 3 already ran
```

Two completely independent paths can mark the same payment "completed" — the app's own
`verify()` call (the fast path, fires the instant the user finishes paying) and Razorpay's
webhook (the authoritative fallback, fires even if the app crashes or closes right after
payment, before it can call `verify()`). Both are designed to be safe to run more than once or
in any order — see Section 4.

### 1.1 The three credentials, and what each one is for

| Credential | Where it's used | Who ever sees it |
|---|---|---|
| **Key ID** | Sent to the Flutter app so it can open Razorpay Checkout; also used server-side (with the Secret) to call the Orders API | Public — safe to ship inside the app |
| **Key Secret** | Server-side only: authenticates Orders API calls, and verifies a checkout's payment signature | **Never** leaves the backend |
| **Webhook Secret** | Server-side only: verifies that an incoming webhook POST genuinely came from Razorpay | **Never** leaves the backend — and it's a **different** secret from the Key Secret |

All three live as admin-editable rows in the `settings` table (`payment.razorpay_key_id`,
`payment.razorpay_key_secret`, `payment.razorpay_webhook_secret`) — never in `.env`, never
hardcoded — so they can be entered, rotated, or swapped between Test and Live mode from the
Admin panel with no code change or redeploy.

### 1.2 The Stub gateway — what runs today, before real keys exist

A second setting, `payment.gateway_provider`, decides which implementation actually runs:
`stub` (the default) or `razorpay`. The **Stub** gateway fakes an order id, always accepts any
signature as valid, and just logs what it would have done — it exists so the entire
purchase/verify/webhook pipeline can be built and tested without needing real credentials at
all. Every endpoint, response shape, and business rule described in this document behaves
identically under Stub and real Razorpay — the only difference is whether real money is
involved. **Nothing here should be tested against Stub and assumed done** — switching to
`razorpay` is a real behavior change (a real HTTP call to Razorpay, a real cryptographic
signature check) that needs its own test pass, covered in Section 7.

---

## 2. Creating a Razorpay account and generating keys

1. Sign up / log in at **https://dashboard.razorpay.com**.
2. Complete whatever business/KYC verification Razorpay requires for your account **before**
   trying to go live — Test mode keys work immediately without this, Live mode keys don't
   activate real charges until KYC is approved.
3. Razorpay's dashboard has a **Test/Live mode toggle** (top-left corner of the dashboard). Every
   screen below (API Keys, Webhooks) shows **different keys depending on which mode is
   currently selected** — always double-check which mode you're looking at before copying a key.

### 2.1 Generating Test Mode keys (do this first)

1. Switch the dashboard's mode toggle to **Test Mode**.
2. Go to **Settings → API Keys** (left sidebar, under "Account & Settings", or search "API
   Keys" in the dashboard's search bar).
3. Click **"Generate Test Key"**. Razorpay shows you a **Key ID** (starts with `rzp_test_...`)
   and a **Key Secret** — the Secret is shown **only once**, at generation time. Copy both
   immediately and store them somewhere safe (a password manager, not a chat message) — if you
   lose the Secret, you have to regenerate a new key pair, invalidating the old one.
4. Test Mode keys never move real money — Razorpay provides fake card numbers/UPI IDs
   specifically for this (Section 7.1) that always simulate either a success or a failure.

### 2.2 Generating Live Mode keys (do this only when ready to accept real payments)

1. Complete Razorpay's KYC/business verification first — Live Mode's "Generate Live Key" button
   stays disabled until this is approved.
2. Switch the mode toggle to **Live Mode**, go to **Settings → API Keys**, click **"Generate
   Live Key"**. You get a Key ID starting with `rzp_live_...` and a Key Secret, again shown only
   once.
3. Live keys process real transactions — real cards, real bank debits, real payouts to your
   settlement account. Treat the Key Secret with the same care as a database password.

### 2.3 Generating the Webhook Secret

This is a **separate** secret from the Key Secret above, and it's per-mode (Test mode and Live
mode each need their own webhook configured, since they're entirely separate environments on
Razorpay's side).

1. In the dashboard (in whichever mode — Test or Live — you're configuring), go to
   **Settings → Webhooks**.
2. Click **"+ Add New Webhook"**.
3. **Webhook URL**: `https://<your-domain>/api/v1/webhooks/razorpay` — replace `<your-domain>`
   with your real deployed domain (e.g. `https://tradefornation.tech/api/v1/webhooks/razorpay`).
   This must be a publicly reachable HTTPS URL — Razorpay cannot deliver a webhook to
   `localhost`, so this step only makes sense once the backend is deployed somewhere reachable
   from the internet (see Section 7.3 for how to test webhooks locally in the meantime).
4. **Active events**: check **`payment.captured`** at minimum — that's the only event this
   backend's webhook handler acts on today (every other event is safely ignored, see
   `RazorpayWebhookController`'s own logic). You can leave other events unchecked.
5. **Secret**: Razorpay lets you type in your own secret string here (it doesn't generate one
   for you) — make up a long, random string (e.g. generate one with
   `php artisan tinker --execute="echo Str::random(40);"` locally, or any password generator)
   and enter it here. This exact string is what goes into `payment.razorpay_webhook_secret` in
   Settings — copy it before saving, since Razorpay's dashboard won't show it back to you in
   plain text afterward.
6. Save. Razorpay will start POSTing `payment.captured` events to your webhook URL from this
   point on, for that mode.

---

## 3. Adding the credentials into the backend

All three settings live in one place: **Admin Panel → Settings → Payment Gateway** card.

1. Log in to the Admin panel, go to **Settings**.
2. Find the **Payment Gateway** card.
3. Set **Provider** to `Razorpay (real payments)` — while it's still `Stub`, none of the fields
   below are read or used by anything, regardless of what's typed into them.
4. Fill in:
   - **Key ID** → paste the `rzp_test_...` (or `rzp_live_...`) value from Section 2.1/2.2.
   - **Key Secret** → paste the matching Secret from the same step.
   - **Webhook Secret** → paste the random string you typed into Razorpay's webhook config in
     Section 2.3 (not anything Razorpay generated — you chose this value yourself).
5. **Save All**.

That's the entire backend-side setup — no `.env` changes, no redeploy, no code change. The
`payment.gateway_provider` setting is read fresh on every request (`Setting::get(...)` inside
`AppServiceProvider`'s binding closure), so flipping it from Stub to Razorpay (or back) takes
effect on the very next API call, immediately.

**Test Mode → Live Mode later, when ready:** simply overwrite the same three fields with the
`rzp_live_...` Key ID/Secret and a new webhook (Section 2.3, repeated for Live mode) — there is
no separate "Live" toggle beyond the Key ID's own prefix. Nothing else in the backend needs to
change.

**A safety note:** until real credentials are entered, `payment.gateway_provider` should stay
on `Stub` — switching it to `Razorpay` with blank credential fields means every purchase attempt
will fail with a real HTTP error calling Razorpay's Orders API (an empty Key ID/Secret is not a
valid Basic Auth pair), not silently fall back to Stub behavior.

---

## 4. The two safety properties that make this safe with real money

Two properties were deliberately designed in before any code was written, because a payment
gateway is exactly the kind of place where a subtle bug means either double-charging or
double-crediting a user:

1. **Idempotent, lock-guarded completion.** The app's own `verify()` call and Razorpay's webhook
   routinely arrive within milliseconds of each other for the same payment. Every completion
   path (`CoursePurchase::completeFromPayment()`, `SubscriptionPayment::completeFromPayment()`)
   wraps its work in `DB::transaction()` + `lockForUpdate()`, and only checks "is this already
   completed?" *after* acquiring the row lock — so whichever of the two callers gets there
   first wins, and the second one safely no-ops instead of granting access or crediting a
   wallet twice. A database-level unique index on `wallet_transactions(reference_type,
   reference_id)` is a second line of defense on top of that.
2. **Order-id ownership check before trusting a signature.** A Razorpay signature is
   cryptographically valid for whichever `(order_id, payment_id)` pair it was actually issued
   for — it says nothing about which of *this app's own* rows that order belongs to. Before
   `verify()` ever calls `verifyPaymentSignature()`, it first checks that the submitted
   `razorpay_order_id` matches the specific purchase/subscription row's own stored
   `gateway_order_id`. Without this check, a real, validly-signed cheap purchase could be
   replayed against a different, more expensive pending row's verify URL and be wrongly
   accepted.

You don't need to do anything to benefit from either of these — they're already in place and
covered by the concurrency/replay tests in Section 7.2 — but understanding *why* they exist is
what makes the test steps below make sense rather than feel arbitrary.

---

## 5. Course purchases — the flow in full

*(Full request/response contract: `PHASE2_COURSES_SECTION_GUIDE.md` Section 6,
`FLUTTER_APP_API_GUIDE.md` Sections 5.22–5.23. Summarized here for completeness.)*

1. App calls `POST /api/v1/courses/{id}/purchase` (no body) → backend creates a Razorpay Order
   for that course's exact price, stores the order id on a new (or reused, if one already
   exists and is still pending) `CoursePurchase` row, and returns `{purchase_id, order_id,
   amount, currency, key}`.
2. App opens Razorpay Checkout with `key`/`order_id`/`amount` (× 100 for paise)/`currency`.
3. User pays inside Razorpay's own UI.
4. App calls `POST /api/v1/course-purchases/{purchase_id}/verify` with the three fields
   Checkout's success callback returns (`razorpay_order_id`, `razorpay_payment_id`,
   `razorpay_signature`).
5. Backend checks the order id belongs to that exact purchase row, verifies the signature, and
   (inside the locked transaction) marks the purchase `completed` — the course is now
   accessible.
6. Independently, Razorpay's webhook also eventually fires `payment.captured` for the same
   payment, hits `/api/v1/webhooks/razorpay`, and runs the identical completion logic — a safe
   no-op if step 5 already ran, or the thing that actually completes the purchase if step 4/5
   never happened (app crash, no connectivity right after payment, etc.).

---

## 6. Paper Trading subscriptions — the flow in full

Identical shape to Section 5, just a different pair of endpoints and a different outcome on
completion:

1. `POST /api/v1/paper-trading/subscribe` → creates an order for the currently-configured
   subscription fee (`paper_trading_settings.subscription_amount` — never hardcoded, admin-set),
   returns `{payment_id, order_id, amount, currency, key}`.
2. App opens Razorpay Checkout, user pays.
3. `POST /api/v1/paper-trading/subscriptions/{payment_id}/verify` with the same three callback
   fields.
4. On success, the user's wallet is credited by `paper_trading_settings.wallet_credit_amount`
   (a value read from Settings, not the amount paid) and a new quarter window starts — or, if
   the wallet is already active and mid-quarter, the new quarter's length is added on top of the
   existing end date rather than resetting, so an early renewal never loses already-paid time.
5. The same shared webhook (`/api/v1/webhooks/razorpay`) is the fallback completion path here
   too, routed to the right row the same way (`gateway_order_id` lookup).

---

## 7. Testing that payments are actually working

Test in this order — each step builds confidence before moving to real money.

### 7.1 Test Mode, real Razorpay, fake cards (do this before touching Live keys)

With `payment.gateway_provider = razorpay` and **Test Mode** credentials (Section 2.1) entered
in Settings:

1. Trigger a purchase from the app (or via `curl`/Postman hitting `POST /courses/{id}/purchase`
   directly) and confirm you get back a real `order_id` starting with `order_...` and a `key`
   starting with `rzp_test_...` — if you instead get a `stub_order_...` id, the provider setting
   didn't actually save as `razorpay`, or a cached config is stale (`php artisan config:clear`
   on the server if so — Settings themselves aren't cached, but double-check).
2. Open Razorpay Checkout with that order (in the app, or Razorpay's own hosted checkout page
   for manual testing) and pay using one of Razorpay's published **test card numbers** — for
   example `4111 1111 1111 1111`, any future expiry date, any 3-digit CVV, and any OTP when
   prompted (Razorpay's test environment accepts a fixed dummy OTP, shown on-screen). Razorpay
   documents the full current list of test cards/UPI IDs/netbanking test credentials under
   **Settings → your dashboard's own Test Mode documentation** — always use whatever list is
   currently shown there rather than a hardcoded number from an older source, since Razorpay
   updates these periodically.
3. Confirm the checkout succeeds and your app's `verify()` call returns `200` with
   `has_access: true` (Courses) or the credited wallet balance (Paper Trading).
4. In the Razorpay dashboard (Test Mode), go to **Payments** — the payment you just made should
   appear there with status **Captured**. This confirms `payment_capture: 1` on order creation
   is working (a payment that stays "Authorized" instead of "Captured" would mean the webhook
   event never fires — see the code comment on `payment_capture` in
   `RazorpayPaymentGateway::createOrder()` if this happens).
5. Also try one of Razorpay's documented **failure-simulating** test cards, and confirm your
   app's `verify()` correctly reports a failed/`422` outcome and the purchase row stays
   `pending`, not `completed`.

### 7.2 The two safety-critical scenarios — worth testing deliberately, not just the happy path

1. **Webhook-only completion.** Complete a Test Mode payment, but have the app **not** call
   `verify()` at all (e.g. kill the app right after Checkout succeeds, before the verify request
   goes out). Confirm the purchase still ends up `completed` shortly after — this proves the
   webhook fallback (Section 1, bottom path) genuinely works, not just the client-driven path.
2. **Replay/ownership check.** Complete one real Test Mode purchase (course A), capture its
   exact `razorpay_order_id`/`razorpay_payment_id`/`razorpay_signature`, then submit that same
   triple to a **different** pending purchase's (course B's) verify URL. Confirm it's rejected
   (`"This payment does not belong to this purchase."`), not accepted — this is the ownership
   check from Section 4 actually doing its job, and is worth confirming explicitly rather than
   assuming it works because the code exists.

### 7.3 Testing the webhook locally, before a public domain exists

Razorpay can't reach `http://localhost` directly. If you need to test the webhook path before
deploying somewhere publicly reachable, use a tunneling tool (e.g. `ngrok http 8000`, or
Cloudflare Tunnel) to get a temporary public HTTPS URL that forwards to your local dev server,
and register *that* URL as the webhook endpoint in Razorpay's dashboard (Section 2.3) instead of
your eventual production domain. Swap it for the real domain once deployed — Razorpay lets you
edit a webhook's URL at any time without needing a new secret.

### 7.4 Before flipping to Live Mode

- Repeat 7.1's happy-path test at least once against a **real, small-value Live Mode** payment
  using your own real card/UPI — Test Mode success doesn't guarantee Live Mode is configured
  identically (a common mistake: pasting a Test Key ID next to a Live Key Secret, or forgetting
  to create a second, Live-mode webhook per Section 2.3 — Test and Live webhooks are entirely
  separate).
- Confirm the Live payment actually settles into your real Razorpay account balance (visible on
  the dashboard's **Settlements** page, on whatever schedule your account is configured for).
- Only after this should real users be allowed to hit the purchase flow with `payment.gateway_provider = razorpay` and Live keys in Settings.

---

## 8. Mobile app (Flutter) integration checklist

1. Add Razorpay's Flutter plugin (`razorpay_flutter` on pub.dev) to the app — this is the
   client-side Checkout SDK; it is unrelated to and doesn't need to match this backend's
   "no server-side SDK" choice, since the SDK requirement here is purely about how the
   *backend* talks to Razorpay's REST API, not what the app uses to render the payment sheet.
2. Never hardcode the Key ID in the app. Always use the `key` value returned by
   `POST /courses/{id}/purchase` or `POST /paper-trading/subscribe` for that specific checkout —
   this is what lets the backend switch between Test and Live keys (or even a future second
   gateway) with zero app update required.
3. On the SDK's payment-success callback, immediately call the matching `.../verify` endpoint
   with the three fields the callback provides — don't unlock any UI state client-side before
   that call returns `200` (see the note in `PHASE2_COURSES_SECTION_GUIDE.md` Section 6.2 on
   why a successful SDK callback alone isn't proof the payment is recorded).
4. On the SDK's payment-failure/cancellation callback, no backend call is needed — the
   `CoursePurchase`/`SubscriptionPayment` row simply stays `pending`, and calling `purchase()`/
   `subscribe()` again reuses that same pending row rather than creating a duplicate (Section 5,
   step 1's "reused" note).
5. Test against **Test Mode** keys throughout development — switch only the backend's Settings
   to Live keys when going to production; the app's own code never needs to know which mode is
   active, since it only ever reads whatever `key` the backend hands it per request.

---

## 9. Quick troubleshooting

| Symptom | Likely cause |
|---|---|
| `purchase()`/`subscribe()` returns a `stub_order_...` id | `payment.gateway_provider` is still `stub`, not `razorpay` — recheck Settings was actually saved |
| `purchase()` throws a 500 / "Failed to create Razorpay order" | Key ID/Key Secret are blank, wrong, or swapped between Test/Live — check `storage/logs/laravel.log` for the exact Razorpay error body, logged by `RazorpayPaymentGateway::createOrder()` |
| `verify()` always returns "signature invalid" | Key Secret in Settings doesn't match the Key ID's own pair (e.g. a Test Key ID next to a Live Key Secret) |
| Webhook never seems to fire | Webhook URL in Razorpay's dashboard doesn't match your real deployed domain, `payment.captured` isn't checked as an active event, or you're looking at the wrong mode's webhook list (Test vs Live are configured separately) |
| Payment succeeds in Razorpay's dashboard but stays "Authorized," never "Captured" | `payment_capture: 1` isn't being sent — confirm you're on the current `RazorpayPaymentGateway::createOrder()` code, this should already be set |
| A purchase is marked `completed` twice / a wallet is double-credited | Should not happen given the locking in Section 4 — if seen, it's worth investigating as a real bug, not something to work around |
