# Live Calls — App-Side Implementation Guide

> **Audience:** anyone working on the Flutter app who needs to understand what was
> actually built for Live Calls and how the pieces fit together — not the backend
> contract. For request/response shapes, auth, channel/event names, and the
> `LiveCall` field table, see **`LIVE_CALLS_API_GUIDE.md`** — this document doesn't
> repeat any of that, only references it by section number (e.g. "§6.4").
>
> **Snapshot as of 17 Aug 2026.** This work exists as uncommitted changes in the
> working tree at time of writing — see `git status`.

---

## 1. What Live Calls is, from the app's side

An Admin posts a structured trading recommendation (symbol, Buy/Sell, entry/
target/stop-loss, risk level, optional chart image, optional note). Every
eligible logged-in user sees it appear in their feed — once from a REST fetch
on app start, and instantly afterward over a WebSocket if a new one is posted
while they're using the app. There is no app-side gating logic: the backend
decides eligibility per call at publish time, so an ineligible user's feed and
socket simply never contain that call (`LIVE_CALLS_API_GUIDE.md` §5).

This is the app's **first realtime feature** — every other module talks to the
backend over plain request/response HTTP.

## 2. Feature history — why the old files are gone

Live Calls went through two earlier designs before landing on the current one:

1. **Phone-dial categories** (31 Jul 2026) — a list of category → phone-number
   pairs, tap-to-dial. Fully scrapped before anything backend-side was built.
2. **Admin message board** (08 Aug 2026) — a simple broadcast: header +
   description + timestamp, modeled by `AdminMessage` and rendered by
   `AdminMessageCard`, with dummy data in `mock_data/live_call_messages.dart`.
3. **Structured trading-call feed** (14–17 Aug 2026, current) — the backend
   rebuilt the feature around a real `LiveCall` model with segments, time
   frames, prices, and realtime delivery.

The 17 Aug 2026 rebuild deleted the second design's files outright rather than
extending them, since nothing about their shape carried over:

- `lib/features/live_calls/models/admin_message_model.dart` — deleted
- `lib/features/live_calls/widgets/admin_message_card.dart` — deleted
- `lib/mock_data/live_call_messages.dart` — deleted (4 hardcoded dummy
  messages with `publishedAt` relative to `DateTime.now()`, so the feed always
  looked freshly posted — pure Phase 1 placeholder data)

See `REQUIREMENTS.md` §5a for the full client-facing history and
`PROGRESS.md`'s 08 Aug / 17 Aug entries for the dated changelog.

## 3. Data model

`lib/features/live_calls/models/live_call_model.dart` defines `LiveCall` and
six enums (`LiveCallSegment`, `LiveCallTimeFrame`, `LiveCallAction`,
`LiveCallOptionType`, `LiveCallAudience`, `LiveCallValidityType`,
`LiveCallStatus`). It's the single parsing model for **both** delivery paths —
the REST backlog and the realtime event decode through the same
`LiveCall.fromJson`, since the backend sends an identical JSON shape either way
(`LIVE_CALLS_API_GUIDE.md` §6.5).

A few app-side choices worth knowing:

- **`riskLevel` is a raw `String?`, not an enum.** The backend treats risk
  levels as an admin-manageable list (add/rename/remove anytime), so the app
  renders whatever string arrives instead of hardcoding a 3-way switch.
- **Prices arrive as JSON strings and are parsed with `double.parse`.**
  `entryPrice`, `targetPrice`, `stopLoss`, and `strikePrice` are never trusted
  to arrive as JSON numbers.
- **`LiveCallStatus` has no `scheduled` case.** The backend never returns a
  scheduled call to the app-facing API, so the enum only models the 5 states
  the app can ever actually see.
- **`.label` extension getters** (`LiveCallSegmentLabel`, `LiveCallTimeFrameLabel`,
  `LiveCallOptionTypeLabel`, `LiveCallStatusLabel`) provide the human-readable
  strings used in the UI, kept out of the model class itself.

## 4. Repository layer

`lib/features/live_calls/repository/live_calls_repository.dart` defines the
abstract `LiveCallsRepository`:

- `fetchBacklog({token})` → `GET /live-calls`, parses the `data[]` array into
  `List<LiveCall>`.
- `listenForNewCalls({userId, token})` → returns a `Stream<LiveCall>` by
  subscribing to the user's private Reverb channel and mapping each payload
  through `LiveCall.fromJson`.
- `connectionStatus` → a `Stream<bool>` forwarding
  `ReverbSocketService.connectionStatus`, `true` on connect/reconnect and
  `false` on any disconnect. Added 18 Aug 2026 so the provider can drive a
  polling fallback (§6, §11) — see `LIVE_CALLS_API_GUIDE.md` §6.2a.

`ApiLiveCallsRepository` is the real implementation — genuinely wired to
`ApiClient` for the REST call and `ReverbSocketService` for the socket, not a
mock. It's the first repository in the app that combines a REST call and a
realtime socket subscription behind one interface, per the pattern in
`ARCHITECTURE.md` ("repository is the only layer that talks to the backend").

`liveCallsRepositoryProvider` exposes it; widget tests override it with
`FakeLiveCallsRepository` (§9 below) so no real network/socket is ever touched
in tests.

## 5. Realtime infra — `lib/core/realtime/`

This directory is **generic WebSocket infrastructure, not Live-Calls-specific**
— `LIVE_CALLS_API_GUIDE.md` §9 already flags that Community Chat is expected to
reuse this same Reverb server once it's built, so nothing here assumes a
particular channel or event name.

- **`reverb_config.dart`** — `ReverbConfig`, a static class holding the
  connection settings (`key`, `host`, `wsPort`, `wssPort`, `encrypted`,
  `authEndpoint`). Every value is overridable via `--dart-define`, mirroring
  `ApiConfig.baseUrl`'s existing override pattern. The compiled-in defaults are
  the API guide's local-dev values — see the known gap in §8 below.
  `authEndpoint` derives from `ApiConfig.baseUrl` by stripping the `/api/v1`
  suffix, since `/broadcasting/auth` sits outside the API's versioned prefix.
- **`reverb_socket_service.dart`** — defines abstract `ReverbSocketService`
  (`listenToPrivateChannel({channelName, eventName, token})` →
  `Stream<Map<String, dynamic>>`, plus `disconnect()`), wrapping the
  `pusher_client_socket` package (`pubspec.yaml`, `^0.0.7`). This package was
  chosen over the official `pusher_channels_flutter` because that package only
  supports Pusher Cloud's `cluster` config, not a self-hosted `host`/`port`
  pair like Reverb needs. Concrete `PusherReverbSocketService` lazily creates
  and connects one `PusherClient`, reusing it across every channel
  subscription so only one socket connection is ever open. Its shape
  deliberately mirrors `core/payments/razorpay_checkout_service.dart` — the
  app's existing pattern for wrapping a callback-based third-party SDK behind
  a Dart `Stream`/interface.
  `reverbSocketServiceProvider` exposes it; overridden with a fake in tests.

## 6. Provider / state

`lib/features/live_calls/providers/live_calls_provider.dart` —
`LiveCallsNotifier extends StateNotifier<LiveCallsState>`, exposed as
`liveCallsProvider`.

`LiveCallsState` holds: `calls` (newest first), `isLoading`, `error`, and
`hasUnseenCall`.

Lifecycle:

1. On construction, `_loadAndConnect()` reads `authProvider` for the token and
   user id (bails out silently if either is missing — the provider is watched
   from Home, which can mount before login finishes restoring).
2. `_fetchBacklog(token)` calls the repository's `fetchBacklog`, populating
   `calls`.
3. `_subscribeRealtime(userId, token)` opens the socket subscription; every
   emitted `LiveCall` is **prepended** to `calls` and sets `hasUnseenCall =
   true`. It also subscribes to the repository's `connectionStatus`: while
   disconnected, a `Timer.periodic` polls the backlog every 60s; on
   reconnect, the timer is cancelled and one final backlog fetch runs
   (added 18 Aug 2026, §11).
4. `refresh()` re-runs the backlog fetch — used for pull-to-refresh, and is
   also the correct move after any reconnect, since the socket has no "replay
   missed events" feature (`LIVE_CALLS_API_GUIDE.md` §6.6 step 4).
5. `markSeen()` clears `hasUnseenCall` — called once by the screen when opened
   (skips the state update if already `false`, to avoid pointless rebuilds of
   every badge listener).
6. `dispose()` cancels the socket subscription, the connection-status
   subscription, and any active poll timer.

No client-side audience/eligibility filtering exists anywhere in this
provider — that's intentional, not an oversight (§5 of the API guide explains
why).

## 7. Screen

`lib/features/live_calls/screens/live_calls_screen.dart` — `LiveCallsScreen`,
a `ConsumerStatefulWidget`.

- **Entry points:** Home's "Live Calls" `QuickActionBlock`, and a shortcut
  icon in the Market tab's top bar.
- `initState` calls `markSeen()` inside `addPostFrameCallback` — deferred a
  frame because calling it synchronously would mutate `liveCallsProvider`
  mid-build for whatever widget triggered the navigation.
- Body is wrapped in a `RefreshIndicator` calling `refresh()`.
- `_buildBody` picks one of four states: loading spinner, error (`AppInlineMessage`
  + retry button), empty ("No live calls right now. Purchase a course or
  subscribe to Paper Trading to unlock exclusive calls, or check back soon."),
  or a `ListView.separated` of `LiveCallCard`s.
- The non-list states are wrapped in a scrollable (`_scrollable`) so
  pull-to-refresh still works even when there's nothing to scroll.
- There's no lock/upsell screen anymore — the previous design's `_LockedState`
  is gone, since eligibility is now a pure server-side gate (§5 of the API
  guide).

## 8. Widget — `LiveCallCard`

`lib/features/live_calls/widgets/live_call_card.dart` renders one `LiveCall`
via private sub-widgets:

| Sub-widget | Shows |
|---|---|
| `_HeaderRow` | Symbol (+ exchange if present) and a colored BUY/SELL pill |
| `_TagsRow` | Segment · time frame, plus (Options only) strike/option-type, plus expiry date if present |
| `_PricesRow` / `_PriceTile` | Entry / Target / Stop Loss side by side — only the non-null ones render |
| `_RiskLevelChip` | `riskLevel` rendered verbatim, only if non-null |
| — | Free-text `description`, if present |
| `_ChartImage` | `Image.network` with a graceful empty fallback (`errorBuilder`) if the chart URL fails to load |
| `_StatusChip` | Current `status`, styled differently when `active` vs. any terminal state |
| — | `publishedAt`, formatted manually (e.g. "Aug 14, 09:15") since the project has no `intl` dependency — same convention the old `AdminMessageCard` used |

This replaces the deleted `AdminMessageCard`, which only rendered a header,
description, and timestamp.

## 9. "New call" UX — the unseen badge (and why it isn't haptic)

`LiveCallsState.hasUnseenCall` drives a small notification-dot badge, rendered
in two places:

- Home's "Live Calls" `QuickActionBlock` (`lib/features/home/widgets/quick_action_block.dart`,
  watched from `lib/features/home/screens/home_screen.dart`)
- The Market tab's top-bar shortcut (`lib/features/shell/widgets/dynamic_top_bar.dart`,
  a `Badge` wrapped around the `Icons.campaign_outlined` icon)

Home watching `liveCallsProvider` is also what keeps the socket connection
alive for the whole session — Home stays mounted in the shell's
`IndexedStack` even while another tab is showing, so the subscription doesn't
depend on the Live Calls screen itself being open.

**This badge is a purely visual indicator — there is no haptic/vibration
alert on a new call arriving.** The app does have a haptics system
(`lib/core/haptics/`, `lib/core/storage/haptics_storage.dart`, a `HapticsMode`
preference configurable on the Profile screen), but it's unrelated: it only
fires `HapticFeedback.selectionClick()` on bottom-nav tab switches
(`lib/features/shell/widgets/bottom_nav_bar.dart`). It was built the same day
as this rebuild but has no reference anywhere in `lib/features/live_calls/`.
Worth flagging explicitly so a future reader doesn't assume the two are wired
together.

## 10. Testing

- **`test/live_calls_ui_test.dart`** — pumps the full `TfnApp` (not
  `LiveCallsScreen` in isolation), since `LiveCallsNotifier` reads
  `authProvider`, and navigates via Home's "Live Calls" quick action. Four
  scenarios:
  1. Backlog renders newest-first (2 cards, both a BUY and a SELL visible).
  2. Empty backlog shows the empty-state message.
  3. A backlog fetch failure shows the error message + a working Retry button.
  4. A realtime-emitted call gets prepended live (card count goes 2 → 3, new
     symbol appears) without needing to re-navigate.
  5. *(Added 18 Aug 2026)* The polling fallback: simulating a socket drop
     (`FakeLiveCallsRepository.setConnected(false)`) and advancing a 60s
     `tester.pump` picks up a backlog change; reconnecting
     (`setConnected(true)`) stops further polling.
- **`test/helpers/fake_live_calls.dart`** — `testLiveCalls` (two canned
  `LiveCall` fixtures covering an Equity/Buy call with target+stop+risk+
  description, and an Options/Sell/PE call with strike+expiry+`tillDate`
  validity), `FakeLiveCallsRepository` (settable `fetchBacklogError`/`calls`,
  plus `emitCall()` to push onto a broadcast stream simulating
  `.live.call.posted` and `setConnected()` to drive `connectionStatus` for
  the polling-fallback scenario), and `liveCallsOverrides()` for wiring the
  fake into a `ProviderScope`. Must be combined with `loggedInAuthOverrides()`
  from
  `test/helpers/fake_auth.dart`, since the provider needs both a token and a
  user id before it fetches anything.
- **`test/helpers/fake_haptics.dart`** exists for the unrelated haptics
  feature (§9) — Live Calls tests never touch it.

## 11. Known gaps / follow-ups

- **Production Reverb connection values are still local-dev defaults in the
  compiled-in `ReverbConfig` fallbacks** (`key`, `host: localhost`,
  `wsPort: 8080`, `encrypted: false`) — this is expected and fine, since
  every value is `--dart-define`-overridable (§5 above). What matters is
  that **every real build must actually pass the override flags** — an
  18 Aug 2026 incident (`LIVE_CALLS_API_GUIDE.md` §6.2a) traced a "Live
  Calls isn't updating live" report back to exactly this: the shipped build
  never had them set, so it was trying to reach `localhost` from a physical
  phone. The backend team has since confirmed the real production values
  (`LIVE_CALLS_API_GUIDE.md` §6.2), so any release build needs:
  ```
  --dart-define=REVERB_APP_KEY=6rlxnap1ecklik2hsxig
  --dart-define=REVERB_HOST=tradefornation.tech
  --dart-define=REVERB_WS_PORT=443
  --dart-define=REVERB_WSS_PORT=443
  --dart-define=REVERB_ENCRYPTED=true
  ```
  There's nothing to change in `reverb_config.dart` itself for this — it's a
  build-command discipline issue, not a code gap. Re-confirm these values
  with the backend team before each release in case they're ever rotated.
- **Polling fallback — implemented 18 Aug 2026.** `LiveCallsNotifier` now
  watches `LiveCallsRepository.connectionStatus` (sourced from
  `ReverbSocketService.connectionStatus`, itself driven by the
  `pusher_client_socket` client's `onConnectionStateChange` callback). While
  disconnected it polls `GET /live-calls` every 60s; the moment the socket
  reconnects, the poll timer is cancelled and one final backlog fetch runs
  to pick up anything published during the outage (`LIVE_CALLS_API_GUIDE.md`
  §6.2a point 5 / §6.6 step 5). Covered by a new scenario in
  `test/live_calls_ui_test.dart`.
- This entire rebuild (model, repository, realtime infra, provider/screen
  changes, deletion of the old `AdminMessage` design) is **uncommitted** in
  git as of this writing — confirm it's been committed before treating it as
  landed.

## 12. Where to look next

| Need to know... | Read this |
|---|---|
| Backend contract — fields, endpoints, channel/event names | `LIVE_CALLS_API_GUIDE.md` |
| Client-facing feature history / current scope | `REQUIREMENTS.md` §5a |
| Dated changelog of what shipped when | `PROGRESS.md` |
| Overall repo folder structure and why | `ARCHITECTURE.md` |
