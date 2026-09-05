# Realtime Community Chat — App Developer Integration Guide

**Version: 21 Aug 2026.** Standalone, share-and-discard document —
everything in it also lives in `FLUTTER_APP_API_GUIDE.md` (Sections 5.28–5.30, 10, 11), pulled
together here in one place, in send order, so you don't need the whole backend doc set to wire
this feature up or update an existing integration.

## 0. If you've already integrated an earlier version of this feature, read this first

The chat room went through four stages. If your app code was written against an earlier stage,
here's exactly what changed and what to go fix:

| Stage | What was true | Still true now? |
|---|---|---|
| **1. Global room (18 Aug)** | Every logged-in user could view and send, no eligibility check. Realtime channel was `community-chat.global`, a **public** channel — no auth needed to subscribe. | ❌ No |
| **2. Send gated (19 Aug, morning)** | Sending could be blocked by an Admin-configured rule (Course purchase / Paper Trading subscription). Viewing and the realtime channel were still fully open. | ❌ No |
| **3. View + realtime gated (19 Aug, later)** | **Both viewing and sending** can be gated by the same rule. The realtime channel became **private**, one per user (`community-chat.user.{your_id}`), requiring the same `/broadcasting/auth` handshake Live Calls already needs. | ✅ Yes |
| **4. 403 now names the active rule (21 Aug — current)** | The `403` you get from a failed eligibility check now includes a `required` field telling you exactly which rule is active (`course`, `paper_trading`, `paper_trading_or_course`, or `course_and_paper_trading`) — see Section 3.1's table. Previously there was no way to know which one it was. | ✅ **Yes — this is current** |

**If your code still subscribes to a public `community-chat.global` channel, or assumes
`GET /chat/messages` can never fail with a `403`, it is now out of date.** Concretely, go check:
1. Your channel-subscribe call — change the channel name and make it a **private** subscription
   (see Section 4.2).
2. Your Pusher/Reverb client config — confirm it attaches your Sanctum bearer token as an
   `Authorization` header on its internal `/broadcasting/auth` requests (Section 4.1). If you
   already did this for Live Calls, it's the exact same mechanism — reuse that config.
3. Your `GET /chat/messages` error handling — add a `403` case (Section 3.1). Today this rule
   defaults to "open to everyone," so you may not have hit this yet in testing — that doesn't
   mean it's safe to skip.
4. Your `POST /chat/messages` error handling — you likely already added the send-side `403`
   from stage 2; confirm it's still there and still correct (Section 3.2, case A).
5. **New in stage 4** — if you built a locked-out screen that shows both "buy a course" and
   "subscribe to Paper Trading" as generic fallback options because the old `403` gave you
   nothing to pick from, you can now read `required` off that same `403` and show only the
   relevant one(s). Not required to fix — the old generic-message handling still works, since
   `required` is a new additional field, not a replacement of `message` — but it's now possible
   to do better.

If you're integrating this feature for the first time, ignore this section and start at Section 1.

---

## 1. Architecture summary

There is exactly **one** global chat room — no room id, no "join a room" step. Both **viewing**
and **sending** can independently be restricted by one Admin-configurable rule:

> A user must have an active Course purchase and/or an active Paper Trading subscription,
> depending on how the Admin has set it. It defaults to "any logged-in user," so out of the box
> the room behaves exactly like a fully open room — don't assume it's locked down unless a
> backend teammate tells you it's been configured otherwise for your environment.

When the rule *does* exclude a user, it's enforced in **three** places, consistently:
- `GET /chat/messages` refuses with a `403` (Section 3.1).
- `POST /chat/messages` refuses with a `403` (Section 3.2).
- The realtime channel is **private, per user** — an excluded user can technically subscribe to
  their own channel (identity is all that's checked at subscribe time), but the server simply
  never sends them anything on it (Section 4.2).

None of this is enforced client-side. You cannot "unlock" the room by skipping a check in your
own code — every one of these is a real server-side gate, and the point of this document is to
tell you what to expect from the server, not to give you something to bypass.

**What you need to build, concretely:**
1. A REST call on app start (and after every reconnect) to load recent history.
2. One WebSocket subscription (Pusher-protocol, via Laravel Reverb) to your own private channel,
   to receive new messages, hides, and unhides live.
3. A send action (REST).
4. A report/flag action (REST).
5. Error handling for: not eligible to view, not eligible to send, muted/banned, blocked
   content, and report-rejected. None of these are bugs — they're expected server decisions
   your UI should present cleanly (a message, not a crash or a silent no-op).

---

## 2. Authentication

Every endpoint below requires a valid Sanctum bearer token, same as the rest of this API:

```
Authorization: Bearer <token>
```

A missing/invalid/expired token gets a `401` with `{"message": "Unauthenticated."}` — same
shape as everywhere else in this API.

---

## 3. REST endpoints

### 3.1 `GET /api/v1/chat/messages` — load the room's history

Call this once on app start/resume (and once after any WebSocket reconnect) to populate the
feed. Don't poll it on a timer while the socket is healthy — that's what the socket is for.

**Response — 200**, cursor-paginated, **newest message first**, 50 per page:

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
  "meta": {
    "path": "https://tradefornation.tech/api/v1/chat/messages",
    "per_page": 50,
    "next_cursor": null,
    "prev_cursor": null
  }
}
```

This is **cursor**-paginated, not page-numbered — to load older history, pass
`meta.next_cursor` back as a `?cursor=` query parameter on a repeat request.
`next_cursor: null` means you've reached the oldest available message.

A message that's been hidden by an Admin is never included here — it's excluded at the
database query level, not filtered client-side, so you don't need to check for a hidden flag.

**Not eligible to view — `403`:**
```json
{ "message": "You do not currently meet the requirements to view this chat.", "required": "course" }
```
Returned instead of a `200` if the room's access rule (Section 1) currently excludes this user.
**If you get this response, stop here — don't attempt the realtime subscription either**
(Section 4): the same rule gates that too, so it would never receive anything. Show the user a
clear "you don't currently have access to this chat" state rather than an empty room or a
generic error screen — an empty room and "you're not allowed here" are different situations and
your UI should say which one this is.

**`required` (added 21 Aug 2026)** names exactly which rule is active, so you can show a
targeted call to action instead of a generic one:

| `required` value | What it means | Suggested UI |
|---|---|---|
| `course` | Needs an active **paid** course purchase (free/comped enrollments don't count) | Show only "Explore Courses" |
| `paper_trading` | Needs an active Paper Trading subscription | Show only "Subscribe to Paper Trading" |
| `paper_trading_or_course` | Needs **either** one | Show both buttons |
| `course_and_paper_trading` | Needs **both** | Show both, and say both are required, not either/or |

`required` will never be `"all"` in practice — that value means everyone qualifies, so it can
never be the reason for a `403`. Don't hardcode a switch over only these four strings as if the
set can never grow — treat an unrecognized value the same as a missing one: fall back to "show
both buttons," the same safe default you'd have used before this field existed.

### 3.2 `POST /api/v1/chat/messages` — send a message

**Body:**
```json
{ "message": "Anyone else watching the banking index?" }
```
`message` — required, string, max 1000 characters.

**Response — 200:** a single message object, same shape as one item from 3.1's `data` array
(this is the message you just sent, echoed back — **read it, don't assume it matches what you
sent**, see case D below).

**Four non-200 outcomes to handle, in the order the server checks them:**

**A. You don't currently meet the chat's send-access rule — `403`:**
```json
{ "message": "You do not currently meet the requirements to send messages in this chat.", "required": "course" }
```
Same access rule as Section 3.1's view-gate, checked again here independently (a user could in
principle be allowed to view but not send, or vice versa, depending on how the rule interacts
with their specific eligibility — always check both, don't assume one implies the other). This
is checked *before* everything else below, including the muted/banned check — a user who isn't
even eligible to send never reaches it. `required` (added 21 Aug 2026) names which specific
requirement is active — see Section 3.1's table above for the full breakdown.

**B. You're currently muted or banned — `403`:**
```json
{ "message": "You are muted in the chat until 2026-08-21T11:29:51+00:00." }
```
The wording distinguishes muted vs. banned, and says "... permanently." instead of a timestamp
for a permanent restriction. **Build your UI off the `403` status code, not by parsing this
text** — the exact wording isn't a stable contract. There's no separate structured field for
restriction type/expiry; if you need that, it doesn't exist yet.

**C. Your message matched an admin-blocked word — `422`:**
```json
{ "message": "Your message contains restricted content and cannot be sent." }
```
The message is **never saved and never broadcast** in this case — from the app's point of
view, nothing happened. Show this to the user as a rejection, not a validation error on a
specific field (there's no `errors` key — see Section 5 on why this `422` looks different from
a normal one).

**D. Your message matched an admin-*redacted* word — this is *not* an error.** You get a normal
`200`, but the word(s) you sent come back replaced with asterisks (matching the original
word's length) in the `message` field — and that's exactly what every other connected/eligible
user receives too. **There is no flag telling you this happened** — compare what you sent to
what came back in the response if you want to detect it and, say, show a "this was edited" note.

**Field validation failures (empty message, over 1000 chars) — `422`:**
```json
{ "message": "The given data was invalid.", "errors": { "message": ["The message field is required."] } }
```
This one *does* have the standard `errors` shape — see Section 5 for why it looks different
from case C above even though both are `422`.

### 3.3 `POST /api/v1/chat/messages/{id}/report` — report a message

**Body:**
```json
{ "reason": "Promotional spam" }
```
`reason` — required, string, max 500 characters.

**Response — 200:**
```json
{ "message": "Report submitted." }
```

**Three rejection cases, all `422`, all a plain `{"message": "..."}` body:**
- The message was sent by the shared "TFN" system account — `"This message cannot be reported."`
- The message is your own — `"You cannot report your own message."`
- You've already reported this exact message before — `"You have already reported this
  message."` (enforced server-side by a real database constraint — don't rely on your own UI
  to prevent a duplicate tap; the server rejects it either way, so it's safe to just let the
  request go and handle the `422` if it comes back).

There is no way to un-report, and no field telling you the report's review status afterward —
this endpoint is one-directional from the app's point of view. If a report results in the
message being hidden, you find out the same way you always would: it disappears from
`GET /chat/messages`, and if you were connected live, you get a `.chat.message.hidden` event
(Section 4.3).

---

## 4. Realtime delivery (Laravel Reverb, Pusher-protocol-compatible)

### 4.1 Connection

Same Reverb server/connection as any other realtime feature in this app (Live Calls, etc.) —
one WebSocket connection handles every channel you subscribe to; you don't open a second socket
just for chat. Ask the backend team to reconfirm the current `key`/`host`/`port`/`scheme`
before each build, since these are per-environment and can rotate — as of 18 Aug 2026,
production connects over `wss://` on port 443 at the app's own domain.

**A `/broadcasting/auth` call is required for this channel** — it is a private channel (see
Section 4.2), not a public one. Every private-channel subscription makes your client library
call `POST /broadcasting/auth` with `channel_name`/`socket_id` in the body. That request needs
your normal `Authorization: Bearer <token>` header attached — most Pusher-protocol client
libraries expose an `authEndpoint` + `auth.headers` (or equivalent) option for exactly this. If
that header is missing or the token is invalid/expired, the auth call fails and your
subscription silently never receives anything — **check this first** if messages aren't
arriving; it will not show up as an obvious connection error. If you already built this for Live
Calls' own private channel, it's the identical mechanism — reuse the same config/interceptor.

### 4.2 Subscribe

**Channel name:** `private-community-chat.user.{your_user_id}` — a **private** channel (your
client library adds the `private-` prefix automatically when you request a "private"
subscription; you don't type that prefix yourself), using your own numeric user id from
`GET /user` (see `FLUTTER_APP_API_GUIDE.md` Section 5.6). Subscribing to any other user's
channel fails (`403`) even with your own perfectly valid token — the server only checks that the
channel's `{userId}` matches your token's actual owner.

**Important distinction — subscribing successfully is not the same as being eligible.** The
subscribe-auth check above is identity-only (`is this genuinely you`). Whether you actually
*receive* anything on that channel is decided completely separately, server-side, at the moment
each message/hide/unhide happens — by whether you currently meet the access rule (Section 1). A
user excluded by the access rule can subscribe to their own channel just fine and will then
simply never receive an event, silently, with no error. Combine this with Section 3.1's `403` to
know whether "nothing is arriving" means "you're excluded" or "the room is just quiet."

### 4.3 Events to listen for

**`.chat.message.sent`** (note the leading dot — most Pusher-protocol client libraries need it
for a custom event name) — fires every time anyone sends a message, to every currently-eligible
user's channel.

Payload — identical shape to one item from `GET /chat/messages`:
```json
{
  "id": 42,
  "user_id": 8,
  "username": "Pratap21",
  "message": "Anyone else watching the banking index?",
  "created_at": "2026-08-18T09:06:31+00:00"
}
```
Prepend it to your local list (it's the newest message). This is deliberately the same shape as
a REST-fetched item, so you can reuse one parsing model for both — only "where does this go in
my list" (prepend vs. append) differs.

**`.chat.message.hidden`** — fires the instant an Admin hides a message. Payload is
deliberately minimal:
```json
{ "id": 42 }
```
Remove (or grey out) the message with this `id` from your local list. There's no reason field —
whether it was a banned word, a report, or just an Admin's judgment call is never exposed to
the app.

**`.chat.message.unhidden`** — fires if an Admin reverses a hide. Payload is the **full**
message shape (not just an id), because the backend can't know whether your app removed the
message entirely (needing the content back) or only greyed it out (needing just the id):
```json
{
  "id": 42,
  "user_id": 8,
  "username": "Pratap21",
  "message": "Anyone else watching the banking index?",
  "created_at": "2026-08-18T09:06:31+00:00"
}
```
Treat this exactly like a fresh `.chat.message.sent` for that id — insert/restore it at the
right position in your local list.

### 4.4 Recommended flow, start to finish

1. On login/app start: call `GET /chat/messages` (3.1). If it returns `403`, **stop here** —
   show the "not currently eligible" state and don't attempt step 2 at all.
2. Otherwise, open (or reuse) the Reverb connection and subscribe to your own private
   `community-chat.user.{your_user_id}` channel, with the `/broadcasting/auth` header setup from
   4.1.
3. On `.chat.message.sent`: prepend to your local list.
4. On `.chat.message.hidden` / `.chat.message.unhidden`: update that one message in place —
   don't re-fetch the whole list for these.
5. On reconnect after any disconnection: re-fetch `GET /chat/messages` once before resuming the
   listener — the socket has no "replay what I missed" feature, so a gap in connectivity means a
   gap in history unless you re-sync via the REST call. If the re-fetch now comes back `403`
   when it didn't before (or vice versa), the user's eligibility changed while disconnected —
   update your UI state accordingly rather than assuming it's still whatever it was.
6. If the socket never connects at all: not fatal. `GET /chat/messages` always works
   independently — worth having a polling fallback if the socket is down for a while, though
   this hasn't been built into the app yet as of this writing.

---

## 5. One subtlety worth understanding before you write error-handling code

Most `422` responses in this API follow the shape `{"message": "The given data was invalid.",
"errors": {"field": ["..."]}}` — a real field-validation failure.

**The exceptions in this feature are the "block word" rejection (3.2.C) and the three report
rejections (3.3)** — those are business-rule checks the backend does *inside* the controller,
not field validation, so they come back as a **plain** `{"message": "..."}` with **no `errors`
key**, even though the status code is still `422`. (The view/send-access-rule cases (3.1, 3.2.A)
and the muted/banned case (3.2.B) are all `403`, not `422`, so they were never a candidate for
the `errors`-key shape in the first place — this section only concerns the `422` responses.)

Practical takeaway: **don't assume every `422` has an `errors` map** — check for its presence
before trying to read a specific field's error list, or you'll get a null/missing-key error in
your own code on these particular responses.

---

## 6. Quick reference — every response shape in this feature

| Action | Status | Body |
|---|---|---|
| Load history — success | 200 | `{"data": [...], "links": {...}, "meta": {...}}` |
| Load history — not eligible to view | 403 | `{"message": "You do not currently meet the requirements to view this chat."}` |
| Send — success | 200 | single message object (word(s) may be `*`-redacted) |
| Send — not eligible per access rule | 403 | `{"message": "You do not currently meet the requirements to send messages in this chat."}` |
| Send — muted/banned | 403 | `{"message": "You are muted/banned in the chat ..."}` |
| Send — blocked word | 422 | `{"message": "Your message contains restricted content and cannot be sent."}` |
| Send — bad field | 422 | `{"message": "The given data was invalid.", "errors": {...}}` |
| Report — success | 200 | `{"message": "Report submitted."}` |
| Report — system account / own message / duplicate | 422 | `{"message": "..."}` (one of three fixed strings) |
| No/bad token (any endpoint) | 401 | `{"message": "Unauthenticated."}` |
| Subscribe to someone else's private channel | 403 | (channel-auth failure, no JSON body — your client library surfaces this as a subscription error, not an HTTP response) |
| `.chat.message.sent` (realtime) | — | full message object |
| `.chat.message.hidden` (realtime) | — | `{"id": ...}` only |
| `.chat.message.unhidden` (realtime) | — | full message object |
