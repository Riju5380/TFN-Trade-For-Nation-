# Community Chat — Complete Guide (API contract + app implementation)

> One file for everything Community Chat. **Part A** is the backend contract (endpoints,
> realtime channel/events, migration history) as delivered by the backend team — also mirrored
> in `FLUTTER_APP_API_GUIDE.md` §5.28–5.30, §10, §11. **Part B** is how the Flutter app
> actually implements it.

---

# Part A — Backend API contract

_Originally: Realtime Community Chat — App Developer Integration Guide_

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

---

# Part B — App-side implementation

> Section numbers in Part B are prefixed `B` (e.g. §B6); plain section numbers (e.g. §6.2a) refer to Part A.

## B1. What Community Chat is, from the app's side

A single global chat room every eligible logged-in user shares — no rooms, no
groups, no invite flow. A user reads it once via a REST fetch on app start,
then gets everything sent afterward over a WebSocket. **Both reading and
writing are gated by the same Admin-configurable access rule** (an active
Course purchase and/or Paper Trading subscription, defaulting to "any
logged-in user") — this is the one fact that shapes almost every design
decision below, since it means a `403` can come back from the very first
call the app makes, before there's anything to render at all.

This is the app's **second realtime feature**, after Live Calls, and reuses
that feature's infrastructure (`core/realtime/`) and repository/provider
shape almost exactly — see §B5 and `ARCHITECTURE.md`'s Community Chat notes.

## B2. Feature history — why the old files are gone

Community Chat went through two very different designs before this build:

1. **Private, invite-based groups** (original client ask) — never built past
   a nav placeholder.
2. **A single global room, Phase 1 dummy** (31 Jul 2026) — `ChatAccess` enum
   (`locked`/`blocked`/`active`), a `ChatMessagesNotifier` seeded from
   `mock_data/chat_messages.dart`, and a course-purchase-only `UnlockPrompt`.
   The screen later regressed to hardcoding `ChatAccess.locked`, making its
   own `_BlockedState`/`_ActiveFeed` unreachable — see `PROGRESS.md`'s
   31 Jul 2026 entries.
3. **Real backend contract, admin-configurable access rule** (18–20 Aug
   2026, current) — the backend delivered a full contract in three same-day
   revisions (Part A §0 documents the three stages),
   landing on: viewing and sending share one access rule, moderation is
   mute/ban + hide/unhide + reports + word lists, and delivery is a private
   per-user Reverb channel (not the initially-delivered public one).

This rebuild replaced the Phase 1 files' *contents* in place rather than
deleting and starting fresh, since the folder/file layout ARCHITECTURE.md
already documented turned out to be the right shape — only `unlock_prompt.dart`
was deleted outright (replaced by `chat_access_denied_view.dart`, since
"unlock via course purchase" no longer matches the real, more general rule):

- `lib/features/community_chat/widgets/unlock_prompt.dart` — deleted
- `lib/mock_data/chat_messages.dart` — deleted (4 hardcoded dummy messages
  with `timestamp` relative to `DateTime.now()` — pure Phase 1 placeholder
  data, per `CLAUDE.md`'s mock-data rule)

See `REQUIREMENTS.md` §3 for the full client-facing history and
`PROGRESS.md`'s 2026-08-20 entries for the dated changelog.

## B3. Data model

`lib/features/community_chat/models/chat_message_model.dart` defines:

- **`ChatMessage`** (`id`, `userId`, `username`, `message`, `createdAt`) —
  the single parsing model for the REST backlog, the send response, and
  the `.chat.message.sent`/`.chat.message.unhidden` realtime payloads, since
  all four are an identical JSON shape (Part A §3.1).
- **`ChatBacklogPage`** (`messages`, `nextCursor`) — one page of
  `GET /chat/messages`'s cursor-paginated response; `nextCursor: null` means
  there's nothing older left to load.
- **`ChatRealtimeEvent`**, a **sealed class** with three variants —
  `ChatMessageSent`, `ChatMessageHidden`, `ChatMessageUnhidden`. This is the
  app's first use of a Dart 3 sealed class; it was the natural fit here
  because the three realtime events have genuinely different payload shapes
  (a full message vs. just an id) and the provider needs to switch on them
  exhaustively (§B6) — a shared class with nullable fields and a `type` enum
  would've meant nothing enforced that shape at compile time.

A few app-side choices worth knowing:

- **`ChatMessage` has no `isHidden`/`isRedacted` flag**, because the backend
  doesn't send one either — a hidden message is excluded from every
  response rather than flagged, and a redacted word is silently replaced
  with asterisks in `message` with no signal that it happened
  (Part A §3.2 case D). There is nothing to detect
  here without diffing against what the user actually typed, which this
  build doesn't attempt — it wasn't asked for.
- **No "TFN system account" field.** A report can be rejected because the
  target message was sent by the shared system account, but there's no
  client-visible flag for this — the app finds out the same way as any
  other report rejection, from the `422`'s message text (Part A §3.3).

## B4. Repository layer

`lib/features/community_chat/repository/community_chat_repository.dart`
defines the abstract `CommunityChatRepository`:

- `fetchBacklog({token, cursor})` → `GET /chat/messages`, parsing into a
  `ChatBacklogPage`. Omit `cursor` for the first page; pass a previous
  page's `nextCursor` to load older history.
- `sendMessage(message, {token})` → `POST /chat/messages`, returning the
  echoed (possibly redacted) `ChatMessage`.
- `reportMessage(messageId, reason, {token})` → `POST /chat/messages/{id}/report`.
- `listenForEvents({userId, token})` → a single merged `Stream<ChatRealtimeEvent>`
  covering all three realtime events (internally, three separate
  `ReverbSocketService.listenToPrivateChannel` subscriptions — one per event
  name — fanned into one `StreamController`, since the same private channel
  carries all three event types).
- `connectionStatus` → forwards `ReverbSocketService.connectionStatus`,
  same as Live Calls, to drive the polling fallback (§B6).

**This repository also normalizes three backend quirks that have no
structured error code**, so the provider never has to text-match a server
message itself:

- `ChatAccessDeniedException` — thrown whenever a `403`'s message starts
  with "You do not currently meet the requirements..." (the fixed access-
  rule text, identical on both `fetchBacklog` and `sendMessage`). Carries an
  optional `ChatAccessRequirement? requirement`, parsed from the `403`'s
  `required` field (added 21 Aug 2026 — `course`, `paperTrading`,
  `paperTradingOrCourse`, or `courseAndPaperTrading`); a missing or
  unrecognized value parses to `null` rather than throwing, per the API
  guide's own instruction to degrade to the old "show both buttons"
  behavior, not crash.
- `ChatRestrictedException(message)` — thrown for any *other* `403` on
  `sendMessage` (i.e. muted/banned), carrying the server's verbatim message
  rather than trying to parse the mute-vs-ban / expiry-vs-permanent
  distinction out of it, per the API guide's own "don't parse this" advice.
- `ChatBlockedContentException(message)` — thrown for a `422` with no
  `errors` key on `sendMessage` (the "restricted content" rejection);
  a normal field-validation `422` (with an `errors` key) passes through
  unchanged as a plain `ApiException`.

`ApiCommunityChatRepository` is the real implementation, wired to
`ApiClient` and the **same** `ReverbSocketService` instance Live Calls
already uses — `reverbSocketServiceProvider` is one shared socket
connection for the whole app, not one per feature.
`communityChatRepositoryProvider` exposes it; widget/unit tests override it
with `FakeCommunityChatRepository` (§B10 below).

## B5. Realtime infra — reused verbatim from Live Calls

Nothing in `lib/core/realtime/` changed for this feature — `reverb_config.dart`
and `reverb_socket_service.dart` were built generic on purpose (Live Calls'
own doc, `LIVE_CALLS_GUIDE.md` §B5, already said as much), and Community
Chat's private-per-user-channel shape turned out to need exactly the same
`listenToPrivateChannel`/`connectionStatus` interface, no extension required.
The one thing genuinely new here: Part A's delivered
channel is `community-chat.user.{id}` rather than `live-calls.user.{id}` —
just a different channel-name string built the same way, subscribed to via
the same infra.

## B6. Provider / state

`lib/features/community_chat/providers/community_chat_provider.dart` —
`CommunityChatNotifier extends StateNotifier<CommunityChatState>`, exposed
as `communityChatProvider`.

`CommunityChatState` holds: `messages` (newest first), `isLoading`,
`isLoadingOlder`, `nextCursor`, `loadError`, `eligibility`
(`unknown`/`eligible`/`notEligible`), `accessRequirement`
(`ChatAccessRequirement?`, set alongside `eligibility` flipping to
`notEligible`, added 21 Aug 2026), `isSending`, `sendError` (transient),
`isRestricted` + `restrictionMessage` (sticky for the session).

Lifecycle:

1. On construction, `_loadAndConnect()` reads `authProvider` for the token
   and user id (bails out silently if either is missing, same reasoning as
   Live Calls).
2. `_fetchFirstPage(token)` calls the repository, and is the one place that
   handles a `ChatAccessDeniedException`: on that specific exception,
   `eligibility` flips to `notEligible` and **the realtime subscription is
   never attempted** — per the API guide's explicit "stop here" instruction,
   there is no point subscribing to a channel that will never receive
   anything.
3. If the first page succeeds, `_subscribeRealtime(userId, token)` opens the
   merged event stream and switches on the sealed `ChatRealtimeEvent`:
   a `.sent` event is **prepended, de-duped by id** (the sender's own
   message already got added from `sendMessage`'s REST response, and then
   echoes back a second time over the socket — dropping the duplicate by id
   is simpler and more robust than trying to suppress the echo at the
   subscribe layer); a `.hidden` event removes the message by id; a
   `.unhidden` event re-inserts it at the correct sorted position.
4. The same method also subscribes to `connectionStatus` for the polling
   fallback — identical `Timer.periodic(60s)` shape to Live Calls. The
   "one final fetch on reconnect" this triggers doubles as the API guide's
   required eligibility recheck: if that fetch now throws
   `ChatAccessDeniedException` (the rule changed while disconnected), step 2
   already handles flipping to `notEligible` and cancelling everything.
5. `sendMessage(text)` returns a `bool` rather than throwing outward — `true`
   tells the input bar to clear itself, `false` tells it to keep the typed
   text so the user can edit and retry. A `ChatAccessDeniedException` here
   is treated exactly like case 2 (flip the whole screen, not just the
   input); a `ChatRestrictedException` sets the sticky `isRestricted` +
   `restrictionMessage`; a `ChatBlockedContentException` or a plain
   field-validation `ApiException` sets the transient `sendError`.
6. `reportMessage(id, reason)` is a thin pass-through that **rethrows** on
   failure rather than touching `CommunityChatState` — the report sheet
   (§B7) catches it directly for its own `SnackBar`, since a report is a
   one-off dialog action, not something the whole screen needs to react to.
7. `loadOlder()` fetches the next page (if `nextCursor` isn't `null`) and
   appends it, de-duped by id, to the end of `messages`.
8. `dispose()` cancels the event subscription, the connection-status
   subscription, and any active poll timer.

**Why `isRestricted` never auto-clears:** there's no client-side way to know
when a mute expires or whether a ban was lifted — the only signal is trying
to send again and seeing whether it still fails. Per Srijit's explicit
call, the input stays disabled for the rest of the app session once a
restriction is seen, rather than guessing at a retry policy.

## B7. Screen & widgets

`lib/features/community_chat/screens/chat_feed_screen.dart` — `ChatFeedScreen`
is a `ConsumerWidget` that picks one of four states in priority order:
loading spinner → `ChatAccessDeniedView` (§`eligibility == notEligible`) →
`AppInlineMessage` with retry (a load error with no messages yet) → the
active feed.

The active feed (`_ActiveFeed`, a `ConsumerStatefulWidget` so it can own a
`ScrollController`) renders `messages` in a `ListView.builder(reverse: true)`
— the standard Flutter chat trick: since the data is already newest-first,
reversing the list visually puts the newest message at the bottom without
ever needing to invert the data itself. Scrolling toward
`maxScrollExtent` (visually, toward the top — where the oldest loaded
message sits) triggers `loadOlder()`.

Widgets:

- **`ChatAccessDeniedView`** (replaces `UnlockPrompt`) — takes an optional
  `requirement` and renders a targeted message + only the relevant unlock
  button(s) (added 21 Aug 2026, see §B8): just `Explore Courses` for
  `course`, just `Paper Trading` for `paperTrading`, both for
  `paperTradingOrCourse`/`courseAndPaperTrading`/`null` (the last being the
  original "we don't know" fallback, kept for a missing/unrecognized
  `required` value).
- **`MessageBubble`** — `isMe` is now a real `message.userId == currentUserId`
  comparison (previously a fragile `senderName == 'You'` string check).
  Long-pressing any message that isn't the current user's own opens
  `ReportMessageSheet` via `showModalBottomSheet`.
- **`ReportMessageSheet`** — new. A reason field (500-char limit) + submit
  button, calling `reportMessage` and showing a `SnackBar` either way.
- **`MessageInputBar`** — `onSend` is now `Future<bool> Function(String)`
  instead of a fire-and-forget `ValueChanged<String>`; the bar awaits it and
  only clears the field on `true`. Also gained `enabled`/`disabledMessage`
  (the sticky restriction banner) and `errorText` (the transient one).

## B8. Access-denied UX

**Updated 21 Aug 2026 — the access-denied view is now dynamic.** The `403`'s
`required` field names exactly which rule the Admin currently has active
(`course`, `paper_trading`, `paper_trading_or_course`, or
`course_and_paper_trading` — Part A §3.1's table), so
`ChatAccessDeniedView` shows a message tailored to that value and only the
button(s) that would actually help:

| `requirement` | Message | Buttons shown |
|---|---|---|
| `course` | "You need an active course purchase..." | Explore Courses only |
| `paperTrading` | "You need an active Paper Trading subscription..." | Paper Trading only |
| `paperTradingOrCourse` | "You need either..." | Both |
| `courseAndPaperTrading` | "You need both... AND..." | Both |
| `null` (missing/unrecognized) | The original generic "you don't currently have access..." message | Both |

Before this field existed, the view had no way to know which specific
requirement (course purchase vs. Paper Trading subscription) was missing,
so it always offered both paths rather than picking one and being wrong
half the time — that behavior is kept as the `null` fallback, both for an
older backend that doesn't send `required` yet and for any future value
this set might grow to (per the API guide's own "don't hardcode assuming
the set can't grow" instruction). This is still a deliberate departure from
the very first `UnlockPrompt`, which only ever pointed at Courses.

## B9. Report flow

Reporting is long-press-to-open rather than an always-visible icon per
bubble, to avoid cluttering every single message with a control most users
will never tap. It's only offered on messages that aren't the current
user's own — the backend would reject a self-report with a `422` anyway,
but there's no reason to invite the tap. There's no attempt to pre-detect
the "system TFN account" rejection case either, for the same reason noted in
§B3 — the app finds out from the `422` response like any other rejection.

## B10. Testing

- **`test/community_chat_ui_test.dart`** — split into two groups, mirroring
  `news_ui_test.dart`'s pattern:
  - **`CommunityChatNotifier`** (`ProviderContainer`-based, no widget tree):
    happy-path first-page load + realtime subscribe; a `403` on the first
    page sets `notEligible` and never subscribes; `loadOlder` pagination;
    `sendMessage` success/restricted/blocked-content outcomes; hidden/
    unhidden event handling; `reportMessage` rethrowing on failure. These
    don't need a widget tree, so they're plain `test()`s against a
    container, same as `NewsFeedNotifier`'s tests.
  - **`ChatFeedScreen`** (pumps the full `TfnApp`, navigates via the bottom
    nav's "Chat" destination): backlog rendering; the access-denied view +
    its Paper Trading button navigating to `/wallet`; sending a message;
    a mute/ban rejection disabling the input; a blocked-word rejection
    keeping the typed text editable; realtime sent/hidden/unhidden events
    reflected live; the report sheet end-to-end; the polling fallback
    while disconnected (same `tester.pump(Duration(seconds: 60))` — not
    `pumpAndSettle()` — pattern as Live Calls' test, since a live
    `Timer.periodic` never lets the tree settle).
- **`test/helpers/fake_community_chat.dart`** — `testChatMessages`/
  `testOlderChatMessages` fixtures, `FakeCommunityChatRepository` (settable
  `fetchBacklogError`/`sendMessageError`/`reportMessageError`, a
  cursor-aware `fetchBacklog` fake, `emitEvent()`/`setConnected()` to drive
  the realtime/connection streams), and `communityChatOverrides()`.
- **Every other widget test that pumps the full `TfnApp` while logged in
  now needs `communityChatOverrides()` too** — not just tests that actually
  visit the Chat tab. The shell's `StatefulShellRoute.indexedStack` mounts
  every tab's screen (and therefore `communityChatProvider`) as soon as the
  shell itself mounts, exactly like it already does for `liveCallsProvider`
  — so without the override, those tests would have tried to hit the real
  network/socket. Updated: `auth_ui_test.dart`, `courses_ui_test.dart`,
  `home_ui_test.dart`, `live_calls_ui_test.dart`, `market_ui_test.dart`,
  `news_ui_test.dart`, `shell_navigation_test.dart`, `widget_test.dart`.
  `certifications_ui_test.dart` and `profile_ui_test.dart` were left alone
  since they pump an isolated screen, never the shell.
  `home_ui_test.dart`'s Community Chat navigation assertion also needed
  updating — it previously checked for the now-deleted "Community Chat is a
  course perk" text, which no longer appears since the fake repository's
  default happy path is eligible.

## B11. Known gaps / follow-ups

- **No cursor caching beyond the currently-loaded pages.** `loadOlder()`
  always fetches from the repository; there's no local cache of skipped-
  past cursors, so scrolling back down and up again just re-renders
  already-fetched `ChatMessage`s from `messages`, not a re-fetch — this is
  fine as built, just noting there's no separate cache layer to reason
  about.
- **Production Reverb connection values** — same gap as Live Calls
  (`LIVE_CALLS_GUIDE.md` §B11): every real build must pass the
  `--dart-define` overrides, or it'll try to reach `localhost` from a
  physical device. Since Community Chat reuses the exact same
  `reverbSocketServiceProvider`, there's nothing extra to configure here —
  fixing that gap for Live Calls fixes it for Community Chat too.
- **No polling fallback for the realtime failing to connect at all on
  first load** beyond what the 60s poll timer already covers once
  `connectionStatus` reports `false` — if the socket never even attempts a
  first connection (e.g. `pusher_client_socket` fails silently), the app
  currently has no independent "give up and poll anyway" timeout distinct
  from the connection-status-driven one. Not observed as an issue, just
  worth knowing the polling fallback is entirely downstream of
  `connectionStatus` actually firing `false`.
- This entire rebuild (model, repository, provider, screen/widget changes,
  new tests, doc updates) is **uncommitted** in git as of this writing —
  confirm it's been committed before treating it as landed.

## B12. Where to look next

| Need to know... | Read this |
|---|---|
| Backend contract — fields, endpoints, channel/event names, the 3-stage migration history | Part A of this file |
| Client-facing feature history / current scope | `REQUIREMENTS.md` §3 |
| Dated changelog of what shipped when | `PROGRESS.md` |
| Overall repo folder structure and why | `ARCHITECTURE.md` |
| The reference pattern this feature mirrors | `LIVE_CALLS_GUIDE.md` Part B |
