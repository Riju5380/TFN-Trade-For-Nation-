# TFN — Admin CRM Panel Notes (reference / handoff only)

> **This panel is CONFIRMED OUT OF SCOPE for this Flutter app.** It is a
> separate back-office system, built by a different developer. Nothing in
> this file gets built here. It exists purely so the app team understands
> what admin-side actions/state the Laravel backend needs to support, since
> those admin actions determine what data this Flutter app receives (e.g.
> certificate approval status, chat block/unban state, course approval
> flags). See `REQUIREMENTS.md` section 11 and `CLAUDE.md`'s pillar list for
> where this fits in the overall project.

Source: the client's project-plan spreadsheet ("TFN Project Details - Updated
new.xlsx"), "CRM Admin" rows for each module. **That spreadsheet is no longer
valid (2026-11-20)**, so re-confirm anything here with the client.

---

## 1. Authentication
- Admin logs into the admin panel
- Admin can update their own admin-panel password
- Admin can create new admin accounts

## 2. Courses
- Admin creates courses: video, text, document modules, and exams
- Admin approves certificates after a user completes a course (and can
  customize the certificate template) — the app only ever shows a
  certificate once this approval has happened, see `REQUIREMENTS.md` §6
- Payment gateway integration for real-money course purchases is
  admin-configured/monitored on the backend side

## 3. News
- News arrives from a news API feed; admin reviews and approves which
  items get shown in the app
- Admin can also author news directly (video/image/text)
- The app itself doesn't distinguish API-sourced vs admin-authored news —
  it just displays whatever's been approved/published (see
  `REQUIREMENTS.md` §7)

## 4. Community Chat
- Admin has a live dashboard view of the global chat feed
- Admin can delete any message
- Admin can block/unblock a specific user's access to the chat
- Access to the chat itself is gated server-side to users who've purchased
  a course — the app just reflects whatever access state the backend
  reports (see `REQUIREMENTS.md` §3)

## 5. Paper Trading (+ IPOs)
- Admin-side/engine responsibilities (not admin UI exactly, but
  backend/business logic the client's plan describes as part of this
  module): verifying sufficient virtual balance before a buy executes,
  running the trading engine that watches for limit/stop trigger prices,
  verifying holding + holding-period before a sell, calculating P&L and
  updating balance/orders/portfolio accordingly
- This logic is described in full app-facing detail in `REQUIREMENTS.md`
  §2 ("Confirmed order flow logic") and `PAPER_TRADING_FEATURES.md` §2 —
  captured here only because the client's plan surfaced it under the
  "CRM Admin" column, not because there's a distinct admin UI need beyond
  monitoring
- IPOs are in scope as a Market segment (see `REQUIREMENTS.md` §2a)

## 6. Live Calls
- Admin dashboard lets admin post messages to the Live Calls feed — a short
  header (title) plus a small description each time (previously scoped as
  admin-managed phone-number categories with a "Call" button; the client
  changed the plan, so the phone-dial approach is no longer part of this
  feature)
- Each message shows the time it was published, in newest-first order
- Admin controls the access condition: available to users with an active
  course purchase, or who've recharged their virtual wallet (exact
  threshold still unclear — flagged as an open question in
  `REQUIREMENTS.md` §5a / Open Questions #5)

---

## Why this file exists
Even though none of the above is built in this Flutter repo, several app
screens only make sense in light of admin actions happening elsewhere —
e.g. a certificate not appearing until admin approval, a chat user seeing a
"blocked" state, or Live Calls categories changing without an app update.
Keeping these notes together means the backend dev handoff
(`PAPER_TRADING_FEATURES.md` for trading, this file for everything else)
covers the full admin-side contract the Laravel API needs to expose.
