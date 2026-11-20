# Community Chat — App-Side Implementation Guide

> **Audience:** anyone working on the Flutter app who needs to understand what was
> actually built for Community Chat and how the pieces fit together — not the backend
> contract. For request/response shapes, auth, channel/event names, and the full
> quick-reference table, see **`COMMUNITY_CHAT_API_GUIDE.md`** — this document doesn't
> repeat any of that, only references it by section number (e.g. "§4.2").
>
> **Snapshot as of 20 Aug 2026.** This work exists as uncommitted changes in the
> working tree at time of writing — see `git status`.

---

## 1. What Community Chat is, from the app's side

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
shape almost exactly — see §5 and `ARCHITECTURE.md`'s Community Chat notes.

## 2. Feature history — why the old files are gone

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
   revisions (`COMMUNITY_CHAT_API_GUIDE.md` §0 documents the three stages),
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
  data, per `CONVENTIONS.md`'s mock-data rule)

See `REQUIREMENTS.md` §3 for the full client-facing history and
`PROGRESS.md`'s 2026-08-20 entries for the dated changelog.

## 3. Data model

`lib/features/community_chat/models/chat_message_model.dart` defines:

- **`ChatMessage`** (`id`, `userId`, `username`, `message`, `createdAt`) —
  the single parsing model for the REST backlog, the send response, and
  the `.chat.message.sent`/`.chat.message.unhidden` realtime payloads, since
  all four are an identical JSON shape (`COMMUNITY_CHAT_API_GUIDE.md` §3.1).
- **`ChatBacklogPage`** (`messages`, `nextCursor`) — one page of
  `GET /chat/messages`'s cursor-paginated response; `nextCursor: null` means
  there's nothing older left to load.
- **`ChatRealtimeEvent`**, a **sealed class** with three variants —
  `ChatMessageSent`, `ChatMessageHidden`, `ChatMessageUnhidden`. This is the
  app's first use of a Dart 3 sealed class; it was the natural fit here
  because the three realtime events have genuinely different payload shapes
  (a full message vs. just an id) and the provider needs to switch on them
  exhaustively (§6) — a shared class with nullable fields and a `type` enum
  would've meant nothing enforced that shape at compile time.

A few app-side choices worth knowing:

- **`ChatMessage` has no `isHidden`/`isRedacted` flag**, because the backend
  doesn't send one either — a hidden message is excluded from every
  response rather than flagged, and a redacted word is silently replaced
  with asterisks in `message` with no signal that it happened
  (`COMMUNITY_CHAT_API_GUIDE.md` §3.2 case D). There is nothing to detect
  here without diffing against what the user actually typed, which this
  build doesn't attempt — it wasn't asked for.
- **No "TFN system account" field.** A report can be rejected because the
  target message was sent by the shared system account, but there's no
  client-visible flag for this — the app finds out the same way as any
  other report rejection, from the `422`'s message text (§3.3).

## 4. Repository layer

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
  same as Live Calls, to drive the polling fallback (§6).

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
with `FakeCommunityChatRepository` (§10 below).

## 5. Realtime infra — reused verbatim from Live Calls

Nothing in `lib/core/realtime/` changed for this feature — `reverb_config.dart`
and `reverb_socket_service.dart` were built generic on purpose (Live Calls'
own doc, `LIVE_CALLS_APP_GUIDE.md` §5, already said as much), and Community
Chat's private-per-user-channel shape turned out to need exactly the same
`listenToPrivateChannel`/`connectionStatus` interface, no extension required.
The one thing genuinely new here: `COMMUNITY_CHAT_API_GUIDE.md`'s delivered
channel is `community-chat.user.{id}` rather than `live-calls.user.{id}` —
just a different channel-name string built the same way, subscribed to via
the same infra.

## 6. Provider / state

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
   (§7) catches it directly for its own `SnackBar`, since a report is a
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

## 7. Screen & widgets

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
  button(s) (added 21 Aug 2026, see §8): just `Explore Courses` for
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

## 8. Access-denied UX

**Updated 21 Aug 2026 — the access-denied view is now dynamic.** The `403`'s
`required` field names exactly which rule the Admin currently has active
(`course`, `paper_trading`, `paper_trading_or_course`, or
`course_and_paper_trading` — `COMMUNITY_CHAT_API_GUIDE.md` §3.1's table), so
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

## 9. Report flow

Reporting is long-press-to-open rather than an always-visible icon per
bubble, to avoid cluttering every single message with a control most users
will never tap. It's only offered on messages that aren't the current
user's own — the backend would reject a self-report with a `422` anyway,
but there's no reason to invite the tap. There's no attempt to pre-detect
the "system TFN account" rejection case either, for the same reason noted in
§3 — the app finds out from the `422` response like any other rejection.

## 10. Testing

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

## 11. Known gaps / follow-ups

- **No cursor caching beyond the currently-loaded pages.** `loadOlder()`
  always fetches from the repository; there's no local cache of skipped-
  past cursors, so scrolling back down and up again just re-renders
  already-fetched `ChatMessage`s from `messages`, not a re-fetch — this is
  fine as built, just noting there's no separate cache layer to reason
  about.
- **Production Reverb connection values** — same gap as Live Calls
  (`LIVE_CALLS_APP_GUIDE.md` §11): every real build must pass the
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

## 12. Where to look next

| Need to know... | Read this |
|---|---|
| Backend contract — fields, endpoints, channel/event names, the 3-stage migration history | `COMMUNITY_CHAT_API_GUIDE.md` |
| Client-facing feature history / current scope | `REQUIREMENTS.md` §3 |
| Dated changelog of what shipped when | `PROGRESS.md` |
| Overall repo folder structure and why | `ARCHITECTURE.md` |
| The reference pattern this feature mirrors | `LIVE_CALLS_APP_GUIDE.md` |
