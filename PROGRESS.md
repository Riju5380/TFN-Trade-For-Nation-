# TFN — Progress Log

> The agent should append a new dated entry at the TOP of this file at the
> end of every session. This is the first file a new model/session should
> read (after AGENTS.md) to know exactly what exists and what's next.

## Current Phase: **Phase 1 — Screens (dummy data), with Phase 2 (Auth logic), Phase 3 (Courses logic), and Phase 4 (News logic) pulled forward**

Auth logic (Phase 2) was jumped ahead of schedule, out of the usual one-phase-
at-a-time order, because the backend dev delivered a verified API contract
(now `FLUTTER_APP_API_GUIDE.md`, superseding the original `API_DOC_from_backend.md`)
for it. News logic (Phase 4) was pulled forward the same way once
`NEWS_API_APP_DEVELOPER_GUIDE.md` arrived, and Courses logic (Phase 3) the
same way once the backend's Courses/Exams/Certificates endpoints landed
(§5.12–5.20 of `FLUTTER_APP_API_GUIDE.md`, plus `COURSES_WORKFLOW.md`).
Remaining Phase 1 screens (Order Book, Position Book, Portfolio, Options
chain) are still outstanding. **Live Calls** — not one of the 6 numbered
phases (REQUIREMENTS.md §5a marked it "logic phase TBD") — was pulled
forward the same way once `LIVE_CALLS_API_GUIDE.md` arrived and is now
fully wired to the real backend, including its realtime WebSocket half (see
log below). **Community Chat** — also not one of the 6 phases — was pulled
forward the same way once `COMMUNITY_CHAT_API_GUIDE.md` arrived and is now
fully wired to the real backend too (see log below). **Support** — also
not one of the 6 phases (REQUIREMENTS.md §10) — was pulled forward the
same day its backend contract (`FLUTTER_APP_API_GUIDE.md` §5.31–5.34)
arrived and is now fully wired to the real backend too (see log below).

## Overall Phase Status
| Phase | Description                            | Status       |
|-------|----------------------------------------|--------------|
| 1     | All screens, dummy data                | In progress  |
| 2     | Auth logic (signup/login/OTP/forgot)   | In progress — biometric login still not started |
| 3     | Courses logic                          | In progress — browse/detail/rating/module progress/exam/certificates wired to the real API; free self-enroll and real Razorpay purchase/verify now wired too (see log below) — real Razorpay credentials still pending from the client, so purchases only work against the backend's Stub gateway today |
| 4     | News logic                             | In progress — feed + categories wired to the real API; backend `image_url` bug found for admin-uploaded images (see log below); push notifications not started |
| 5     | Paper trading logic                    | Not started  |
| 6     | Testing, real API wiring, polish       | Not started  |

**Not one of the 6 numbered phases:** Live Calls — real logic, done (see
log below); Community Chat — real logic, done (see log below); **Support**
— real logic, done (see log below). None were ever assigned a phase
number — all three were pulled forward and built directly once their
respective backend contracts arrived.

---

## Log

> **Note on old doc names:** entries below 2026-10-12 mention doc files
> that have since been merged or renamed. They are left as written because
> they are historical records. See the "Docs cleanup" entry for the mapping.

### [Test suite back to green] — 2026-11-05

The 7 failing tests were all stale against deliberate app changes, not app bugs. Only test files changed (no `lib/` edits):

- **Paper Trading is off** (`kPaperTradingEnabled = false`): `market_ui_test.dart` is skipped while the flag is off (it returns by itself when the flag flips); the chat access-denied test now asserts the "Paper Trading" button is absent when off; `shell_navigation_test.dart` guards its Market/Wallet steps behind the flag, and its 3 haptic tests tap the Courses tab instead of Market.
- **Redesigned screens**: Home greeting and first name are separate `Text`s; Courses shows "Search courses"; News shows "Search news"; Profile's button is "Log out" (below the fold, so checked with `skipOffstage: false`).
- **Forgot password is phone-only** (email OTP temporarily disabled): the email-flow test in `auth_ui_test.dart` is skipped until email reset returns.
- Result: `flutter test` → 227 passed, 2 skipped, 0 failed. `flutter analyze`: 2 existing deprecation infos in `exam_question_tile.dart` (RadioGroup), untouched.

### [Home simplified: courses lead, streak is compact] — 2026-11-04

The ring + seven bars + long streak message was too much, and the app earns from selling courses, so Home was reordered and slimmed (mockup first, then built):

- Order is now: greeting (+ streak pill) → slim **Continue learning** card (`continue_learning_card.dart`; only for students with a last lesson or a purchased course) → **Courses for you** (`home_courses_for_you.dart`; a sideways row of un-bought courses with banner, category, rating, price, gold frame for premium; "See all" opens Courses) → compact **streak + weekly goal** card (`week_streak_card.dart`: flame, "N day streak", "35 min to reach your 3h goal", a thin progress bar, a live "6h 12m left today" chip while the streak needs today's study; tap to change the goal) → quick actions → latest news.
- Removed the ring, day bars and big streak message (`week_hero_card.dart` deleted). Goal storage, streak rule and countdown logic are unchanged.
- Study time now also counts **documents**: `StudyTimeTicker` (`courses/utils/study_time_ticker.dart`) adds 5 s every 5 s while a lesson document is open and loaded and the app is in front (nothing in the background); the document viewer starts it in `initState` and stops/saves it in `dispose`. Video still counts its own playing time. So reading counts toward the streak (1 min/day) and the weekly goal. The weekly goal can now go up to **10 hours** (choices 1h, 2h, 3h, 5h, 7h, 10h). The "How your streak works" text mentions documents. The viewer wiring itself is not covered by a widget test (it needs a real PDF); the ticker is.
- Streak card: the chosen weekly goal is now always shown ("Goal 3h ✎", tap to change) with "1h 20m this week" under the bar; tapping the flame (or the streak pill by the greeting) opens a short "How your streak works" sheet (a study day = 1+ minute of lesson video playing; it grows daily, stays safe until midnight, resets after a missed day; the weekly bar runs Mon-Sun; all saved on the phone only).
- Quick actions now each have their own colour family from the logo rim (saffron Live calls, green Community, blue My notes, gold Certificates) instead of one shared look (`HomeActionTone`).
- On-device fix: the course cards were taller than their content (shortened the row to 226) and three quick-action hints were cut off with "…" (now "Expert calls", "Join the chat", "Earned so far").
- Tests: `home_ui_test.dart` updated (courses row, order, streak states, goal change). Full suite: 8 known failures.

### [Home redesigned: weekly goal ring, streak countdown, new quick actions] — 2026-11-04

Mockups first in Claude Design, then built.

- **Hero card** (`week_hero_card.dart`): a ring of this calendar week's study time against a weekly goal (default 3h, picked from 1h/2h/3h/5h via the pencil; kept on the phone — `weekly_goal_provider.dart`), seven day bars (Mon-Sun), a streak message and the lesson to continue. A streak that still needs today's study shows a live "time left before it resets" countdown (saffron); studying today turns it green; reaching the goal turns the ring gold. Streak pill beside the greeting.
- **Quick actions** (`home_quick_actions.dart`): 2x2 cards — Live calls (highlighted, NEW tag on a realtime call), Community, My notes, Certificates — with three new own icons (`liveCalls`, `notes`, `certificate`).
- **Latest news** (`home_latest_news.dart`): the 3 newest stories as the same rows as the News tab. Faint TFN brand mark kept at the bottom.
- Removed: the old tile grid (`QuickActionBlock`), `LearningDashboard`, the rotating subtitles, the greeting fade, and the paper-trading banner/IPO tiles (that feature is off for this release; re-add on Home if it returns).
- Fixed along the way: the icon path parser mis-read arcs whose flags are glued to the next number (`01-.5.5`); rewritten as a scanner, with a test.
- Tests: `home_ui_test.dart` rewritten (greeting, quick actions, NEW tag, streak states, goal change); auth tests' Home matcher updated. Full suite: 8 known failures (paper trading + forgot-password).

### [News: top story no longer a big card] — 2026-11-04

The large "featured" card made the first story look like an advert (its picture often carries marketing text). Removed `NewsFeaturedCard`: every story, including the latest, is now the same compact row (category + age, three-line headline, small picture).

Follow-up: a row whose headline is shorter than 3 lines (e.g. "Tata Stock Fall") left an empty gap beside its picture, so it looked different from the others. The rest of the 3 lines is now filled with the start of the article text (measured with a `TextPainter`), so every row looks alike.

### [Profile redesigned + Change password + Privacy policy + new Terms look] — 2026-11-04

Mockups first in Claude Design, then built.

- **Profile** (`profile_screen.dart`): identity card (initials, name, @username, "Phone verified" badge), Courses/Certificates/Notes counts, "My learning" shortcuts (My notes, Certifications, Live calls), read-only Account details, a Password row, Appearance + Haptics, Help and legal (Support, Terms, Privacy), Log out (now asks first) and a "Delete my account" link that opens a new support ticket (no delete endpoint exists).
- **Change password** (`/change-password`): the backend has no change-while-signed-in endpoint, so it sends a one-time code to the account's phone (masked, `maskPhone`) and hands over to the existing OTP + reset screens. Email is not offered because reset-by-email is switched off. After the reset, `PasswordUpdatedScreen` ends a signed-in session, so the user logs in again with the new password.
- **Privacy policy** (`/privacy`, public): new page; **Terms** restyled. Both use the shared `LegalPage`. Terms opened from Profile (`extra: false`) are read-only (no "I Agree"). Both are DRAFT wording needing legal review before release.
- Follow-up: Appearance/Haptics used Material's `SegmentedButton`, which squeezed "System" into "Syste / m" next to its tick icon. Replaced with plain text pills (`AppPillSwitch`, `core/widgets/app_pill_switch.dart`) matching the design.
- Tests: `profile_test.dart` (new); `profile_ui_test.dart` scrolls to the haptics button. Full suite: 9 known failures.

### [Notification icon and page removed] — 2026-11-04

The bell in the top bar and the `/notifications` "coming soon" page are gone (the app has no notification feature or backend for it). Removed `showNotification` from `TopBarConfig`, the bell icon from `TfnIcons`, the route, and updated tests. Support, Live Calls badge and Profile are unchanged. (Push notifications mentioned in REQUIREMENTS.md remain a possible future feature.)

### [News redesign + own icon set + new top/bottom bars] — 2026-11-04

Mockups first in Claude Design, then built.

- **Own icons** (`lib/core/icons/`): `TfnIcons` (home, chat, courses, news, support, notifications) are SVG path text pasted from the design; `parseSvgPath` is a small parser (no new package) and `TfnIcon` paints them. Active icons are bolder (2.3 line + 30% body tint).
- **Bottom bar**: floating rounded bar, all tabs labelled, selected tab has a green pill (`TfnNavItem`). Tests now find tabs by `TfnNavItem`.
- **Top bar**: logo on a rounded tile, round 44px `TfnActionButton`s (Support, Notifications, Profile). Profile shows the user's initials (`initialsOf`). Pushed pages keep a second row with back + title.
- **News feed**: search + pill chips scroll away; the top story is a big `NewsFeaturedCard`, the rest compact `NewsCard` rows; stories with no picture show the default TFN banner.
- **Article page**: collapsing picture/banner with a round back button, category pill, headline, date + estimated reading time (`readMinutes`, ~200 wpm — the API has none), and a "3 / 12" pager pill (swipe still works).
- **Shared**: banner moved to `core/widgets/app_banner.dart` (`AppDefaultBanner`, `AppBannerImage`); new `AppSearchField` (used by Courses and News) drops focus when the keyboard is hidden with Back or you tap elsewhere.
- Tests: `tfn_icons_test`, `shell_bars_test`, `news_redesign_test`, `app_banner_test` (renamed); `news_ui_test` updated (and now passes). Full suite: 9 known failures (paper-trading flag + forgot-password).

### [Courses tab redesigned + default TFN banner] — 2026-11-04

Mockups first in Claude Design (dark + light), then built.

- New `widgets/course_banner.dart`: `DefaultCourseBanner` (green gradient, faint rings, TFN logo tile; topic-neutral because the catalogue also holds e.g. meditation courses) and `CourseBanner` (image, falling back to the default when there is no URL, while loading, or on error). Used by the course card and the course-detail hero (replaces the old chart-line fallback and the grey broken-image icon).
- `CourseCard` rebuilt: banner with category label + premium badge, title/instructor, then rating + price (Explore) or progress bar + access chip (Purchased).
- New `widgets/course_tab_switch.dart`: pill-style Explore | Purchased switch (with owned-count badge) replaces the underline tab bar; category chips are now pill-shaped; search box uses the theme style.
- Tests: `course_banner_test.dart`; `courses_ui_test.dart` updated for the new labels ("Purchased") and chip finders. Full suite unchanged (10 known failures).
- Follow-up: the search box, category chips and Explore/Purchased switch now sit above the swipeable pages and stay still (before, each page carried its own pinned copy, which jittered during a swipe); the switch is exactly 40px + 4px padding all round (it was stretched taller than its pills). Default-banner rings are clipped to the banner.
- Follow-up 2: a fixed header left too little room for the list, so the page is now a `NestedScrollView`: the search box and chips scroll away as you read, the Explore/Purchased switch stays pinned (still outside the swipeable pages, so it still doesn't move when swiping).
- Follow-up 3: pressing Back hid the keyboard but left the search box focused (still looking active). It now drops focus when the keyboard goes away, and when you tap elsewhere on the page.

### [Auto refresh on every Courses page] — 2026-11-04

Courses list (Explore/Purchased), course detail (incl. exams) and Certifications now refresh themselves, on top of pull-to-refresh.

- New `lib/core/widgets/auto_refresh.dart` (`AutoRefresh`): refreshes on a timer (60s; 30s on course detail), when the app resumes, and when the screen becomes visible again. Never while hidden/backgrounded, never overlapping, never twice within 15s.
- New silent refreshes (`refreshSilently()`) on `CourseDetailNotifier`, `CertificatesNotifier`, `CoursesFeedNotifier`: no spinner, no error, old data stays on failure; skipped while the user is rating/buying/ticking a class; the courses feed skips once the user has paged past page 1.
- Tests: `test/auto_refresh_test.dart`. Full suite unchanged (10 known failures).

### [Auto refresh on every Courses page] — 2026-11-04

Courses list (Explore/Purchased), course detail (incl. exams) and Certifications now refresh themselves, on top of pull-to-refresh.

- New `lib/core/widgets/auto_refresh.dart` (`AutoRefresh`): refreshes on a timer (60s; 30s on course detail), when the app resumes, and when the screen becomes visible again. Never while hidden/backgrounded, never overlapping, never twice within 15s.
- New silent refreshes (`refreshSilently()`) on `CourseDetailNotifier`, `CertificatesNotifier`, `CoursesFeedNotifier`: no spinner, no error, old data stays on failure; skipped while the user is rating/buying/ticking a class; the courses feed skips once the user has paged past page 1.
- Tests: `test/auto_refresh_test.dart`. Full suite unchanged (10 known failures).

### [Continue learning opens the first lesson (video OR document) of the first unfinished class] — 2026-11-04
- Srijit's rule: "Continue learning" should open the first module each time
  until the user marks it complete, and the first lesson can be a video or a
  document. Before, the course-page button only looked for VIDEOS, so a class
  that began with a PDF was skipped (or a later class's video was opened).
- `utils/lesson_launcher.dart`: new `nextLesson(course)` = first openable
  lesson (video, link, document or notes; skipping locked / unlinked /
  still-processing items) of the FIRST class not ticked complete. It never
  moves to a later class: if that class has nothing openable it returns null
  (button hidden) rather than jumping ahead. Replaces `nextVideoLesson`.
- The open logic that lived inside `ModuleContentTile` moved to a shared
  `openModuleContent(...)` (+ `videoStatusText`, `ModuleNotesSheet` widget), so
  tapping a lesson row and tapping Continue behave identically for every type.
  `CourseProgressCard` calls it.
- Resume is unchanged: a video still continues from the saved position (saved
  every 5s, cleared on finish).
- Home's "Continue learning" card is a different thing: it reopens the last
  lesson you started (stored on the phone).
- Tests: 6 `nextLesson` tests (first lesson of first unfinished class, doc-first
  class opens the document, stays on the same class until ticked, skips an
  unopenable item but never a class, null when all done / nothing openable) +
  progress-card test for a doc-first class. `courses_ui_test` still passes.
  Full suite: 10 failures (unchanged, none new).
- On device: with Module 1 already ticked (50%), Continue correctly opened the
  first lesson of "Second Module" (a video). The doc-first case is covered by
  unit tests; not reproduced on this phone because the test course's PDF class
  was already complete. Also seen working: a submitted 3-star rating shows
  "Thanks for rating!" with the stars and Change rating.

### [Course details page redesigned (Explore + Purchased), with rating] — 2026-11-04
- Built from the approved Claude Design boards (Explore, Premium, Purchased,
  Rating states; dark + light). `course_detail_screen.dart` rewritten; new
  widgets: `course_hero.dart` (picture or branded chart-line fallback, back
  button, PREMIUM badge or access chip, gold edge for premium),
  `course_stat_tiles.dart` (duration / students / modules; a tile with no data
  is left out), `course_progress_card.dart` (percent, bar, "N of M classes
  complete", "Continue learning" -> next unfinished video via
  `nextVideoLesson` + `openLessonVideo`), `course_rating_summary.dart`,
  `course_rating_card.dart`; `module_section.dart` restyled as cards.
- EXPLORE (not owned): hero, title, stats, rating summary with "Students who
  buy this course can rate it", About, collapsed locked numbered curriculum,
  bottom bar with price + "Buy Course" / "Enroll — Free" (gold for premium).
- PURCHASED: progress + Continue, rating card, rating summary, About,
  curriculum (open, checkbox marks a class complete — same gating and hint as
  before), exam. Buying a course now opens its curriculum straight away
  (`ExpansionTile` keyed by access).
- RATING: API only has `average_rating`, `rating_count` and a 1-5 submit
  (replaces your earlier one) — no review text, no per-star breakdown, and it
  never returns YOUR rating. So: summary shows average + count; owners get a
  star picker -> word (Poor/Fair/Okay/Good/Excellent) -> Submit -> "Thanks for
  rating! / Change rating". The last rating submitted is remembered on the
  phone per user (`my_rating_provider.dart`); not synced across devices.
- Tests: `test/course_detail_widgets_test.dart` (15 pass). Updated
  `courses_ui_test.dart` for the new layout (back tooltip, "100%", rating =
  tap star then Submit, locked curriculum collapsed, robust list finder).
  This also FIXED 3 tests that were failing before (buying, enrolling,
  rating). Full suite: 10 failures now (was 13): the remaining ones are the 8
  paper-trading-flag tests + auth forgot-password + news widget.
- Verified on device (Archisman account, light mode): a purchased premium
  course (hero, Lifetime access chip, gold edge + rule, stats, progress +
  Continue, rating card, About, curriculum) and a free Explore course (stats,
  rating summary + lock note, locked numbered class, price bar). Fixed after
  seeing it: removed the odd "–" for no ratings, tightened class rows, and a
  locked class no longer says "complete".
- NOT done on device: actually submitting a rating (it would change real
  data on the account), the Buy flow, dark mode, a course with a real picture
  on the new hero.
- Follow-up fixes after Srijit said "check the screen" (screenshots of his
  phone showed two real bugs):
  1) Picking 5 stars made the word "Excellent" overflow the card ("RIGHT
     OVERFLOWED BY 24 PIXELS"). Cause: each star `IconButton` was wider than
     the intended 44px (Material's own min size/padding) so five stars + the
     longest word did not fit. Fix: stars are exact 44x44 `SizedBox`es, the
     word sits in `Expanded` + `FittedBox(scaleDown)` as a safety net, and the
     row is a reusable `RatingStarsPicker`. Regression tests in
     `course_detail_widgets_test.dart` (verified to FAIL without the fix:
     "overflowed by 66 pixels"). Re-checked on device: five stars + "Excellent"
     at full size, Submit active.
  2) Scrolling the page let content show through the clock/battery icons (no
     app bar, hero scrolled away). Fix: a solid strip fades in behind the
     status bar after ~120px of scroll, and the back button is now drawn by the
     screen (pinned top-left) instead of inside the hero. Re-checked on device.

### [Document search with highlighted matches + real page thumbnails (viewer moved to pdfrx)] — 2026-11-04
- Srijit's ask: a search button on top that finds text in the document, shows
  that page with the text highlighted, following the design. flutter_pdfview
  cannot read page text, so the viewer was moved to `pdfrx` (pubspec: added
  `pdfrx`, removed `flutter_pdfview`). Builds for Android fine; `flutter test`
  unaffected (no native-assets hook).
- `document_viewer_screen.dart` rewritten on `PdfViewer.data` +
  `PdfTextSearcher`. Kept: bytes download, retry, last page, bookmark, night
  mode (colour-inversion filter instead of the old native flag), watermark,
  SecureScreen, premium gold, mark-consumed on the last page, strip, keys.
- Search: search icon in the app bar -> the bar becomes a search field (X to
  close); `widgets/document_search_bar.dart` shows "Match 3 of 12 · page 5",
  "Searching… 40%" or "No matches", with previous/next arrows. Every match is
  highlighted in brand gold, the active one in saffron; first match is shown
  automatically; case-insensitive; 500ms typing delay.
- Page strip now shows real page thumbnails (`PdfPageView`) with the number on
  a chip (numbers only when no document, e.g. tests).
- BUG fixed during testing: `PdfTextSearcher` needs the opened document at
  construction; creating it lazily during the first build crashed with "Null
  check operator used on a null value". It is now created in `onViewerReady`
  (`_searcher` is nullable; highlights painted via `_paintSearchMatches`).
- BUG fixed: the library moves to the next match without notifying, so the
  counter stayed on "Match 1"; `_stepMatch` now rebuilds after each step.
- BUG fixed (found while testing with two accounts on one phone): notes,
  bookmarks, last page, study time and resume points were keyed only by lesson
  id, so a second account inherited the first one's data (the PDF opened on
  "page 7 of 7" from another account's saved page). `ScopedStudyStorage`
  prefixes every key with `u<userId>:`; `studyStorageProvider` rebuilds per
  user. Study data saved before this change is no longer read (it was unscoped).
- Tests: `test/study_scope_and_search_bar_test.dart` (7 pass: per-user
  isolation, key prefix, every search-bar state, stepping); `document_page_strip_test`
  (7) still passes. Full suite: same 13 failures, none new.
- Verified on device (Archisman Saha account, premium course, 7-page PDF):
  search "Prices" -> "Match 1 of 4 · page 1" with gold highlights; two taps on
  next -> "Match 3 of 4 · page 2" scrolled with the active match in saffron;
  lowercase query matched "Prices"; "platform" -> 15 matches all highlighted;
  strip shows real thumbnails with page 2 in green.
- NOT built (still in the design): the text-selection toolbar to save your own
  highlight, add a note, or copy. Not verified: search on a scanned PDF (no
  text layer -> "No matches"), dark theme.

### [Document viewer: page strip replaces Go-to-page; one bookmark button] — 2026-11-04
- Srijit reported: (1) "Go to page" showed an error, (2) wanted the centre
  button to show all pages in a horizontal scroll to jump anywhere, tap the
  page to go back to normal, (3) asked why there were two bookmark icons.
- (1) Cause: the dialog's `TextEditingController` was disposed right after
  `showDialog` returned, while the dialog was still animating out and
  rebuilding its TextField. The dialog and `_askPageAndJump` are removed.
- (2) New `widgets/document_page_strip.dart` `DocumentPageStrip`: tapping the
  "Page X of N" pill opens a horizontal strip of one tile per page (current
  page green, bookmarked pages carry a saffron bookmark, auto-scrolls to the
  current page, a "Bookmarked (n)" chip filters to saved pages). Tap a tile to
  jump; while the strip is open an overlay over the page makes a tap on the
  page close it (the page can't be scrolled in that mode). Tiles show page
  NUMBERS, not page pictures (flutter_pdfview can't render other pages).
- (3) The two icons were my design: one toggled this page's bookmark and one
  opened a list. Now there is ONE bookmark button (toggle); the saved-pages
  list lives behind the strip's "Bookmarked" chip.
- Keys added to the screen's Column sections so inserting the strip can never
  rebuild the PDF view (same lesson as the video note field).
- Tests: `test/document_page_strip_test.dart` (7 pass: tiles + tap, current
  page selected, auto-scroll to a far page, bookmark icons, bookmarks-only
  list + empty state, chip toggle). Tile semantics now read "Page 2" once.
  Full suite still the same 13 failures, none new.
- Verified on device: strip opens from the pill, current page green, page 2
  bookmark shown, tapping tile 7 jumped to page 7, tapping the page closed
  the strip, single bookmark icon in the top bar. NOT verified on device: the
  "Bookmarked" filter chip.

### [Redesign step 5: new document (PDF) viewer] — 2026-11-04
- `document_viewer_screen.dart` rewritten around `flutter_pdfview` (no new
  packages). Kept: download-by-bytes, error + retry, "reached last page" ->
  `markContentConsumed`, Mark module complete button, certificate-PDF reuse.
- New: toolbar with title + "Page X of N", reading-progress line (gold for
  premium courses, plus the PREMIUM badge), previous/next, tappable page pill
  -> "Go to page" dialog, bookmark toggle + bookmarks list sheet, night
  reading mode (the viewer's own `nightMode`, inverted colors), remembers the
  last page read and the night setting, faint diagonal watermark (name + last
  3 phone digits), screenshot/recording blocking via `SecureScreen` (release
  builds, Android only). Bookmarks / last page / night setting are stored ON
  THE PHONE (`providers/document_study_provider.dart`); a certificate PDF
  (no content id) shows no bookmark buttons and remembers nothing.
- NOT built (the PDF library can't do it; needs a different one, e.g. pdfrx):
  page thumbnails, in-document search, text highlights.
- Same lessons as the video screen applied: storage cached in `initState`, no
  `ref` in `dispose()`.
- Tests: `test/document_study_test.dart` (7 pass: bookmarks toggle/sort/persist/
  per-document/corrupt data, last page incl. page 0 and garbage values, night
  mode). Full suite still the same 13 failures, none new.
- Verified on device (debug build, light mode, a 62-page PDF): toolbar, page
  counter, progress line, watermark, night mode on/off, Next, bookmark toggle,
  and persistence (left and reopened -> opened on page 2, night mode kept,
  page 2 still bookmarked). NOT verified: the Go-to-page dialog and bookmarks
  sheet (adb taps cannot focus text fields / not exercised), release-build
  screenshot blocking, dark app theme.
- Side effect: the test PDF on Srijit's phone now has a bookmark on page 2,
  last page 2 and night mode on (local data only).

### [Premium UI for courses priced above ₹10,000] — 2026-11-04
- Rule (Srijit): a course is premium when `price > 10000` (exactly 10,000 is
  NOT premium). `Course.isPremium` / `Course.premiumPriceThreshold` in
  `course_model.dart`. Uses the price already in the API; no backend change.
- Premium experience (gold = the logo's gold, the theme's `tertiary`, so it
  adapts to light/dark): `widgets/premium_badge.dart` gold "PREMIUM" pill;
  course card gets a gold frame + glow, the badge on the picture and a gold
  price; course detail page gets the badge, a gold edge under the picture, a
  gold rule under the title, gold progress bar and a gold Buy button; video
  player gets a gold seek bar and the badge above the lesson title (new
  `accentColor` on `LessonVideoOverlay`); Home "Continue learning" card gets a
  gold frame + "PREMIUM · CONTINUE LEARNING" for premium courses.
- Prices now use Indian grouping via `core/utils/rupee_format.dart`
  (`₹50,000`, `₹1,25,000`) on course cards and the Buy button.
- No fake perks were added (no invented mentoring/priority claims): the
  premium experience is visual only, plus the access/notes/dashboard features
  above. Real premium perks need the business to define them.
- Tests: `test/premium_course_test.dart` (6 pass: the 10,000 boundary, rupee
  grouping, badge on/off, purchased premium card). Full suite still the same
  13 failures, none new.
- Seen on device (light mode): premium course card and detail page look right
  (the first Explore course is ₹50,000). Fixed the dashboard's cut-off
  "Certificat…" label (FittedBox). NOT seen: premium video player (seek bar +
  badge) and Continue card, because the test account's purchased courses are
  not priced above ₹10,000; dark mode unchecked.

### [Premium learning features: dashboard, access tracker, My Notes] — 2026-11-04
- Srijit's brief: courses are premium and bought by premium customers, so add
  features to match. Chosen: Learning dashboard, Access & validity tracker,
  My Notes hub. Asked "who counts as premium" — skipped, so no membership
  badge/tier was built (premium = anyone with a purchased course).
- LEARNING DASHBOARD (`features/home/widgets/learning_dashboard.dart`, shown
  on Home when the user has a purchased course or a last lesson): "Continue
  learning" card (last lesson, course progress from course detail, "Resume
  at 0:17" -> reopens the video there) + 4 stats: study time this week, day
  streak, notes, certificates (approved, from API). Study time counts the
  seconds a lesson video was actually playing (5s timer in the video screen),
  streak = consecutive days with >= 60s. Study time / streak / last lesson /
  notes are stored ON THE PHONE only (`study_activity_provider.dart`,
  `models/study_activity_model.dart`); not synced, lost on uninstall.
- ACCESS TRACKER (`widgets/course_access_chip.dart`, on purchased course cards
  and the course detail page): "Lifetime access" (gold) / "30-day access" /
  "N days left" / "Access expired". IMPORTANT LIMIT: the API does NOT return a
  purchase's `expires_at` (COURSES_GUIDE §9.1), only the course's
  `validity_days`. So today the chip can only show lifetime vs an N-day
  window, never "days left" — it deliberately does not guess. `Course` now
  parses an optional `access_expires_at`; the countdown, "expiring soon"
  (<= 7 days) and "expired" states switch on as soon as the backend sends it.
  BACKEND ASK: add `access_expires_at` (ISO 8601, null for lifetime) to
  course objects when `has_access` is true.
- MY NOTES (`screens/my_notes_screen.dart`, route `/my-notes`, entry points:
  Home "My Notes" card + dashboard Notes stat): all notes across lessons,
  grouped by course/lesson, searchable, tap a note -> opens that video at that
  moment (`utils/lesson_launcher.dart` `openLessonVideo`, refreshes expired
  video cookies; `CourseContentArgs.startAt`), delete, "Copy all notes".
  A small index (`lesson_refs`) records which lesson each note belongs to;
  notes taken before this change have no index entry and will not appear.
- Tests: `test/premium_learning_test.dart` (20 pass): study time/streak math,
  notifier batching + reload, every access state + the optional field,
  notes hub grouping, My Notes screen render/search/delete/empty. Full suite:
  still the same 13 failures, none new.
- NOT seen on device yet: the phone was locked (keyguard) when I tried to
  screenshot Home. Dashboard, chips, My Notes and "Resume" untested on a real
  screen; dark mode unchecked.

### [Redesign step 4: new video lesson player] — 2026-11-04
- `video_player_screen.dart` rewritten: Chewie removed, replaced by TFN's own
  controls (`widgets/lesson_video_overlay.dart`): play/pause, +/-10s, seek
  bar with buffered range and saffron note markers, clock, playback speed
  (0.5x-2x sheet), fullscreen (landscape + hidden system bars, back exits
  fullscreen first), auto-hiding controls, screen kept awake while playing.
- All previous logic kept: CloudFront cookie refresh on resume, "finished"
  latch -> `markContentConsumed`, Mark module complete button gating.
- New: resume where you left off (saved every 5s, cleared on finish);
  timestamped notes (tap to jump, delete); Lessons tab (all ready video
  lessons in the course, tap to switch); "Up next" 5s autoplay countdown
  with Cancel / Play now; faint watermark (name + last 3 phone digits).
- Screenshot/recording blocking: `core/security/secure_screen.dart` +
  `MainActivity.kt` (`FLAG_SECURE` over a `tfn/secure_screen` channel).
  RELEASE BUILDS ONLY (debug allows screenshots on purpose). Android only;
  iOS has no equivalent switch (watermark is the deterrent there).
- Notes and resume points are stored ON THE DEVICE only (`study_storage.dart`,
  secure storage) — the backend has no notes API, so they do not sync across
  devices and vanish on uninstall.
- NOT built: manual quality picker (HLS adapts automatically; `video_player`
  does not expose renditions) and picture-in-picture (needs native work);
  "Chapters" (the backend sends none) — Lessons list covers navigation.
- pubspec: `chewie` removed, `wakelock_plus` added (was only a transitive dep).
- Tests: `test/lesson_study_test.dart` (8 pass) + `helpers/fake_study_storage.dart`.
  Full suite still the same 13 failures, none new.
- Seen on device (debug build, light mode): video plays, controls auto-hide,
  clock advances, tabs/notes bar/mark-complete render. Fixed after that first
  look: watermark moved top-right (it sat beside the play button), tabs lost
  the stray checkmark, and the app-wide chip theme now uses Inter (was the
  spaced monospace label style) — this also changes the course filter chips.
- Not yet tried on device: fullscreen, speed sheet, adding/deleting a note,
  Lessons tab, Up next autoplay (the only video lesson in the test course has
  no next lesson), dark mode, release-build screenshot blocking.
- Play/pause restyled at Srijit's request ("a little big", "make it modern"):
  now a 56px frosted-glass circle (blur + translucent white + thin border,
  white icon) instead of a 64px solid green disc; the +/-10 skips are plain
  white icons with a soft shadow, no dark circles. Checked on device.
  (`_GlassPlayButton` / `_SkipButton` in `lesson_video_overlay.dart`.)
- Add-note check: could NOT be done through adb. Taps injected with
  `adb shell input tap` do not focus ANY Flutter text field on this phone
  (the Courses search bar behaves the same, `mInputShown=false`), while
  chips/buttons respond normally — so this looks like an injection artifact,
  not a note-field bug, but it is unconfirmed on a real finger.
- To get evidence anyway, the note field + "+" button were moved out of the
  screen into `LessonAddNoteBar` (in `widgets/lesson_study_panels.dart`) and
  covered by `test/lesson_add_note_bar_test.dart` (3 pass): tap + type + "+"
  saves at the current time and clears; the keyboard Done key saves; the hint
  follows playback; blank text is ignored. Full suite: still 13 failures,
  none new.
- Lessons tab verified on device (shows "first video / Class 1 / Playing").
- BUG 1 (reported by Srijit): note field never opened the keyboard. My earlier
  "adb taps don't focus fields" theory was wrong — the search bar works on a
  real finger. Real cause: opening the keyboard hides the title + Mark
  complete button (`if (!keyboardOpen)` in the screen's Column); without
  Keys Flutter re-matches the remaining children by position, rebuilds the
  note bar from scratch and drops focus, closing the keyboard instantly.
  Fix: a `ValueKey` on every section of that Column
  (`video_player_screen.dart`). Regression test
  `test/lesson_keyboard_focus_test.dart` proves the field loses text+focus
  without keys and keeps both with keys. NOT yet confirmed by a finger on the
  phone (adb taps can't focus text fields here).
- BUG 2 (reported by Srijit): video kept playing after going Back. Real
  cause: `dispose()` called `_saveResume()` first, which used `ref.read`;
  Riverpod throws "Cannot use ref after the widget was disposed" while the
  screen is torn down, aborting `dispose()` before `_disposePlayer()` — the
  player and its 5s timer leaked (log: Unhandled Exception ... _saveResume).
  Only happened if the video had not finished (a finished video skipped the
  save). Fix: storage cached in `initState` (`_storage`), `dispose()` always
  releases the player in a `finally`, `pause()` before `dispose()`, a
  `mounted` check after `play()`, and playback now pauses when the app is
  backgrounded. VERIFIED on device: audio track gone ~1s after system Back,
  no Flutter errors (before: still `state:started` after 6+s).
- Lesson: never use `ref` in `dispose()`; and always key children of a Column
  whose siblings are conditionally removed.
- The document viewer is still the old one.

### [Fixes from first look on device: OTP overflow, country picker style, phone hints] — 2026-11-04
- Seen on the phone (user was logged out): the OTP screen showed "BOTTOM
  OVERFLOWED BY 6.7 PIXELS" with the keyboard open (my icon chip made it too
  tall). `otp_screen.dart` body is now a `SingleChildScrollView`.
- `country_code_picker.dart` button now matches the text fields (same fill,
  border color, 12px radius, 54px height, centered).
- Phone hints shortened to "10-digit number" on Log In, Sign Up and Forgot
  (the longer ones were cut off with "...").
- Forgot password screen re-checked on device after the fix: looks right.
  OTP fix is covered by the scroll change but not re-checked visually. Sign
  up, New password, Password updated and dark mode still not seen on device.
- Auth tests: still only the 1 pre-existing forgot-password failure.

### [Redesign step 3: Sign up, OTP, Forgot password, New password + new Password updated screen] — 2026-11-04
- Restyled (logic and copy untouched): `signup_screen.dart`,
  `otp_screen.dart`, `forgot_password_screen.dart`,
  `reset_password_screen.dart`. All use label-above fields (`AppTextField`
  now also takes `errorText`), theme colors instead of hard-coded red/green,
  52px buttons, back-arrow-only app bar with the headline in the body.
- New widgets: `core/widgets/app_icon_badge.dart` (tinted icon chip),
  `features/auth/widgets/password_strength_meter.dart` (visual only, never
  blocks submit).
- New screen: `password_updated_screen.dart` at public route
  `/password-updated`. A successful reset now goes there (button -> Log In)
  instead of Login + snackbar. `auth_ui_test.dart` reset-flow test updated.
- OTP boxes are now equal-width (fill the row) with rounded theme borders.
- Tests: new `test/password_strength_test.dart` (2 pass). Full suite: same 13
  failures as before, none new.
- NOT yet checked on device: the phone has a saved session, so these
  logged-out screens have not been seen. Dark mode also unchecked.
- Next: see these on the phone, then video player + document viewer.

### [Splash hold shortened from 2s to 1.5s] — 2026-11-04
- `splashMinDurationProvider` in `splash_provider.dart` is now 1500ms (was
  2000ms) at Srijit's request. Doc comment in `splash_screen.dart` updated.
- Release build reinstalled on the phone. Total launch is now roughly 0.35s
  blank + 1.5s splash + the session restore.

### [Blank startup phase measured: debug 1.6s vs release ~0.35s] — 2026-11-04
- The blank cream phase before the Flutter splash is Flutter's first frame.
  `main()` is already minimal (no awaits before `runApp`), so nothing slow to
  remove in code. Measured with `adb shell am start -W`: debug build ~1.6s,
  release build ~0.3-0.45s (3 runs each). Users get release, so the blank
  phase is short there; the long one was the debug build.
- The phone now has the RELEASE build installed (no hot reload on it; use
  `flutter run` without `--release` to go back to a debug build).

### [One splash only: native splash made blank + Flutter splash held ~2s] — 2026-11-04
- Two splashes were showing: Android's native one (logo on white) and then
  our Flutter one. Native one is now a plain cream screen with no logo
  (`values/colors.xml`, `values-night/colors.xml`, `drawable/` +
  `drawable-v21/launch_background.xml`, new `drawable/splash_empty.xml`, and
  Android 12+ `values-v31/` + `values-night-v31/styles.xml`). Dark mode uses
  `#0C120E` following the phone's dark setting.
- Flutter splash is held 2s before the session restore starts:
  `lib/features/auth/providers/splash_provider.dart`
  (`splashMinDurationProvider`, 2000ms) read in `splash_screen.dart`. When the
  duration is zero (tests) it restores immediately with no timer, since a
  pending timer broke `widget_test.dart`.
- `test/helpers/fake_auth.dart`: both auth override helpers set the duration
  to zero. Full suite: still the same 13 failures as before, none new.
- Checked on device (cold start screenshots): blank cream -> Flutter splash
  (several frames) -> Home. Not checked in dark mode or on a release build.

### [Redesign: Splash screen rebuilt to the approved design] — 2026-11-04
- `lib/features/auth/screens/splash_screen.dart`: large TFN emblem, app name,
  tagline, slim green loading bar, company line. Was just a spinner before
  (it had not been redesigned yet). Session-restore logic unchanged.
- Fixed an off-center layout found on the phone (a bare `Column` only
  shrinks to its widest child) by wrapping it in a full-width `SizedBox`.
- Checked on device by cold-launching and screenshotting: centered, matches
  the design in light mode. Not checked in dark mode.
- The splash is only shown while the session restores, so it can be brief; no
  minimum display time was added (an endless loading bar would make
  `pumpAndSettle` time out in widget tests unless handled).
- Android's own system splash (before Flutter starts) is separate and not
  restyled yet.

### [Terms & Conditions page, linked from Log In and Sign Up] — 2026-11-04
- New `lib/features/auth/screens/terms_screen.dart` (public route `/terms`,
  added to `_publicRoutes` in `app_router.dart`): scrollable terms with an
  "I Agree" button that pops `true`, back pops `null`.
- New `lib/features/auth/widgets/terms_checkbox_row.dart`: the checkbox row
  now shows "Terms & Conditions" as a link; "I Agree" on the page ticks the
  box. Used by both `login_screen.dart` and `signup_screen.dart`.
- Content is BUNDLED, DRAFT wording (no backend endpoint exists for the text;
  only `terms_version` is returned). It is NOT lawyer-reviewed: legal must
  supply the real text and the "v1.3 · 15 Jul 2026" label must match the
  backend's `terms_version`.
- Tests added in `test/auth_ui_test.dart`: link opens page + "I Agree" ticks
  the box; going back leaves it unticked. Both pass; auth file still has only
  the 1 pre-existing forgot-password failure.

### [Redesign step 2: Log In screen rebuilt + shared auth widgets] — 2026-11-04
- New shared widgets in `lib/core/widgets/`: `AppLogoHeader` (emblem + title
  + subtitle), `AppTextField` and `AppFieldLabel` (label above the field).
  `PasswordField` now uses the same label-above style.
- Logo asset: `assets/images/tfn_logo.png` (512px copy of the launcher icon,
  registered in `pubspec.yaml`).
- Theme additions in `app_theme.dart`: filled green rounded `Checkbox`,
  green pill `SegmentedButton` (was saffron-tinted), green `TextButton`.
- `login_screen.dart`: new layout (logo header, no app bar, Email/Phone
  toggle, 52px Log In button). Logic untouched. Signup, OTP, Forgot and Reset
  screens still use the old layout (only their `PasswordField`s changed).
- Tests: `test/auth_ui_test.dart` now runs each test in a tall 800x1400 window
  (`_usePhoneViewport`) because the taller layout pushed buttons off Flutter's
  default 800x600 test window. A true phone width (412) overflows because the
  test font is wider than the real fonts. Auth tests: same 1 pre-existing
  failure (forgot-password) as before.
- Checked on device: Home renders correctly in the new light theme (4 tabs,
  Courses featured). The Log In screen was NOT seen on device because the
  phone has a saved session.
- Next: Signup, OTP, Forgot, Reset, Success, Splash; then video/document.

### [Redesign step 1: logo-derived theme tokens in `app_theme.dart`] — 2026-11-04
- Approved Claude Design canvas (dark-first, light mode, full sign-in flow,
  video lesson + document reader boards) is the spec for the redesign.
- `lib/core/theme/app_theme.dart` now uses the logo palette: bull green
  primary (`#3FAE49` dark / `#2A7F35` light), saffron secondary, gold
  tertiary, cream light ground (`#F6F1E4`), green-black dark ground
  (`#0C120E`). Hanken Grotesk headings + Inter body in both modes.
- Cards: 16px radius, hairline border, no elevation, both modes. Inputs and
  buttons: 12px radius, min height 48. Nav bar indicator uses
  `primaryContainer`.
- Gain/loss colors stay separate from the brand green (`colorScheme.error`
  for losses).
- `flutter analyze`: same 2 pre-existing infos. `flutter test`: same 13
  failures as before (5 pre-existing + 8 from the paper-trading flag), no new
  ones from the theme. Not yet checked on a device.
- Geist font is no longer referenced by the theme; its pubspec entry can be
  removed later.
- Next: auth screens (login, signup, OTP, forgot/reset, success), then the
  video player and document viewer, then Home and the remaining screens.
  Screenshot/recording blocking needs a native change (decide package first).

### [Paper Trading deferred from v1 behind `kPaperTradingEnabled`] — 2026-11-04
- v1 ships as a trading-learning + community app (Courses, News, Chat, Live
  Calls, Support). Paper Trading is hidden, not deleted, via one const flag
  `kPaperTradingEnabled = false` in `lib/core/config/feature_flags.dart`.
- Gated: Market shell branch + `/market/detail`, `/wallet`, `/orders`,
  `/portfolio` routes (`app_router.dart`); Market nav item
  (`bottom_nav_bar.dart`); Market top-bar config (`top_bar_config.dart`);
  Home Virtual Trading banner, IPOs card and trading subtitle lines
  (`home_screen.dart`, Courses becomes the featured card); chat
  access-denied "Paper Trading" button (`chat_access_denied_view.dart`).
- Copy reworded when flag is off: signup subtitle, Live Calls empty state,
  `pubspec.yaml` description.
- `lib/features/trading/`, `wallet/`, `mock_data/` untouched; flip the flag
  to `true` to restore everything.
- `flutter analyze`: clean apart from 2 pre-existing deprecation infos.
  `flutter test`: 5 failures pre-existing (auth, courses x3, news); 8 NEW
  failures from the flag (shell_navigation x4, home_ui x2, market_ui,
  community_chat_ui wallet-button) — they assert the 5-tab/Market layout and
  still need skipping-when-flag-off or rewriting for 4 tabs.
- Not yet verified on a device. Live Calls is now reachable only from Home
  (its card + unseen dot) since the Market top-bar shortcut is gone.
- Before release: backend chat rule / Live Call audience must not be
  `paper_trading`; check Live Calls against store financial-advice policy;
  CLAUDE.md/REQUIREMENTS.md still describe Paper Trading as a pillar; iOS
  display name is still "Tfn".

### AGENTS.md + README.md merged into CLAUDE.md — 2026-10-12
- `CLAUDE.md` is now the single entry point. It holds the overview, stack,
  docs map, build phases, commands and coding conventions that used to be in
  `AGENTS.md`, plus the run commands from `README.md`.
  `AGENTS.md` and `README.md` were deleted.
- While merging, fixed two stale facts: Community Chat is a single global
  room wired to the real backend, not an invite-based group chat still being
  scoped. Live Calls and Support are now mentioned.
- Repointed `AGENTS.md` references in `lib/` comments, ARCHITECTURE.md,
  `docs/COMMUNITY_CHAT_GUIDE.md` and the `.claude/settings.json` reminder hook.
- Trade-off accepted: GitHub shows no README for the repo, and non-Claude
  tools that look for `AGENTS.md` (Codex, Cursor) won't find instructions.

### Guide files moved into `docs/` — 2026-10-12
- Moved the 6 feature/API guides (`FLUTTER_APP_API_GUIDE`, `COURSES_GUIDE`,
  `LIVE_CALLS_GUIDE`, `COMMUNITY_CHAT_GUIDE`, `NEWS_GUIDE`,
  `RAZORPAY_PAYMENT_GATEWAY_GUIDE`) into `docs/`. The core project docs
  (AGENTS, CLAUDE, README, REQUIREMENTS, ARCHITECTURE, PROGRESS) stay at the
  repo root, because agents and hooks read them from there.
- Updated references in `lib/`/`test/` comments, AGENTS.md, README.md,
  REQUIREMENTS.md and ARCHITECTURE.md to `docs/<FILE>.md`. Guides inside
  `docs/` still name each other by bare filename, since they're in the same
  folder. Older log entries below keep their original paths.

### Backend API guide update synced: uploaded lesson videos (CloudFront HLS) + Support `rejected` — 2026-10-12
- The backend developer sent a new `FLUTTER_APP_API_GUIDE.md`, which replaced
  the repo copy. Doc references were re-pointed at the merged guides.
- **Breaking change, §5.14a:** "Video" content no longer uses
  `external_url`. Each content item now has a `video` object
  (`processing`/`failed`/`unavailable`/`ready`). A ready video has `hls_url`,
  three CloudFront signed `cookies` (covering the whole course) and
  `expires_at` (about 3h).
  - `course_model.dart` — new `VideoStatus` enum, a `ContentVideo` model
    (`isPlayable`, `isExpired`, `httpHeaders`), `ModuleContent.video`,
    `Course.findContent()`. `ContentPayloadKind` gained `video` and
    `videoNotReady`. A not-ready video doesn't block "mark module complete",
    since there's nothing to watch.
  - `module_content_tile.dart` — a ready video opens the player. If the
    cookies have already expired, it re-fetches the course first. A not-ready
    video shows a friendly status line and a SnackBar.
  - `video_player_screen.dart` — sends the `Cookie` header with the playlist
    and every segment request via `VideoPlayerController.networkUrl(httpHeaders:)`.
    When the app resumes after the cookies expired, it re-fetches the course
    and rebuilds the player at the same position.
  - The backend suggested `better_player`. It wasn't adopted because that
    package is unmaintained and `video_player` already supports headers.
    Revisit only if a real device shows segments returning 403.
- **Support:** added the `rejected` ticket status, which the new guide lists
  in place of `closed`; `closed` is kept for older tickets. An unknown status
  now falls back to Open instead of throwing, which would have broken the
  whole ticket list.
- New `test/course_video_model_test.dart` covers all 4 video statuses, an
  unknown one, `null`, expiry, the cookie header and the support status
  parsing. 5 older UI tests (auth forgot-password, 3 courses, news) were
  already failing before this change and are unchanged.
- **Not yet verified on a device.** It needs a course with an uploaded video
  on the backend.

### Docs cleanup — merged/renamed MD files, untracked IDE junk — 2026-10-12
- **Merged** (the source files were deleted):
  - `COURSES_WORKFLOW.md` + `PHASE2_COURSES_SECTION_GUIDE.md` → `COURSES_GUIDE.md`
    (Part A = feature guide, Part B = step-by-step workflow, §B1–§B6)
  - `LIVE_CALLS_API_GUIDE.md` + `LIVE_CALLS_APP_GUIDE.md` → `LIVE_CALLS_GUIDE.md`
    (Part A keeps the API guide's section numbers; Part B = app side, §B1–§B12)
  - `COMMUNITY_CHAT_API_GUIDE.md` + `COMMUNITY_CHAT_APP_GUIDE.md` → `COMMUNITY_CHAT_GUIDE.md`
    (same Part A / Part B layout)
  - `ADMIN_CRM_NOTES.md` → `REQUIREMENTS.md` §11.1–§11.6
  - `PAPER_TRADING_FEATURES.md` → `REQUIREMENTS.md` Appendix A (A.1–A.13)
  - `CONVENTIONS.md` → `AGENTS.md` "Coding conventions"
  - `LEARNING_NOTES.md` → `ARCHITECTURE.md` "Learning notes"
- **Renamed:** `NEWS_API_APP_DEVELOPER_GUIDE.md` → `NEWS_GUIDE.md`. Git
  tracked `claude.md` in lowercase; it is now `CLAUDE.md`.
- **README.md** — replaced the Flutter boilerplate with a project intro
  and a docs map.
- **References updated** in about 30 `lib/`/`test/` doc comments, in the
  other docs, and in the `.claude/settings.json` reminder hook. Also fixed
  references that were already dead (`DESIGN.md`, `API_DOC_from_backend.md`,
  `COMMUNITY_CHAT_APP_DEV_GUIDE.md`, `DEVELOPMENT_WORKFLOW.md`). Only
  comments changed — no code logic.
- **Deleted** `TFN Project Details - Updated new.xlsx` and
  `TRADE FOR NATION Syllabus Modified.docx`. Their content is already in
  `REQUIREMENTS.md` and the courses data. Both can be restored from git
  history if needed.
- **Untracked from git** (still on disk, now gitignored): every
  `.DS_Store`, the `.idea/` folder, and `android/tfn_android.iml`.

### Community Chat access-denied view made dynamic — 2026-08-21
- Backend added a `required` field (added 21 Aug 2026) to the access-rule
  `403` on both `GET /chat/messages` and `POST /chat/messages` — one of
  `course`, `paper_trading`, `paper_trading_or_course`,
  `course_and_paper_trading` — naming exactly which rule is currently
  active. Previously there was no way to know, so the locked-out screen
  always showed both "Explore Courses" and "Paper Trading" buttons even
  when the Admin had set the room to, say, course-purchasers-only. Docs
  merged from `New Update/FLUTTER_APP_API_GUIDE.md` and
  `New Update/COMMUNITY_CHAT_APP_DEV_GUIDE.md` (now deleted) into the root
  `FLUTTER_APP_API_GUIDE.md` §5.28/§5.29 and `COMMUNITY_CHAT_API_GUIDE.md`
  §0/§3.1/§3.2.
- **`core/network/api_exception.dart`** — added a generic `body` field
  (the full decoded JSON error body) to `ApiException`, populated by
  `ApiClient._decode`. Kept generic on purpose: the shared HTTP client
  shouldn't need to know about a chat-specific field, so this is an escape
  hatch a repository can read its own endpoint-specific fields from.
- **`community_chat_repository.dart`** — new `ChatAccessRequirement` enum
  (`course`/`paperTrading`/`paperTradingOrCourse`/`courseAndPaperTrading`)
  + `_accessRequirementFromJson`, which returns `null` for a missing or
  unrecognized value rather than throwing, per the API guide's explicit
  "don't hardcode assuming the set can't grow" instruction.
  `ChatAccessDeniedException` now carries an optional `requirement`, read
  from `e.body['required']` at both 403 throw sites (`fetchBacklog`,
  `sendMessage`).
- **`community_chat_provider.dart`** — `CommunityChatState` gained
  `accessRequirement` (with a `clearAccessRequirement` copyWith flag, same
  pattern as `loadError`/`sendError`, so a stale value from an earlier
  eligibility check can't leak into a `null`-`required` recheck), set
  alongside `eligibility: notEligible` in both catch sites.
- **`chat_access_denied_view.dart`** — now takes an optional `requirement`
  and renders a message + button set tailored to it (table in
  `COMMUNITY_CHAT_APP_GUIDE.md` §8); `null` keeps the original generic
  "show both" behavior as a safe fallback.
- `flutter analyze` clean (same 2 pre-existing, unrelated deprecation
  infos); `test/community_chat_ui_test.dart` — all 21 tests pass unchanged
  (the existing access-denied test exercises the `null`/generic path,
  which is still exactly the old behavior).
- Not manually verified against a live backend with each of the four
  `required` values in this session — worth confirming on a device once
  the Admin can toggle the setting.

### Bug fix + shell back-button behavior + Home greeting variety — 2026-08-21
- **Bug fix:** `ChatAccessDeniedView`'s "Paper Trading" button used
  `context.go('/wallet')` instead of `context.push('/wallet')`. Since
  Wallet is a top-level route outside the shell, `go` replaced the entire
  navigation stack with it, leaving nothing underneath for the back button
  to return to — the reported "stuck on Wallet, had to restart the app"
  bug. Fixed by switching to `push`, matching how the top bar's own Wallet
  icon already opens it (`dynamic_top_bar.dart`).
- **New: shell back-button handling** (`main_shell_screen.dart`) — wrapped
  the shell's `Scaffold` in a `PopScope` (`canPop: false`) so Android/
  gesture back is handled directly instead of the default pop-to-nothing:
  pressing back from any tab other than Home switches to Home first;
  pressing back again while already on Home shows a "Quit TFN?"
  confirmation dialog, exiting via `SystemNavigator.pop()` only if
  confirmed. Only applies to the shell itself — a pushed top-level screen
  (Wallet, Course Detail, Profile, Support, etc.) still pops normally,
  since those sit on top of this `PopScope`, not inside it.
- **New: varied Home greeting subtitle** (`home_screen.dart`) — replaced
  the single fixed "Ready to sharpen your strategy today?" line with a
  list of 10 messages covering the app's pillars (Paper Trading, Courses,
  News, Live Calls, Community Chat). One is picked at random via
  `late final` + `Random()` when `_HomeScreenState` is first built, so it
  stays stable for the whole session (Home never gets rebuilt from
  scratch while logged in, per the shell's `IndexedStack`) and only
  changes again on the next fresh login.
- `flutter analyze` clean (same 2 pre-existing, unrelated deprecation
  infos); `flutter test` — same 5 pre-existing, unrelated failures as
  before this change (course rating/enroll tests, a stale "Forex" chip
  test, a forgot-password identifier bug) — no regressions.
- Not verified on a live device in this session — worth confirming the
  back-button behavior and the exit dialog manually before shipping.

### Support module built — 2026-08-21
- Built directly against the real backend, no dummy-data step — same
  precedent as Live Calls/Community Chat, since `FLUTTER_APP_API_GUIDE.md`
  §5.31–5.34 already documented a working, built API.
- New `lib/features/support/` feature folder:
  - `models/support_ticket_model.dart` — `SupportTicket`, `SupportTicketChannel`
    (`text`/`call`), `SupportTicketStatus` (`open`/`inProgress`/`resolved`/
    `closed`), hand-written `fromJson`, matching the project's no-codegen
    convention.
  - `repository/support_repository.dart` — `SupportRepository`/
    `ApiSupportRepository`, one method per endpoint (§5.31–5.34), mirroring
    `auth_repository.dart`'s mixed authed/unauthed-methods-on-one-interface
    shape.
  - `providers/support_tickets_provider.dart` — `StateNotifierProvider`
    for the ticket list, mirroring `news_provider.dart`'s
    isLoading/error/copyWith shape (simpler — no pagination, since a
    user's own ticket count stays small).
  - `screens/ticket_list_screen.dart`, `screens/ticket_detail_screen.dart`,
    `screens/contact_support_form_screen.dart` (raise-ticket form — one
    screen handles both the logged-in and guest flows, branching on
    `authProvider`'s status rather than a route argument), plus
    `widgets/support_ticket_tile.dart`.
  - Per REQUIREMENTS.md §10's hard constraint: the detail screen shows
    only subject/description/status/channel/contact number — no message
    thread or reply button anywhere, since the backend has no such
    endpoint by design.
- Router (`lib/core/router/app_router.dart`): added top-level `/support`,
  `/support/new`, `/support/:id` routes; added `/support/new` to
  `_publicRoutes` so the guest "Contact support" flow stays reachable
  before login.
- Top bar (`lib/features/shell/models/top_bar_config.dart` +
  `widgets/dynamic_top_bar.dart`): new `showSupport` flag, `true` on the
  same 4 tabs as Notification (Home, Community Chat, Courses, News),
  rendered immediately to Notification's left.
- Auth screens (`login_screen.dart`, `signup_screen.dart`): added a
  "Need help? Contact support" link, reachable before login, pushing
  `/support/new`.
- `flutter analyze` run clean — only 2 pre-existing, unrelated
  `deprecated_member_use` infos in `courses/widgets/exam_question_tile.dart`.
- What's mocked vs real: nothing mocked — all 4 endpoints call the real
  backend from the start.
- What's still outstanding: no widget/integration tests written yet for
  this feature; not manually verified on a live device against the real
  backend in this session.
- Next step: live-device test the guest flow (from Login/Signup) and the
  logged-in flow (raise → list → detail) end-to-end against the real API.

### Support module docs synced — 2026-08-21
- Doc sync only, no Dart code. Folded the new Support module's backend
  docs (`New Update/SUPPORT_MODULE_OVERVIEW.md` and
  `New Update/SUPPORT_API_GUIDE.md`, both dated 21 Aug 2026) into the
  root docs, then deleted that folder:
  - `REQUIREMENTS.md` — new `## 10. Support` section; old `## 10. Admin
    CRM Panel` renumbered to `## 11.`; added a "Contact support on
    Login/Signup" bullet to §1 and a "Support icon left of Notification"
    bullet to §9.
  - `ARCHITECTURE.md` — added `lib/features/support/` to the feature
    tree; added Support to the "Per-tab top bar" table (Home, Community
    Chat, Courses, News — not Market) and noted the new `showSupport`
    flag on `TopBarConfig`.
  - `FLUTTER_APP_API_GUIDE.md` — added a Support row to the "what's
    built" table and Sections 5.31–5.34 (list/raise/view tickets +
    the one unauthenticated guest endpoint in the whole backend).
  - `ADMIN_CRM_NOTES.md` — updated its `REQUIREMENTS.md section 10`
    cross-reference to `section 11`.
- What's still outstanding: everything Flutter-side — the support
  feature folder, screens, providers, repository, the guest entry point
  on Login/Signup, and the new top-bar icon are all not started.
- Next step: pick a phase to build Support in (it's not one of the 6
  numbered phases — same as Live Calls/Community Chat were before being
  pulled forward) and build Phase 1 UI first per AGENTS.md's workflow.

### [Community Chat: real backend logic built — REST backlog + pagination + private Reverb channel + moderation] — 2026-08-20
- Built the real `lib/features/community_chat/` against the final backend
  contract (`COMMUNITY_CHAT_API_GUIDE.md`), following the `live_calls/`
  repository/provider pattern per ARCHITECTURE.md, per Srijit's approved
  plan. Full write-up in the new `COMMUNITY_CHAT_APP_GUIDE.md` (mirrors
  `LIVE_CALLS_APP_GUIDE.md`'s structure) — summary here.
- **Model** (`chat_message_model.dart`): `ChatMessage` (`id`, `userId`,
  `username`, `message`, `createdAt`), `ChatBacklogPage` (cursor
  pagination), and a sealed `ChatRealtimeEvent` (`ChatMessageSent`/
  `ChatMessageHidden`/`ChatMessageUnhidden`) — the app's first sealed class.
- **Repository** (new `repository/community_chat_repository.dart`):
  `fetchBacklog`/`sendMessage`/`reportMessage`/`listenForEvents`/
  `connectionStatus`, reusing `ApiClient` and the *same* `ReverbSocketService`
  instance Live Calls already uses. Normalizes three backend quirks with no
  structured error code into typed exceptions —
  `ChatAccessDeniedException` (the fixed access-rule `403` text, shared by
  view and send), `ChatRestrictedException` (any other send-side `403` —
  muted/banned), `ChatBlockedContentException` (a `422` with no `errors`
  key) — so the provider never text-matches a server message itself.
- **Provider** (`community_chat_provider.dart`): `CommunityChatNotifier`
  mirrors `LiveCallsNotifier`'s shape (fetch → subscribe → poll-fallback →
  refresh → dispose), plus what's genuinely new here: a `403` on the first
  page (or on send) flips `eligibility` to `notEligible` and cancels/skips
  the realtime subscription entirely, per the API guide's "stop here"
  instruction; `sendMessage` returns a `bool` (clear the input vs. keep the
  text editable) instead of throwing; a mute/ban rejection sets a sticky
  `isRestricted` that never auto-clears this session (Srijit's explicit
  call — no client-side way to know when a mute expires); `loadOlder()`
  appends cursor-paginated older pages.
- **Screen/widgets**: `ChatFeedScreen` picks loading/access-denied/error/
  active states; the active feed is a `reverse: true` `ListView` (newest at
  the bottom, standard chat convention) that triggers `loadOlder()` near
  the scroll's far end. `unlock_prompt.dart` deleted, replaced by
  `chat_access_denied_view.dart` — generic copy + two buttons (Explore
  Courses / Paper Trading), since no field tells the app which specific
  requirement is missing. `message_bubble.dart`'s `isMe` is now a real
  `userId` comparison (was a fragile `senderName == 'You'` string check)
  and long-press on another user's message opens the new
  `report_message_sheet.dart`. `message_input_bar.dart`'s `onSend` is now
  `Future<bool> Function(String)`, and it gained a disabled/restricted
  visual state.
- **Cleanup**: `lib/mock_data/chat_messages.dart` deleted, per
  `CONVENTIONS.md`'s mock-data rule.
- **Tests**: new `test/helpers/fake_community_chat.dart`
  (`FakeCommunityChatRepository`, cursor-aware, with settable error
  injection for every typed exception above, plus `emitEvent`/
  `setConnected`); rewrote `test/community_chat_ui_test.dart` (17
  scenarios split between `ProviderContainer`-based notifier tests and
  full-`TfnApp` widget tests, mirroring `news_ui_test.dart`'s split) —
  replacing the old test that tapped a "Demo access" selector that no
  longer existed. Fixed a real `RenderFlex` overflow in
  `report_message_sheet.dart` (wrapped in `SingleChildScrollView`) caught
  by the new tests.
- **Every other widget test that pumps the full `TfnApp` while logged in**
  needed `communityChatOverrides()` added too, not just chat-specific ones
  — the shell's `IndexedStack` mounts `ChatFeedScreen` (and therefore
  `communityChatProvider`) the instant the shell mounts, exactly like it
  already does for `liveCallsProvider`. Updated: `auth_ui_test.dart`,
  `courses_ui_test.dart`, `home_ui_test.dart`, `live_calls_ui_test.dart`,
  `market_ui_test.dart`, `news_ui_test.dart`, `shell_navigation_test.dart`,
  `widget_test.dart`. Also fixed `home_ui_test.dart`'s Community Chat
  navigation assertion, which previously checked for the now-deleted
  "Community Chat is a course perk" text (the fake's default happy path is
  now eligible, landing on the live feed instead).
- Ran `flutter analyze` (0 new issues — same 2 pre-existing infos) and
  `flutter test` (59 of 64 pass — 5 failures, all confirmed pre-existing/
  unrelated by inspecting each exception directly: 3 in `courses_ui_test.dart`
  (a `dragUntilVisible`/`scrollUntilVisible` "Bad state: No element" and a
  ratings-star icon-codepoint mismatch — consistent with the Flutter/
  Material version drift `PROGRESS.md`'s 17 Aug entry already flagged for
  later triage), 1 in `news_ui_test.dart` (a stale "Forex" `FilterChip` —
  Forex was cut from scope long ago), 1 in `auth_ui_test.dart` (a
  forgot-password identifier-parsing assertion) — none reference chat or
  touch any file this session changed).
- `REQUIREMENTS.md` §3 and `ARCHITECTURE.md` already described this target
  shape from the prior session's doc sync; only §3's App status line and
  closing paragraph needed flipping from `Not started`/dummy-build-still-
  outstanding to `Done`. New `COMMUNITY_CHAT_APP_GUIDE.md` added, mirroring
  `LIVE_CALLS_APP_GUIDE.md`.
- NEXT: same production-Reverb-`--dart-define` gap already flagged for Live
  Calls applies here too (shared connection, shared fix); the 5
  pre-existing test failures above are worth a dedicated triage pass: same
  longer-standing items as prior entries — biometric login, remaining
  Phase 1 trading screens, client sign-off on Equity/Forex/IPO.

### [Community Chat: same-day backend revision — viewing now gated too, realtime channel now private — docs re-synced] — 2026-08-20
- A second `New Update/` delivery landed the same day as the entry directly
  below this one, superseding it before any Flutter code was written against
  it — a full rewrite of `COMMUNITY_CHAT_APP_DEV_GUIDE.md` (with a new
  migration section describing three same-day stages: public+open →
  send-gated → view-and-realtime-gated) and further edits to
  `FLUTTER_APP_API_GUIDE.md` §1/§5.27/§5.28/§10/§11.
- **The core change, confirmed by Srijit:** "a user cannot see the chat if he
  doesn't have access to write [to] the chat" — viewing and sending are now
  gated by the exact same Admin-configurable rule (still defaults to open),
  not just sending as the prior entry described. `GET /chat/messages` can
  now return a `403` "not eligible to view," identical in shape to the
  existing send-side `403`.
- **Consequently, the realtime channel changed from public to private**:
  `community-chat.global` → `private-community-chat.user.{your_user_id}`,
  now requiring the same `/broadcasting/auth` handshake Live Calls' private
  channel already needs — a public channel could never have enforced a
  view-gate, since nothing stops a client from just connecting to it
  directly.
- **Caught and corrected one internal contradiction in the delivered docs:**
  `FLUTTER_APP_API_GUIDE.md`'s §1 status-table cell for Community Chat said
  "viewing is never affected," directly contradicting the new §5.28 `403`
  case and the entire §11 rewrite (both explicitly say viewing is now
  gated) — almost certainly a stale copy-paste leftover from the mid-day
  send-only-gated stage. Srijit confirmed the correct behavior is that
  viewing is gated, so this cell was corrected rather than copied verbatim
  when merging.
- Docs updated to match: `COMMUNITY_CHAT_API_GUIDE.md` fully overwritten
  with the new standalone guide; `FLUTTER_APP_API_GUIDE.md` gained the
  corrected status-table wording, a new §5.28 `403` case + updated intro
  callout, a new "no rate limit" line on §5.27, a substantially expanded §10
  connection-details section (concrete key/host/port/scheme table, a "never
  embed the secret" note, an 18 Aug 2026 Reverb-in-production incident
  postmortem, and a browser-console verification snippet — shared
  infrastructure Chat's now-private channel also depends on), and a full
  §11 rewrite (public → private channel, updated recommended flow, new
  "what a 403 means" closing note); `REQUIREMENTS.md` §3's confirmed-behavior
  bullets corrected (view+send share one gate; realtime channel is private
  per-user, mirroring Live Calls) without touching the still-valid mute/ban/
  hide/unhide/report/word-list points or the groups-based history block;
  `ARCHITECTURE.md`'s three Community Chat notes tightened to say the
  channel is private per-user (the literal `live_calls/repository/` shape),
  not just "reuses the same Reverb server." `New Update/` deleted again.
- **Still no Flutter code touched** — fortunate timing, since the prior
  entry's docs-only choice meant there was nothing built against the now-
  outdated public-channel model to unwind. The outstanding rebuild
  (repository/provider/screen wiring, the `chat_feed_screen.dart`
  hardcoded-`locked` regression, the stale `community_chat_ui_test.dart`,
  and a phase-number assignment) is unchanged from the prior entry's
  description, just now against the corrected contract.

### [Community Chat: real backend contract arrived and docs synced — no Flutter code touched] — 2026-08-20
- Backend dev dropped `New Update/COMMUNITY_CHAT_APP_DEV_GUIDE.md` (a
  standalone chat-only guide) and an updated `FLUTTER_APP_API_GUIDE.md`
  (adding §5.28–5.30 + §11, otherwise identical to the root copy) — the
  first real backend contract Community Chat has ever had.
- The delivered contract differs from REQUIREMENTS.md §3's original
  client-ask in ways worth flagging explicitly: **viewing is never gated**
  (any logged-in user can always read `GET /chat/messages`, not just course
  purchasers); **sending is gated by an Admin-configurable rule**
  (course purchase and/or Paper Trading subscription) that **defaults to
  open**, not a hard course-purchase requirement; **moderation is mute/ban
  (temporary w/ expiry, or permanent) + hide/unhide + a report endpoint +
  block/redact word lists**, not the original "delete message" /
  "block-unblock user" framing; and **delivery is genuine real-time**
  (Laravel Reverb, the same connection Live Calls already uses), not the
  "poll every second" approach the original ask left unconfirmed.
- Docs updated to match:
  - `New Update/COMMUNITY_CHAT_APP_DEV_GUIDE.md` relocated to the repo root
    as `COMMUNITY_CHAT_API_GUIDE.md`, mirroring the existing
    `LIVE_CALLS_API_GUIDE.md` precedent instead of discarding it despite its
    own "share-and-discard" framing.
  - Root `FLUTTER_APP_API_GUIDE.md` gained §5.28–5.30 (chat backlog/send/
    report) and §11 (chat realtime), and its §1 status table's Community
    Chat row flipped from "Not started/Not built yet" to "Complete" on both
    the Admin and App API sides.
  - `REQUIREMENTS.md` §3 rewritten to the real contract above; the original
    client-ask is preserved in a collapsed `<details>` history block, same
    pattern already used for §5a's superseded Live Calls pivot.
  - `ARCHITECTURE.md`'s Community Chat notes (folder-tree comment, the
    `repository/` layer rationale, and the "Exception: Community Chat"
    smooth-swap callout) updated to say the transport question is resolved
    (REST backlog + reuse of `core/realtime/`'s existing Reverb service,
    same as Live Calls) — the remaining "not a smooth swap" caveat is now
    specifically about moderation state (mute/ban, hidden/unhidden
    messages) needing real backend state, not about polling-vs-WebSocket
    ambiguity.
  - `New Update/` deleted once both its files were fully absorbed above.
- **No Flutter code touched this pass — docs only.** `lib/features/community_chat/`
  is unchanged, so two known issues remain outstanding for the actual
  rebuild: `chat_feed_screen.dart` still hardcodes `const access =
  ChatAccess.locked;` (the Blocked/Active states are unreachable through the
  UI, despite `_ActiveFeed`/`_BlockedState` still being fully implemented in
  that file), and `community_chat_ui_test.dart` is already failing because it
  still exercises a "Demo access" `SegmentedButton` that no longer exists.
  The real rebuild — repository/provider/screen wiring against §5.28–5.30/§11,
  fixing both of the above, and a phase-number assignment — is unblocked now
  that the contract exists, but deferred to a future session.

### [Live Calls: production Reverb incident synced from backend + app-side polling fallback shipped] — 2026-08-18
- Backend team delivered an updated `LIVE_CALLS_API_GUIDE.md` documenting an
  18 Aug 2026 production incident: an admin-posted Live Call never arrived
  in realtime. Root causes were all backend-side and are now fixed — Reverb
  wasn't supervised in production (`docker/entrypoint.sh` never started it),
  nginx had no route to it, and `REVERB_APP_KEY`/siblings were never set in
  the production environment. The backend also confirmed real production
  Reverb connection values (`host: tradefornation.tech`, `port: 443`,
  `scheme: https`) — see the updated guide's new §6.2a for the full trace.
- The write-up flagged that **the app can't work yet even with the backend
  fixed**, for two already-known app-side gaps (`LIVE_CALLS_APP_GUIDE.md`
  §11): (1) a real build must actually pass the production values via
  `--dart-define` — `reverb_config.dart` was already fully overridable, this
  is a build-command discipline issue, not a code fix, so just documented
  the concrete flags in §11 for the next release build; (2) no polling
  fallback existed for when the socket can't connect — this one is a real
  code gap, now fixed.
- **Polling fallback implemented**: `ReverbSocketService` gained a
  `connectionStatus` stream (`reverb_socket_service.dart`, driven by
  `pusher_client_socket`'s `onConnectionStateChange`), threaded through
  `LiveCallsRepository`/`ApiLiveCallsRepository`. `LiveCallsNotifier`
  (`live_calls_provider.dart`) now polls `GET /live-calls` every 60s while
  disconnected, and does one final fetch + cancels the timer the moment the
  socket reconnects (`LIVE_CALLS_API_GUIDE.md` §6.2a point 5 / §6.6 step 5).
- `test/helpers/fake_live_calls.dart` gained `setConnected()` to drive the
  fake's `connectionStatus`; `live_calls_ui_test.dart` gained a scenario
  covering the poll-while-down / stop-on-reconnect behavior.
- Root `LIVE_CALLS_API_GUIDE.md` replaced with the backend team's updated
  version; `LIVE_CALLS_APP_GUIDE.md` §4/§6/§10/§11 updated to match the
  shipped code. Verification: `flutter analyze` (0 new issues) and
  `flutter test test/live_calls_ui_test.dart` (all 5 scenarios pass).

### [Courses: gate module completion on actually consuming content; category-chip contrast fix] — 2026-08-17
- **Module completion gating.** Previously a course module's "mark
  complete" checkbox (`module_section.dart`) was tappable the instant the
  screen loaded — no requirement to have opened a single video/PDF/note
  inside it — and the "Mark module complete" button shown inside the
  video/document viewer screens had an explicit comment disclaiming
  end-of-playback detection as unnecessary. Srijit asked for full
  watch/read gating (not just "opened it once").
- New `CourseModule.allContentConsumed(Set<int> consumedContentIds)`
  extension (`course_model.dart`) — true once every openable content item
  (`payloadKind != none`, which already excludes locked items and
  unlinked Quiz placeholders) has its id in the set; vacuously true for a
  module with nothing openable at all.
- `CourseDetailState` gained `consumedContentIds` (a plain in-memory
  `Set<int>` — the backend has no concept of this) and
  `CourseDetailNotifier.markContentConsumed(int contentId)`.
- **Video** (`video_player_screen.dart`): added a `VideoPlayerController`
  listener checking the package's own `VideoPlayerValue.isCompleted` field
  (confirmed by reading the installed `video_player` source — it already
  computes exactly "position == duration" internally, no custom detection
  needed), latched with a one-way `_hasFinished` flag since `isCompleted`
  itself reverts to `false` the moment the user seeks away from the end.
- **PDF** (`document_viewer_screen.dart`): wired `PDFView`'s
  `onPageChanged: (page, total)` callback (verified against the installed
  `flutter_pdfview` source — 0-based `page`, so the last page is
  `total - 1`), same one-way-latch pattern.
- **Notes**: no scroll/playback concept exists for plain text, so opening
  the bottom sheet at all counts as consumed — recorded immediately in
  `module_content_tile.dart` (now a `ConsumerWidget`) before showing it.
- `CourseContentArgs` gained a `contentId` field so the video/document
  screens know which specific content item to report back on.
- `ModuleSection` shows a small hint ("Open every video/PDF below to
  unlock...") under the module description while gated; `course_detail_screen.dart`
  wires both the checkbox's `onMarkComplete` and this hint off the same
  `allContentConsumed` check. `MarkModuleCompleteButton` (shown inside the
  video/PDF screens) got the identical gate, with an `hourglass` icon +
  "Finish this module to unlock" label while blocked.
- **Category chip selected-text contrast fix**, applied identically to
  `course_category_chips.dart` and `news_category_chips.dart`: the
  selected chip's text was `colorScheme.onSurface`, chosen specifically
  because the code comment claimed it "adapts" — but the chip's actual
  `primaryContainer` fill is a mid-dark green in light mode and a bright
  green in dark mode (the *opposite* of what `onSurface` assumes), so the
  old choice was actually backwards contrast in both themes. Switched to
  `colorScheme.onPrimaryContainer`, Material's own token for exactly this
  fill/text pairing — light text in light mode, dark text in dark mode,
  per Srijit's ask.
- Tests: fixed `courses_ui_test.dart`'s "marking a module complete" test,
  which broke because it tapped the checkbox with zero content consumed —
  updated it to assert the checkbox starts disabled (plus the hint text),
  then call `markContentConsumed` via the container (exercising real video
  playback isn't practical in a widget test) before tapping. Added a new
  `CourseModule.allContentConsumed` unit-test group covering both the
  gated-video case and the vacuously-true locked-content case.
- Ran `flutter analyze` (0 new issues) and `flutter test` (47 total now,
  same 6 pre-existing failures as every prior entry).
- NEXT: no client-side "opened but didn't finish" indicator exists yet
  (e.g. a partial-progress badge on a still-open video) — out of scope for
  this pass, flagging in case Srijit wants that polish later.

### [Haptic Feedback: switched to a 3-way System/On/Off selector] — 2026-08-17
- Srijit asked for the same System/Light/Dark `SegmentedButton` shape as
  the theme toggle, defaulting to System, instead of the plain on/off
  `Switch` from earlier today.
- `haptics_storage.dart` now owns a `HapticsMode` enum (`system`/`on`/`off`)
  and `HapticsStorage.saveMode`/`readMode` (renamed from the bool-based
  `saveEnabled`/`readEnabled` — no migration shim added, this hadn't
  shipped yet). `haptics_provider.dart`'s `HapticsNotifier` is now
  `StateNotifier<HapticsMode>` (`hapticsModeProvider`, default
  `HapticsMode.system`), with a derived `Provider<bool>`
  (`hapticsEnabledProvider`, `true` unless `off`) so `bottom_nav_bar.dart`
  didn't need to change at all.
- **`system` and `on` are deliberately identical in code** — documented at
  length on `hapticsEnabledProvider` and in REQUIREMENTS.md §9, since it's
  the same reasoning as the original design, just now expressed as an
  explicit third option instead of collapsed away: there's no cross-platform
  Flutter API to read the phone's own system haptics setting and pre-empt
  the call, so both options just make the call and let the OS decide.
- `_HapticsToggle` on the Profile screen replaced its `Switch` with a
  `SegmentedButton<HapticsMode>` (System/On/Off, icons
  smartphone/vibration/block) — same structure as `_ThemeModeSelector`
  right above it.
- Tests: `fake_haptics.dart`'s `FakeHapticsStorage` now tracks a `mode`
  instead of a bool; `profile_ui_test.dart` asserts the segmented button's
  selection instead of a switch value; `shell_navigation_test.dart` gained
  a third case confirming the explicit `on` setting behaves the same as
  the default `system` one.
- Ran `flutter analyze` (0 new issues) and `flutter test` (39 total now,
  same 6 pre-existing failures as every prior entry).

### [Live Calls unseen badge + tab-switch haptic feedback (with a Profile toggle)] — 2026-08-17
- **Live Calls unseen-call badge**: `LiveCallsState` gained a `hasUnseenCall`
  flag, set `true` in `LiveCallsNotifier._subscribeRealtime` whenever a
  realtime `.live.call.posted` event arrives, and cleared by a new
  `markSeen()` method. `LiveCallsScreen` is now a `ConsumerStatefulWidget`
  so it can call `markSeen()` from `initState` (deferred one frame via
  `WidgetsBinding.instance.addPostFrameCallback`, since it mutates a
  provider that something else's build may be mid-way through). The badge
  itself renders via Flutter's built-in `Badge` widget, wrapped around the
  icon in two places: `QuickActionBlock` (new `showBadge` param, used by
  Home's Live Calls tile) and `DynamicTopBar`'s Market-tab Live Calls
  shortcut icon (added last session).
- **Tab-switch haptics**: new `core/haptics/` — `HapticsNotifier` (defaults
  enabled) persisted via new `core/storage/haptics_storage.dart`, same
  shape as `theme_storage.dart`/`theme_mode_provider.dart`.
  `bottom_nav_bar.dart` (`ConsumerWidget` now) plays
  `HapticFeedback.selectionClick()` — the lightest one Flutter exposes —
  on every Home/Chat/Market/Courses/News tab switch, gated on this
  provider. **No separate "on/off/system" 3-way toggle was needed**: the
  platform's own haptic call already silently respects the phone's
  system-level haptics/vibration setting, so a plain on/off switch already
  gets "follow system" for free when left on — off is purely an
  app-specific override. Added a `_HapticsToggle` `Switch` to the Profile
  screen, right under the existing theme selector.
- **Found and fixed a real race condition while testing this**: initially
  `BottomNavBar` only `ref.read` the haptics provider inside the tap
  handler. Since nothing else in the tree ever `watch`es it, that first
  read happened cold — before `HapticsNotifier`'s async `_restore()` (a
  storage read) had resolved — so the very first tab tap after app launch
  would always use the pre-restore default regardless of the user's saved
  choice. Fixed by having `BottomNavBar.build()` `ref.watch` the provider
  (same "keep a global provider warm from a persistently-built widget"
  fix already applied to `liveCallsProvider` via `HomeScreen`/`DynamicTopBar`
  last session).
- Tests: extended `live_calls_provider`'s state machinery, added
  `test/profile_ui_test.dart` (haptics toggle default/persist/reload) and
  `test/helpers/fake_haptics.dart`; extended `home_ui_test.dart` (badge
  appears on a realtime event, clears once the feed is opened, visible on
  both Home and the Market shortcut) and `shell_navigation_test.dart`
  (records real `HapticFeedback.vibrate` platform-channel calls via a mock
  handler to confirm the tick fires when enabled and stays silent when off).
- **Also had to add `liveCallsOverrides()` to several existing widget
  tests** (`market_ui_test.dart`, `courses_ui_test.dart`, `news_ui_test.dart`,
  two flows in `auth_ui_test.dart`) that pump the full `TfnApp` and land on
  Home — Home now unconditionally watches `liveCallsProvider` for the
  badge, so any test reaching Home without overriding it was hitting the
  real network/socket and failing with a Pusher "channel not initialized"
  exception + a leftover reconnect timer once the tree got disposed. This
  was a genuine regression caught by re-running the full suite after this
  change, not something the new tests alone would have surfaced.
- Ran `flutter analyze` (0 new issues) and `flutter test` (38 total now,
  same 6 pre-existing failures as every prior entry — confirmed identical
  file/test names, no new ones).

### [Market top bar: Live Calls quick-access shortcut] — 2026-08-17
- Added a Live Calls icon button to the shell's top bar, Market tab only,
  immediately left of Wallet — a quick way to jump to the feed without
  going back through Home's quick-action grid.
- `shell/models/top_bar_config.dart`: new `TopBarConfig.showLiveCallsShortcut`
  flag, set only on the Market tab's config (index 2, alongside `showWallet`).
- `shell/widgets/dynamic_top_bar.dart`: renders the new icon
  (`Icons.campaign_outlined`, tooltip "Live Calls") before the Wallet
  `IconButton` in the `actions` list when the flag is set, pushing
  `/live-calls` — the same top-level route Home's quick action already uses.
- Updated REQUIREMENTS.md's Navigation Structure top-bar table and
  ARCHITECTURE.md's "Per-tab top bar" table to list the new icon.
- Tests: extended `shell_navigation_test.dart` to assert the shortcut only
  appears on Market and that tapping it opens the real Live Calls screen
  (added `liveCallsOverrides()` to that test's provider overrides, same
  fake repository pattern as `home_ui_test.dart`).
- Ran `flutter analyze` (0 new issues) and `flutter test` (same 32/38 —
  the 6 pre-existing failures noted in the entry below, unchanged).

### [Live Calls: real backend wiring — REST backlog + first WebSocket (Reverb) integration] — 2026-08-17
- Built the real `lib/features/live_calls/` feature per `LIVE_CALLS_API_GUIDE.md`,
  replacing every `AdminMessage`-era file (model/provider/screen/widget) and
  deleting `mock_data/live_call_messages.dart` — this is real logic now, not
  Phase 1 dummy data.
- New `LiveCall` model (`models/live_call_model.dart`) with the full ~19-field
  shape (symbol/exchange/segment/time_frame/action/entry/target/stop-loss/
  strike/option_type/expiry/risk_level/description/chart_image_url/audience/
  validity/status/published_at) plus fixed-list enums for segment/time_frame/
  action/option_type/audience/validity_type/status — `risk_level` stays a
  plain nullable `String` on purpose (admin-manageable, not a fixed enum,
  per the guide's own warning).
- New `ApiLiveCallsRepository` (`repository/live_calls_repository.dart`):
  `fetchBacklog()` hits `GET /live-calls` via the existing `ApiClient`;
  `listenForNewCalls()` opens a private Reverb channel
  (`live-calls.user.{id}`) and maps `.live.call.posted` events through the
  same `LiveCall.fromJson` parser — one model serves both delivery paths,
  as the guide recommends.
- **First WebSocket dependency in this app.** Tried the official
  `pusher_channels_flutter` first, but its `init()` only accepts Pusher
  Cloud's `apiKey`/`cluster` — no host/port override for a self-hosted
  server, confirmed by reading its actual source (no `host`/`wsPort`
  parameter exists as of 2.6.0). Switched to `pusher_client_socket`
  (0.0.7) instead, which has an explicit `PusherOptions(host, wsPort,
  wssPort, encrypted, authOptions: PusherAuthOptions(endpoint, headers))`
  shape built for exactly this (self-hosted Reverb/Laravel WebSockets) —
  verified against its actual installed source in `.pub-cache`, not just
  its docs, before writing any code against it.
- New `lib/core/realtime/`: `reverb_config.dart` (key/host/port/encrypted,
  same `--dart-define` override pattern as `ApiConfig.baseUrl`, defaulting
  to the guide's local-dev values) and `reverb_socket_service.dart`
  (`ReverbSocketService` interface + `PusherReverbSocketService`, wrapping
  `pusher_client_socket`'s callback API as a `Stream`, same "wrap a
  third-party SDK" shape as `core/payments/razorpay_checkout_service.dart`).
  Deliberately generic (not Live-Calls-specific) since §9 of the guide says
  Community Chat will reuse this same Reverb server later.
- New `LiveCallsNotifier` (`providers/live_calls_provider.dart`): fetches
  the backlog once, then opens the realtime subscription and prepends any
  new call — matches §6.6's recommended flow. **No client-side access
  gate anymore** — the old `liveCallsAccessProvider` (hardcoded
  `false`) and its `_LockedState` screen are gone; the backend's per-call
  `audience` field means an ineligible user simply never receives a given
  call, so the feed just renders whatever it gets (including empty).
- New `LiveCallCard` widget rendering the full structured shape (BUY/SELL
  badge, segment/time-frame/strike/expiry tags, entry/target/stop-loss,
  risk level, description, optional chart image, status + published time).
- Added the `pusher_client_socket` dependency (`flutter pub add`, pulling
  in `pinenacl`/`web_socket_client` transitively).
- Tests: rewrote `test/live_calls_ui_test.dart` (backlog rendering, empty
  state, error + retry, realtime prepend via a test-controlled stream) and
  added `test/helpers/fake_live_calls.dart` (`FakeLiveCallsRepository`,
  mirroring `fake_news.dart`'s shape). Updated `home_ui_test.dart`'s Live
  Calls navigation assertion, which previously checked for the now-deleted
  "Live Calls Locked" text.
- Ran `flutter analyze` (0 new issues — same 2 pre-existing infos) and
  `flutter test` (32 of 38 pass — 6 failures, all confirmed pre-existing by
  running the exact same files against a stashed pre-change baseline before
  and after: the known `auth_ui_test.dart` "Forgot password by email..."
  failure, plus `community_chat_ui_test.dart`, `news_ui_test.dart`, and 2
  more in `courses_ui_test.dart` — none touch Live Calls and all fail
  identically with the new code stashed out, so this is pre-existing
  environment drift, not a regression from this change).
- NEXT: get real Reverb production connection values (key/host/port) from
  the backend team — `reverb_config.dart` currently only has the guide's
  local-dev defaults; on-device verification of the realtime path once a
  real Reverb server is reachable; the other 6 pre-existing test failures
  are worth a dedicated triage pass (likely a Flutter/Material version
  drift — several packages show newer versions available per `flutter pub
  add`'s output). Same longer-standing items as prior entries — biometric
  login, remaining Phase 1 trading screens, client sign-off on
  Equity/Forex/IPO.

### [Docs merge: Live Calls backend rebuild — structured trading calls + first WebSocket] — 2026-08-17
- Srijit dropped two backend handoff docs into a new `New Update/` folder: an
  updated `FLUTTER_APP_API_GUIDE.md` and a new standalone
  `LIVE_CALLS_API_GUIDE.md` — merged the guide's diff into the root copy
  (§1's status table, new §5.27, new §10), moved the standalone guide to the
  repo root, and deleted the folder (same pattern as the 2026-08-12 and
  2026-08-13 doc merges).
- **The backend has completely rebuilt Live Calls**, replacing the 08 Aug
  2026 "admin posts a header + description" pivot: it's now a structured
  trading-call feed (symbol, exchange, segment, time frame, buy/sell action,
  entry/target/stop-loss, optional risk level/description/chart image,
  optional Options/Futures-only fields, validity window, a 5-value outcome
  status) delivered via `GET /live-calls` (backlog) plus **this app's first
  real-time WebSocket connection** — Laravel Reverb, Pusher-protocol,
  private channel `live-calls.user.{id}`, event `.live.call.posted`.
- **Access gating is now formally resolved**: each call carries a
  server-computed `audience` (`all` / `paper_trading` / `course` /
  `paper_trading_or_course`) — no wallet-top-up condition exists in the real
  model, resolving REQUIREMENTS.md's old Open Question #5.
- Updated `REQUIREMENTS.md` §5a to describe the new design (old 08-Aug
  pivot kept collapsed underneath for history) and resolved Open Question
  #5. Updated `ARCHITECTURE.md`'s `live_calls/` tree entry to flag that
  `AdminMessage`/`admin_message_card.dart`/the provider are now stale
  against the real `LiveCall` shape, and that the eventual rebuild will need
  a new WebSocket dependency (e.g. `pusher_channels_flutter`, not yet in
  `pubspec.yaml`) and a repository combining REST + socket.
- **This was a docs-only pass** — confirmed with Srijit. No `lib/` changes,
  no new dependency added, no rebuild of the existing
  `lib/features/live_calls/` model/provider/screen/widget. `flutter analyze`/
  `flutter test` not needed since no Dart code changed.
- NEXT: assign a logic phase for Live Calls (currently still "logic phase
  TBD") and, once assigned, rebuild `lib/features/live_calls/` — new
  `LiveCall` model, `pusher_channels_flutter` dependency, a repository
  combining `GET /live-calls` with the Reverb socket per
  `LIVE_CALLS_API_GUIDE.md` §6, and updated dummy data for any remaining
  Phase 1 work in the meantime. Same longer-standing items as prior entries
  — biometric login, remaining Phase 1 trading screens, client sign-off on
  Equity/Forex/IPO.

### [Phase 3: Courses — real Razorpay purchase + free self-enroll; Certificates reject status] — 2026-08-13
- Srijit dropped three backend handoff docs into a new `XXX_new_change/`
  folder: an updated `FLUTTER_APP_API_GUIDE.md`, `PHASE2_COURSES_SECTION_GUIDE.md`,
  and `RAZORPAY_PAYMENT_GATEWAY_GUIDE.md` — merged the guide into the root
  copy, moved the two new guides to the repo root, and deleted the folder
  (same pattern as the earlier V2 guide merge).
- **Free vs. paid courses**: every course now returns a server-computed
  `is_free` boolean (`Course.isFree` — always branch off this, never
  `price == 0` client-side, per the guide's own warning). Free courses
  self-enroll via `POST /courses/{id}/enroll` (§5.21), no payment; priced
  courses go through a real two-step Razorpay flow: `POST
  /courses/{id}/purchase` (§5.22, creates an order) → Razorpay Checkout →
  `POST /course-purchases/{id}/verify` (§5.23).
- Replaced `CourseDetailNotifier.mockPurchase()` (a local-only optimistic
  patch, since no purchase endpoint existed before this) with real
  `enroll()` and `purchase()` methods in `course_detail_provider.dart`. New
  `CourseDetailState.isPurchasing`/`purchaseError` fields — a user
  cancelling Checkout is treated as a quiet no-op (no error shown), a real
  failure surfaces `purchaseError`.
- New `lib/core/payments/razorpay_checkout_service.dart` (mirrors
  `lib/core/otp/otp_provider_service.dart`'s interface + real-impl +
  Riverpod-provider shape): wraps the `razorpay_flutter` plugin's
  callback-based `Razorpay` class in a `Future`-returning
  `RazorpayCheckoutService.checkout()`, with a `RazorpayCheckoutResult`
  that distinguishes success / user-cancelled / real-failure. Added the
  `razorpay_flutter` (1.4.5) dependency.
- `course_repository.dart`: added `enrollFree`, `purchaseCourse`,
  `verifyPurchase` to `CourseRepository`/`ApiCourseRepository`, removed the
  now-stale "no purchaseCourse method" doc comment. New
  `CoursePurchaseOrder` model in `course_model.dart` for the purchase
  endpoint's response shape (nullable `orderId` signals "already has
  access, nothing to check out" per the guide).
- `course_detail_screen.dart`'s `_BuyButton` now branches on `course.isFree`
  ("Enroll — Free" vs. "Buy Course — ₹X"), shows a spinner while
  `isPurchasing`, and surfaces `purchaseError` inline. `course_card.dart`
  shows a "Free" label instead of "₹0".
- **Certificates**: `GET /certificates` (§5.11) changed — Revoke/Reissue
  are gone; a still-pending certificate can now be **rejected** by an admin
  (with a `rejection_reason`), and rejected rows now appear in this list
  (previously only approved rows were ever returned). `Certificate.issuedAt`/
  `approvedAt`/`fileUrl` are now nullable, added `status`/`rejectionReason`.
  `certifications_screen.dart`'s tile renders a rejected certificate
  distinctly (its reason, no tap action, no file) instead of assuming every
  row is an approved, downloadable one.
- Tests: added `testFreeCourse`/`testFreeCourseDetail`/`testRejectedCertificate`
  fixtures and `enrollFree`/`purchaseCourse`/`verifyPurchase` fakes to
  `test/helpers/fake_courses.dart`; new `test/helpers/fake_payments.dart`
  (`FakeRazorpayCheckoutService`, mirroring `FakeOtpProviderService`).
  Rewrote the old "buying a course" widget test for the new async
  purchase+verify flow (using the fake checkout service, not the real SDK —
  can't run in `flutter test`), added a free-enroll widget test, and
  replaced the old `mockPurchase` provider-level test with `enroll`/
  `purchase` ones (including a cancelled-checkout case). Added a mixed
  approved/rejected case to `certifications_ui_test.dart`.
- Ran `flutter analyze` (0 new issues — same 3 pre-existing infos/warnings
  unrelated to this change) and `flutter test` (35 of 36 pass — same
  pre-existing, unrelated `auth_ui_test.dart` "Forgot password by email..."
  failure flagged in every session since it first appeared).
- **Confirmed with Srijit: Paper Trading's parallel subscription-payment
  flow** (same guide, §5.24–5.26 — `/paper-trading/subscribe` +
  `/paper-trading/subscriptions/{id}/verify`, structurally identical to the
  course-purchase flow) **is explicitly out of scope for this pass** — Paper
  Trading is Phase 5 and hasn't started; only Courses was wired up now.
- **Not yet done** (needs Srijit + the connected device): real Razorpay
  credentials are still pending from the client, so the backend runs the
  Stub gateway — free enroll is fully testable end-to-end today, but tapping
  "Buy Course" will hand the Razorpay Checkout SDK a stub (non-`rzp_...`)
  key and is expected to fail to open correctly; that's a backend-side gap,
  not an app regression. Also worth an on-device check of the Purchased
  Courses tab against the course Srijit already manually enrolled via the
  Admin panel, now that `Course.fromJson` requires `is_free` in the response.
- NEXT: on-device verification per the above; real Razorpay credentials
  from the client before the paid flow is truly end-to-end testable; a
  Paper Trading subscription pass once Phase 5 starts; same longer-standing
  items as prior entries — biometric login, remaining Phase 1 trading
  screens, client sign-off on Equity/Forex/IPO.

### [Phase 3: Courses logic — real API wiring, exams, certificates, video/PDF playback] — 2026-08-12
- Merged the backend's updated `FLUTTER_APP_API_GUIDE_V2.md` (Courses/Exams/
  Certificates endpoints, §5.12–5.20 + §9) into `FLUTTER_APP_API_GUIDE.md`
  and deleted the V2 file — single source of truth again. Resolved
  REQUIREMENTS.md's Open Question #2 (per-module vs. final exam): confirmed
  one Final Exam per course, no more per-module exams going forward.
- Rewrote `features/courses/models/course_model.dart` with real `fromJson`
  parsing (`Course`, `CourseCategory`, `CourseModule`, `ModuleContent`,
  `CourseExam`, `ExamQuestion`/`ExamOption`/`ExamAnswer`/`ExamAttempt`,
  `Certificate`) — ids are now `int` (were `String`), and `ModuleContent`
  gained a `payloadKind` getter (link/document/notes/none) derived from
  which payload field is populated, per the API doc's explicit warning not
  to switch on the open-ended `content_type` string.
- New `repository/course_repository.dart` (`CourseRepository` +
  `ApiCourseRepository`), mirroring `auth_repository.dart`/`news_repository.dart`'s
  shape — one method per endpoint. No `purchaseCourse` method: no such
  endpoint exists yet (blocked on payment gateway credentials, same gap
  Paper Trading's subscription flow has).
- Rewired providers: `courses_provider.dart` (real paginated feed with
  debounced server-side search — Courses' `?q=` is real, unlike News'
  client-side-only search), new `course_categories_provider.dart`,
  `course_detail_provider.dart` (fetch/rate/completeModule/mockPurchase),
  `course_exams_provider.dart`, `exam_attempt_provider.dart`, and a rewritten
  `certificates_provider.dart` (`.autoDispose`, since there's no push
  notification for admin approval — polls on natural refresh points per
  `COURSES_WORKFLOW.md`).
- Screens: `courses_screen.dart` (server search/filter, ID-based nav),
  `course_detail_screen.dart` (real progress/rating/exam section, dropped
  the old Ratings & Reviews list — no such endpoint exists, only an
  aggregate rating + a write-only rate action), new `exam_screen.dart`
  (`/exams/:id`), new `video_player_screen.dart` (`video_player` + `chewie`,
  HLS via CloudFront/MediaConvert) and `document_viewer_screen.dart`
  (`flutter_pdfview`, also reused for certificate PDFs), rewritten
  `certifications_screen.dart` (real `GET /certificates` data).
- Router: Courses detail route moved from `state.extra`-passed `Course`
  objects to ID-based `/courses/:id` (always re-fetches fresh
  `has_access`/progress); new top-level `/exams/:id`,
  `/course-content/video`, `/course-content/document` routes.
- "Buy Course" stays a local, session-only optimistic mock (`hasAccess`
  patched on both the detail state and the shared feed list) — Razorpay is
  explicitly *not* wired this pass, since there's no backend order-create/
  verify endpoint to call yet.
- Deleted `mock_data/courses.dart`, the old `courses_filter_provider.dart`,
  and the old single-level `module_tile.dart` (replaced by
  `module_section.dart` + `module_content_tile.dart`, since completion is
  per-module now, not per content item).
- Rewrote `test/courses_ui_test.dart` and `test/certifications_ui_test.dart`
  against a new `test/helpers/fake_courses.dart` (`FakeCourseRepository`,
  mirroring `fake_news.dart`'s shape). Found and fixed two real bugs during
  this: (1) `CertificatesNotifier.fetch()` could crash with "used after
  dispose" — `.autoDispose` + `ExamAttemptNotifier`'s invalidate-on-pass
  recreates-then-disposes it when unwatched, now guarded with `mounted`
  checks; (2) the Certifications empty state had no `RefreshIndicator` at
  all, so a user with zero certificates could never pull-to-refresh to
  check again — fixed. Also added `coursesOverrides()` to
  `test/home_ui_test.dart`, which previously hit the real (mocked-400 in
  tests) network path for its Certifications quick-action check.
- Ran `flutter analyze` (0 issues, 2 pre-existing `deprecated_member_use`
  infos from `RadioListTile.groupValue` unrelated to this change) and
  `flutter test` (31 of 32 pass — same pre-existing, unrelated
  `auth_ui_test.dart` failure noted in earlier entries).
- NEXT: Razorpay purchase integration once the backend adds order-create/
  verify endpoints; the Home screen's Courses card subtitle can no longer
  show "X% Complete" (that field isn't on the `GET /courses` list shape,
  only on detail) — currently a generic "Continue where you left off"
  nudge, revisit if a real stat becomes available; consider fixing the
  `RadioListTile` deprecation via a `RadioGroup` ancestor when convenient.

### [Fixed: News Detail body text invisible in dark mode] — 2026-08-10
- Srijit reported the article description/body text on the News Detail
  screen wasn't visible in dark mode.
- Root cause: `news_detail_screen.dart`'s `_NewsDetailBody` hardcoded
  `color: Colors.black87` on the `news.content` `Text` — near-black text on
  a near-black dark-mode background. Every other text style on this screen
  (title, date) had no explicit color, so it correctly inherited the
  theme's `onSurface`-derived default; this one line was the only
  hardcoded, non-theme-aware color on the screen.
- Fix: removed the hardcoded color, now uses
  `Theme.of(context).colorScheme.onSurface` — correct in both themes,
  matching how every other color on this screen already resolves.
- Ran `flutter analyze` (0 issues) and `flutter test test/news_ui_test.dart`
  (8 of 8 pass).
- NEXT: same as the entries below.

### [Dark theme: cards + bottom nav bar now a touch lighter than the background] — 2026-08-10
- Srijit asked for dark mode's cards, and the bottom nav bar, to both use "a
  very little light colour" instead of the flat `colorScheme.surface` they
  shared with the background before.
- `app_theme.dart`'s `AppTheme.dark` now passes `_darkColorScheme.surfaceContainerLow`
  (0xFF1B1B1B — one step lighter than `surface`'s 0xFF131313) as both
  `cardColor` and the new `navigationBarBackgroundColor` param, instead of
  `colorScheme.surface` for both. `_buildTheme` gained that third
  `navigationBarBackgroundColor` param (previously `NavigationBarThemeData`
  hardcoded `colorScheme.surface` for both themes) so light and dark can
  differ here — light's bottom bar stays exactly as it was
  (`_lightColorScheme.surface`, untouched per Srijit's earlier "bottom bar
  stays as-is" instruction for the topbar-matching change). Kept dark
  cards' existing `cardHasBorder: true` outline on top of the new fill —
  border + a lighter fill together read as "raised" more clearly than
  either alone did.
- Ran `flutter analyze` (0 issues) and `flutter test` (27 of 28 pass — same
  pre-existing, unrelated `auth_ui_test.dart` failure as prior entries).
- NEXT: same as the entries below.

### [Light theme: cards now a slight tint of the background instead of pure white] — 2026-08-10
- Follow-up to the two theme entries below: Srijit asked for the card color
  to stop being flat pure white and instead carry a very slight tint of the
  background color.
- `app_theme.dart`'s light `cardColor` is now `Color.lerp(surfaceContainerLowest,
  surfaceContainerLow, 0.12)` — a new `_lightCardTintAmount` constant — 12%
  of the background tone blended into the previously pure-white card fill,
  instead of a flat `surfaceContainerLowest`. Still clearly lighter than the
  background (contrast/pop is preserved), just no longer stark white.
  Dark theme untouched (its cards were never white to begin with).
- Ran `flutter analyze` (0 issues) and `flutter test` (27 of 28 pass — same
  pre-existing, unrelated `auth_ui_test.dart` failure as prior entries).
- NEXT: same as the entries below.

### [App-wide: top bar now matches the app background color] — 2026-08-10
- Follow-up to the background/card contrast change below: Srijit asked for
  the top bar to use the same color as the app background (confirmed this
  means the new darker `scaffoldBackgroundColor`, not the white card color;
  confirmed the bottom nav bar stays as it is — not part of this change).
- `app_theme.dart`'s `appBarTheme.backgroundColor` now reads the same
  `scaffoldBackgroundColor` param passed into `_buildTheme`, instead of the
  separate `colorScheme.surface` it used before. In light mode this makes
  the top bar blend into the body (both `surfaceContainerLow`) instead of
  sitting at the old, slightly lighter tone; in dark mode this is a no-op
  (`scaffoldBackgroundColor` there is still `colorScheme.surface`, the same
  value the AppBar already used). Applies to every tab automatically since
  they all share `dynamic_top_bar.dart`'s plain `AppBar()` (no
  per-screen `backgroundColor` override to fight with) — checked
  `instrument_detail_screen.dart`'s separate `AppBar` too, same inheritance.
  Left Market's own internal header (`market_screen.dart`, a distinct
  `surfaceContainerHigh` layer below the shell's top bar) untouched — not
  what "topbars" referred to here.
- Ran `flutter analyze` (0 issues) and `flutter test` (27 of 28 pass — same
  pre-existing, unrelated `auth_ui_test.dart` failure as prior entries).
- NEXT: same as the entries below.

### [App-wide: light theme background darkened one step so cards visually pop] — 2026-08-10
- Srijit asked for the light-mode app background to be "a little dark" so
  cards look more enhanced. Root cause of the flat look: `app_theme.dart`'s
  light theme previously set `scaffoldBackgroundColor` AND `CardTheme.color`
  to the *same* token (`colorScheme.surface`), so cards only stood apart via
  a subtle elevation shadow, never a fill-color difference.
- `AppTheme._buildTheme` now takes explicit `scaffoldBackgroundColor`/
  `cardColor` params instead of hardcoding `colorScheme.surface` for both.
  Light theme: background = `surfaceContainerLow` (one step darker than the
  old `surface`), cards = `surfaceContainerLowest` (pure white) — giving
  cards a real fill-color lift, not just shadow. Dark theme is unchanged
  (background/cards both stay `colorScheme.surface`, still relying on its
  existing border-based card style) since Srijit only asked about light
  mode. Also set the top-level `ThemeData.cardColor` (previously unset) to
  the same value as `CardThemeData.color`, so custom "card-like" widgets
  that aren't a literal `Card` can read `Theme.of(context).cardColor`
  instead of duplicating light/dark-specific color logic themselves.
- Updated the two custom card-like containers that had hardcoded
  `colorScheme.surface` as their own fill — `quick_action_block.dart`
  (Home's quick-action cards) and `instrument_list_item.dart` (Market's
  instrument rows) — to read `theme.cardColor` instead, so they pick up the
  new lighter-than-background fill in light mode automatically, without
  changing dark mode's look (a naive `colorScheme.surfaceContainerLowest`
  swap would have wrongly *darkened* these in dark mode, since M3's
  container-tier direction inverts between light/dark ColorSchemes).
  Left `message_input_bar.dart`'s `colorScheme.surface` alone — that's a
  bottom toolbar/chrome element like the `AppBar`/`NavigationBar` (both
  intentionally still on `colorScheme.surface`), not a card.
- Ran `flutter analyze` (0 issues) and `flutter test` (27 of 28 pass — same
  pre-existing, unrelated `auth_ui_test.dart` failure as prior entries, not
  touched here).
- NEXT: same as the entries below. Worth an on-device look to confirm the
  new background/card contrast reads well against real content (not just
  in isolation) — theme changes like this are easy to misjudge from code
  alone.

### [News Detail screen: minimal top bar + swipe between articles] — 2026-08-10
- Srijit asked for a design change to `news_detail_screen.dart`: drop the
  large "News Detail" `AppBar` title, keep just a small back arrow, and
  lower the top bar's height; also add left/right swipe to move between
  other articles without going back to the feed first.
- `AppBar`: removed the `title` entirely (leaving just the auto-inferred
  back arrow) and set `toolbarHeight: 40.0` (default is 56.0).
- Swipe: `NewsDetailScreen` is now a `ConsumerStatefulWidget` wrapping a
  `PageView.builder` over `filteredNewsProvider` — the same search/category-
  filtered list the feed screen is currently showing, so swiping moves
  through exactly what the user was browsing, not a separate snapshot. The
  initially-tapped article (still passed via router `extra`, since there's
  no `GET /news/{id}` endpoint) is only used once, in `initState`, to locate
  its starting index for the `PageController` — a controller's
  `initialPage` can't be changed after construction, and the list isn't
  expected to change while this screen is open (search/category controls
  live on the feed screen underneath). Falls back to showing just the
  tapped article (no `PageView`) if the list is ever empty when this screen
  opens.
- Extracted the existing image/category/title/date/content column into a
  private `_NewsDetailBody` widget so each `PageView` page renders one
  article's content independently (was previously inlined directly in
  `NewsDetailScreen.build`).
- Updated `test/news_ui_test.dart`: the two detail-screen assertions that
  checked for the now-removed "News Detail" title text now check for the
  `PageView` + the `Icons.access_time` date-row icon instead (both unique to
  the detail screen, since the feed screen underneath stays mounted and
  could otherwise match on shared text). Added a new test — swiping the
  `PageView` (via `tester.fling`, not `tester.drag`, since a plain drag
  didn't reliably cross the page-turn velocity threshold) between the two
  fake articles moves the visible content between them, checked via
  `find.descendant(of: pageView, ...)` to avoid ambiguity with the feed
  screen's own matching text underneath.
- Ran `flutter analyze` (0 issues) and `flutter test` (27 of 28 pass — the
  same pre-existing, unrelated `auth_ui_test.dart` failure flagged in the
  entry below, not touched here).
- NEXT: same as the entries below — the backend `image_url` fix, on-device
  verification of pagination/pull-to-refresh, the pre-existing
  `auth_ui_test.dart` failure, biometric login, remaining Phase 1 trading
  screens, client sign-off on Equity/Forex/IPO.

### [Found: backend returns a relative `image_url` for admin-uploaded News images — no app change made] — 2026-08-10
- Srijit tested the News feature (previous log entry below) on a real device
  against the live backend and reported the title image on an
  admin-authored article ("Editor news", category "trading") renders as a
  broken-image icon (screenshot confirmed the `errorBuilder` fallback in
  `news_card.dart`/`news_detail_screen.dart` was actually firing — not a
  layout issue).
- **Root cause confirmed, backend-side, not a Flutter bug**: Srijit pulled
  the real `image_url` value returned for that article —
  `news/images/NnyyhMngpJ68LVy63gKrmcvjaM9nVWTwh0RY1z55.jpg` — a **relative
  storage path with no scheme/host**, not the "absolute, ready-to-load URL"
  `NEWS_API_APP_DEVELOPER_GUIDE.md` §3.1 documents and promises. `Image.network`
  can't load a schemeless relative path, so it fails immediately, matching
  the screenshot exactly. This is specifically the "(b) uploaded through the
  Admin Panel" case the guide calls out — the backend's `NewsArticleResource`
  is very likely returning the raw stored-path DB column for admin-uploaded
  images instead of running it through `Storage::url()`/`asset()` (the
  guide's own §3.1 example shape is `https://your-domain.com/storage/news/...`
  — i.e. origin + `/storage/` + the stored path).
- Ruled out platform/client causes before concluding this: checked
  `AndroidManifest.xml` (has `INTERNET` permission, no cleartext block, no
  `networkSecurityConfig`) and `ios/Runner/Info.plist` (no `NSAppTransportSecurity`
  restriction) — neither would explain this regardless, since the failure is
  a malformed URL, not a blocked one. Also confirmed no dart-define
  override points the app at a different/local backend.
- **Confirmed with Srijit: no client-side workaround added.** The app
  already does exactly what the guide's own data-safety checklist asks
  (null-checks `imageUrl`, has an `errorBuilder` fallback, applies zero
  client-side URL rewriting) — the correct fix is the backend returning what
  its own documented contract says it returns. Chose not to add a
  guess-the-storage-URL client-side patch, since that would encode an
  assumption about the backend's disk/URL structure that could be wrong or
  need un-doing once the backend is fixed properly.
- No `lib/` files changed this session — diagnosis + doc-only.
- NEXT: hand the backend dev this exact repro (article "Editor news",
  `image_url = "news/images/NnyyhMngpJ68LVy63gKrmcvjaM9nVWTwh0RY1z55.jpg"`) —
  `NewsArticleResource` (or wherever `image_url` is assembled) needs to run
  admin-uploaded `image` paths through `Storage::url()`/`asset()` before
  returning them. Once fixed, re-open "Editor news" on-device to confirm.
  Same outstanding items as the entry below otherwise (on-device
  verification of pagination/pull-to-refresh/category re-fetch, the
  pre-existing unrelated `auth_ui_test.dart` failure, biometric login,
  remaining Phase 1 trading screens, client sign-off on Equity/Forex/IPO).

### [News logic (Phase 4) wired to the real backend] — 2026-08-10
- Srijit handed over `NEWS_API_APP_DEVELOPER_GUIDE.md` — a verified contract
  for two Sanctum-authed Laravel endpoints (`GET /news`, `GET /news-categories`)
  — and asked to build out News for real. Same pattern as the Auth pull-forward:
  jumped News from Phase 1 dummy data straight to Phase 4, replacing the mock
  provider with a real `repository/` layer mirroring `auth_repository.dart`.
- **Model rework** (`news_model.dart`): `News` now matches the real API shape
  (`id: int`, `title`, `content`, `imageUrl`/`category`/`publishedAt` all
  nullable) — dropped `NewsType`/`thumbnailUrl`/`description` naming entirely,
  since the backend confirmed News never carries video (Decisions Log item
  18). Added `NewsCategory` (`id`, `name`) and `NewsPage` (the first
  pagination model in this app, parsed from Laravel's `data`/`links`/`meta`
  paginator envelope).
- **New `repository/news_repository.dart`**: abstract `NewsRepository` +
  `ApiNewsRepository` + `newsRepositoryProvider`, copying
  `auth_repository.dart`'s exact two-part pattern over `ApiClient`.
- **Providers reworked**: `news_provider.dart` is now a `StateNotifier`
  (`NewsFeedState`/`NewsFeedNotifier`) handling pagination
  (`loadInitial`/`loadMore`/`refresh`) and category selection
  (`selectCategory`) — category filtering always triggers a fresh
  `?category_id=` fetch, never a client-side filter, per the API guide. A
  401 during any fetch logs the session out via `authProvider`, reusing the
  app's existing session-expired flow instead of a News-specific error
  screen. New `news_categories_provider.dart` (`FutureProvider`) replaces the
  old client-derived-from-articles category list with a real
  `GET /news-categories` call. `news_filter_provider.dart` trimmed to search-
  text only — **confirmed scope with Srijit**: search filters only
  already-loaded articles (there's no backend `?q=` endpoint yet), with a
  small on-screen hint clarifying that limitation.
- **Screens rebuilt**: extracted `NewsCard`/`NewsCategoryChips` out of
  `news_screen.dart` into a new `widgets/` folder (matching Courses'
  convention). `news_screen.dart` gained the app's first infinite-scroll
  implementation (`ScrollController` near the list's end triggers
  `loadMore`) plus pull-to-refresh, loading/error/empty states. Every article
  render checks `imageUrl`/`category`/`publishedAt` for `null` before
  rendering that part (falling back to "Date unavailable" for the
  documented `null published_at` edge case), per the guide's data-safety
  checklist. `news_detail_screen.dart` dropped the video-placeholder branch
  entirely and applies the same null-safety fallbacks — it still receives
  the full `News` object via router `extra` since there's no
  `GET /news/{id}` endpoint to re-fetch by id.
- **Tests**: new `test/helpers/fake_news.dart` (`FakeNewsRepository` +
  `newsOverrides()`, mirroring `fake_auth.dart`). Rewrote
  `test/news_ui_test.dart` — provider-level tests (pagination, category
  re-fetch capture, 401 → logout, empty-page-is-not-an-error) plus widget
  tests (rendering, chip tap, search, null-field safety, detail
  navigation). Fixed 2 **pre-existing, unrelated** tests
  (`shell_navigation_test.dart`, `home_ui_test.dart`) that asserted the old
  dummy News headline text as a proxy for "we're on the News tab" — switched
  both to check the screen's static search-bar hint instead, since the feed
  content is now real fetched data with nothing fixed to assert on.
- Deleted `lib/mock_data/news_items.dart` (no longer referenced anywhere),
  per CONVENTIONS.md's Phase 1→real-logic rule.
- Ran `flutter analyze` (0 issues) and `flutter test` — all News-related
  suites pass (26 of 27 total). **One pre-existing, unrelated failure**
  remains in `auth_ui_test.dart` ("Forgot password by email..." — an
  identifier-formatting assertion) — confirmed via `git stash` that this
  failure exists independent of this session's News changes (present in
  uncommitted auth work from before this session started); flagging for a
  future pass, not fixed here since it's out of News's scope.
- **Not yet done** (needs Srijit + a real device): on-device verification
  against the live backend (`https://tradefornation.tech/api/v1`, already
  the default `ApiConfig.baseUrl`) — confirming a real article feed loads,
  category chips re-fetch, infinite scroll reaches the last page, and
  pull-to-refresh works end-to-end.
- NEXT: on-device News verification against the real backend; fix the
  pre-existing `auth_ui_test.dart` failure flagged above; same longer-
  standing items as prior entries — biometric login, remaining Phase 1
  trading screens, client sign-off on the Equity/Forex cut and IPO
  reinstatement.

### [Backend replied to the MSG91 handoff: no code bug, flipped to Widget mode, naming question resolved] — 2026-08-09
- Srijit handed over `MSG91_OTP_INVESTIGATION_REPORT.md` — the backend dev's reply to
  `MSG91_WIDGET_MODE_HANDOFF.md` (previous log entry below), written after an "OTP generate is
  not working" report. Reviewed it against the actual app code; **found no bug and no logic
  change needed** — the report confirms the app's `access_token` field/shape on
  `/register/verify-otp` and `/forgot-password/reset` is exactly correct.
- Key confirmations from the report: (1) the backend flipped its default from Stub to
  `msg91_widget` mode on 09 Aug 2026; (2) the earlier "`access-token` vs `access_token`" open
  question was never a real naming conflict — they're two unrelated API surfaces (MSG91's client
  SDK response shape, vs. the app→backend field name) that happen to both involve a token; (3)
  the SDK-response-key question is genuinely only answerable via MSG91's own Flutter SDK docs or
  a live credentialed test, not from the backend's codebase.
- Updated `MSG91_WIDGET_MODE_HANDOFF.md` to reflect the reply: marked the mode-switch and
  server-side re-verification items as done (removed from "outstanding"), reframed the naming
  question as resolved-but-still-open-on-our-side, and trimmed "what's outstanding" down to
  credentials only (Widget ID + client-safe token for the app; Auth Key + Widget ID for the
  backend's Settings) — the sole remaining blocker on either side.
- Fixed a small stale/misleading comment in `lib/core/otp/otp_provider_service.dart`'s
  `verifyOtp` — it previously pointed readers at `FLUTTER_APP_API_GUIDE.md` §3 to "confirm the
  key name," but per the report that doc can't answer this; reworded to point at MSG91's own SDK
  docs/a live test instead, and removed a now-inaccurate implication that the backend not being
  in Widget mode was why this was unconfirmed (it now is — credentials are the actual blocker).
- Ran `flutter analyze` (0 issues) — doc/comment-only pass, no functional code touched.
- NEXT: whoever has MSG91 dashboard access creates the Widget and pulls the Widget ID + app
  token (for us) and Auth Key (for the backend); once both sides have real credentials, run one
  real signup and one real phone-based password reset together to confirm the whole path
  end-to-end for the first time — including finally confirming the SDK's real access-token
  response key. Same longer-standing items as prior entries otherwise.

### [Fixed OTP integration to match the backend dev's real MSG91 contract; ADMIN_CRM_NOTES audited (no changes needed)] — 2026-08-09
- Srijit handed over `FLUTTER_APP_API_GUIDE.md` — a newer, authoritative API doc from the
  backend dev — and asked whether the app follows it, plus whether `ADMIN_CRM_NOTES.md` needed
  updating. **`ADMIN_CRM_NOTES.md` needed no changes**: confirmed it's entirely about the separate
  Admin CRM panel (admin login, course/news/chat moderation) with zero OTP/MSG91/auth-flow content.
- **Found a real, significant mismatch**: the MSG91 integration built earlier this same day
  (previous log entry below) sent the wrong field with the wrong value to the backend.
  `FLUTTER_APP_API_GUIDE.md` §3 revealed the real target contract sends `access_token` — the
  value MSG91's `verifyOTP` call hands back on success, which the backend **independently
  re-verifies server-side with MSG91** — not the invented `verification_ref` (a blind-trust
  self-report of the `reqId`) from the earlier pass. It also revealed email-based forgot-password
  must **never** go through MSG91 at all (MSG91's widget is phone/SMS-only) — the earlier pass had
  wrongly routed email through it too.
- Confirmed with Srijit (who'd talked to the backend dev directly): the joint plan is to commit to
  MSG91 for phone verification for real, not maintain a Stub/Widget toggle. This collapsed the fix
  to one axis — phone (always MSG91) vs. email (always a plain `code`, checked by the backend
  itself) — reusing `OtpScreenArgs.reqId`'s presence/absence as the single branch condition,
  rather than introducing a separate mode concept.
- `lib/core/otp/otp_provider_service.dart`: `verifyOtp` now returns `Future<String>` (the access
  token), not `Future<void>` — extracted from a response key `'access-token'` (a best guess, not
  yet empirically confirmed since Widget mode isn't live to test against; kept/extended the
  `debugPrint` of the raw response to confirm or correct this the first real time it's tested).
- `lib/features/auth/repository/auth_repository.dart` / `auth_provider.dart`:
  `verifySignupOtp`/`resetPassword` now take `{String? code, String? accessToken}` instead of
  `verificationRef`; body-building includes whichever is non-null as `code` or `access_token`.
- `lib/features/auth/models/otp_screen_args_model.dart`: `reqId` is now nullable (`null` for an
  email identifier). `reset_password_args_model.dart`: replaced the single `verificationRef` with
  nullable `code`/`accessToken` plus `.withCode(...)`/`.withAccessToken(...)` named constructors
  so the two can never accidentally both be set.
- `forgot_password_screen.dart`: only calls the MSG91 provider's `sendOtp` when the Phone method
  is selected; email skips MSG91 entirely (`reqId: null`). `otp_screen.dart`: `_onVerifyPressed`/
  `_onResendOtpPressed` branch on `reqId != null` — non-null goes through MSG91 and forwards the
  resulting access token; null (email-only) forwards the typed code directly, unchecked, matching
  the backend's single-call check-and-set at `/forgot-password/reset`. `reset_password_screen.dart`
  passes through whichever of `code`/`accessToken` the OTP screen resolved.
- **Deleted `OTP_PROVIDER_HANDOFF.md`** (proposed the now-wrong `verification_ref` contract; never
  sent to anyone). **Added `MSG91_WIDGET_MODE_HANDOFF.md`** — an accurate handoff confirming the
  app's request shapes match the backend dev's own §3 spec, asking them to confirm the
  `'access-token'` response-key assumption (their MSG91 research is deeper than what the client
  SDK's own docs show), and listing what's outstanding on both sides (app needs MSG91 credentials;
  backend needs to switch off Stub mode and wire server-side access-token re-verification) before
  this is testable end-to-end.
- Swept every stale `API_DOC_from_backend.md` citation across the auth/network code (identical
  §-numbering, so a straight substitution) to `FLUTTER_APP_API_GUIDE.md`.
- Also fixed, per Srijit's go-ahead on two minor gaps the audit surfaced: `ApiException` now has a
  `retryAfterSeconds` field populated from the `Retry-After` header on 429 responses (previously
  silently dropped) — no UI consumes it yet, this just makes the data available. Confirmed
  News/Certificates are still 100% dummy data (Phase 1, unaffected) and username-availability
  debounce (400ms) and phone-number formatting already matched the guide, no changes needed there.
- `test/helpers/fake_auth.dart`: `FakeAuthRepository` methods take `{code, accessToken}`;
  `FakeOtpProviderService.verifyOtp` returns a constant test access token. Added 1 new test to
  `auth_ui_test.dart` confirming forgot-password-by-email never touches the MSG91 fake at all;
  fixed 1 existing test's snackbar-text assertion (generic wording now, since resend is shared
  logic across both branches). Ran `flutter analyze` (0 issues) and `flutter test` (all 21 suites
  pass, up from 20).
- **Still not end-to-end testable against the real backend** — it's still in Stub mode, so
  `/register/verify-otp` and phone `/forgot-password/reset` will 422 on `access_token` until the
  backend implements `MSG91_WIDGET_MODE_HANDOFF.md`'s requirements. This is expected, not a bug.
- NEXT: get the backend dev to pick up `MSG91_WIDGET_MODE_HANDOFF.md` (credentials exchange +
  backend-side Widget mode switch); once both sides are ready, a real on-device signup and
  phone-based password reset to confirm the whole path end-to-end and empirically confirm the
  `'access-token'` response key guess; same longer-standing items as prior entries — biometric
  login, remaining Phase 1 trading screens, client sign-off on the Equity/Forex cut and IPO
  reinstatement.

### [Wired MSG91 (`sendotp_flutter_sdk`) as the real OTP provider for signup/login/forgot-password] — 2026-08-09
- Srijit provided `mobile.txt` (MSG91's widget-based OTP SDK doc). Backend
  currently has **no real SMS vendor at all** — §3's `StubOtpProvider` just
  writes codes to `storage/logs/laravel.log`. This session wires MSG91 in as
  that vendor, on the trust model Srijit chose: the app calls MSG91's SDK
  directly (`sendOTP`/`verifyOTP`), and once MSG91 confirms the code, the app
  reports success to the backend — the backend no longer independently
  checks the code itself. Scope covers both signup verification AND
  forgot-password reset.
- Added `sendotp_flutter_sdk: ^0.0.2` to `pubspec.yaml`. Read the installed
  package's actual source (`~/.pub-cache/hosted/pub.dev/sendotp_flutter_sdk-0.0.2`)
  since `mobile.txt` never documented the SDK's response shape — confirmed
  it hits `https://control.msg91.com/api/v5/widget/...` directly and returns
  `{'type': 'success'|'error', 'message': '<reqId or error text>'}`.
- New `lib/core/otp/` (mirrors `lib/core/network/`'s and
  `lib/core/storage/session_storage.dart`'s existing patterns):
  `otp_provider_config.dart` (widgetId/authToken via
  `String.fromEnvironment`, sourced from a gitignored `otp_secrets.json` —
  run with `flutter run --dart-define-from-file=otp_secrets.json`, see the
  checked-in `otp_secrets.example.json`), `otp_provider_exception.dart`
  (mirrors `api_exception.dart`), `otp_provider_service.dart`
  (`OtpProviderService` interface + `Msg91OtpProviderService` + a
  `otpProviderServiceProvider` Riverpod provider — overridable in tests
  exactly like `authRepositoryProvider`/`sessionStorageProvider` already are).
- **Backend contract change needed, drafted for the backend dev in the new
  `OTP_PROVIDER_HANDOFF.md`:** `POST /register/verify-otp` and
  `POST /forgot-password/reset` need their `code` field replaced with
  `verification_ref` (MSG91's reqId, recorded for audit only — the backend
  can no longer independently validate it). Flagged the residual security
  tradeoff explicitly (a malicious client could fabricate `verification_ref`)
  with mitigation recommendations (tighter per-account rate limiting; MSG91
  also has a server-side verify API if this needs closing later). This is
  **not yet implemented on the backend** — the app-side changes below will
  422 against the real backend until the backend dev picks this up.
- `otp_screen_args_model.dart`: dropped `signupPayload` (no longer needed —
  resend no longer re-calls `/register`), added required `reqId`.
  `reset_password_args_model.dart`: renamed `code` → `verificationRef`.
  `auth_repository.dart`/`auth_provider.dart`: same rename throughout
  `verifySignupOtp`/`resetPassword`.
- `signup_screen.dart`: after `POST /register` succeeds, now calls
  `otpProviderService.sendOtp(phoneNumber)` for a real send, forwarding the
  `reqId`. `forgot_password_screen.dart`: keeps the existing
  `POST /forgot-password/otp` call as an anti-enumeration existence check
  (its own generated code goes unused now), then does the same real send.
  **Found and fixed a related gap while implementing:** `login_screen.dart`'s
  "signup was never verified" branch also pushes to the OTP screen but had
  never sent an OTP at all before this session (it just showed a screen with
  no code in flight) — now calls `sendOtp` there too before navigating.
- `otp_screen.dart`: `_onVerifyPressed` now calls
  `otpProviderService.verifyOtp(reqId, code)` first for **both** purposes
  (password-reset previously verified nothing at all — this closes that
  gap); resend calls `otpProviderService.retryOtp(reqId)` instead of
  re-hitting `/register` or `/forgot-password/otp`. This was an important
  correctness fix, not just a swap: once account-creation and OTP-sending
  are decoupled, the old signup-resend path (re-calling `/register`) would
  now 422 on duplicate fields since the account already exists.
  `reset_password_screen.dart` forwards `verificationRef` instead of `code`;
  removed its now-inapplicable "wrong/expired code" error copy.
- `test/helpers/fake_auth.dart`: added `FakeOtpProviderService` (in-memory,
  never touches MSG91's real platform-channel/network calls — same reason
  `FakeSessionStorage` exists) and wired it into
  `loggedOutAuthOverrides`/`loggedInAuthOverrides`. Renamed the fake
  repository's `code` params to `verificationRef` to match. Added 2 new
  tests to `auth_ui_test.dart`: signup's real-OTP-send + resend-calls-retry
  (not re-register), and OTP-screen-shows-provider-error-on-wrong-code. The
  3 pre-existing auth flow tests needed no changes — they only asserted
  final navigation state, not the intermediate calls that changed.
- Ran `flutter analyze` (0 issues) and `flutter test` (all 20 suites pass,
  up from 18 — the 2 new tests above).
- **Manual/external steps still needed before this works end-to-end** (not
  done this session — needs Srijit and the backend dev): confirm MSG91
  dashboard "Mobile Integration" setting is enabled per `mobile.txt`; create
  a real `otp_secrets.json` locally; backend dev implements the
  `OTP_PROVIDER_HANDOFF.md` change; then a real on-device signup/forgot-
  password run to confirm an actual SMS arrives via MSG91 instead of the
  backend's log file.
- NEXT: get the backend dev to pick up `OTP_PROVIDER_HANDOFF.md`; do the
  real on-device verification once both sides are ready; same longer-
  standing items as prior entries — biometric login, remaining Phase 1
  trading screens (Order Book/Position Book/Portfolio/Options chain),
  client sign-off on the Equity/Forex cut and IPO reinstatement.

### [OTP screens fixed to 6 digits + real-device verification against the live backend] — 2026-08-08
- Confirmed the production backend (`https://tradefornation.tech/api/v1`) is
  actually live: `curl`'d `GET /check-username` directly and got the
  documented `{"available":true}` response.
- Ran the app on Srijit's connected physical Android device (`flutter run`)
  and drove it manually: launched straight to the real Login screen (auth
  gating working), navigated to Signup, and typed a username — the field
  showed "✓ Username available" after a real round trip to
  `GET /check-username`, confirming the phone genuinely reaches the live
  backend, not just the emulator/test environment.
- Fixed a real bug this surfaced: the previous session's auth work carried
  over Phase 1's 4-digit OTP UI (`otp_screen.dart`), but
  `API_DOC_from_backend.md` §3 makes clear the backend generates real
  **6-digit** codes (e.g. `"482913"`). Changed `otp_screen.dart` to a
  `_codeLength = 6` constant driving the digit-box count, focus
  auto-advance, and the "Enter all N digits" / "we sent a N-digit code"
  copy; shrank each box from 56×64 to 44×60 so 6 boxes still fit cleanly
  without overflow. Updated the two `test/auth_ui_test.dart` OTP-entry
  loops from 4 to 6 iterations to match.
- Re-verified the 6-box layout for real on-device: typed 6 digits and
  confirmed focus auto-advanced through all 6 boxes correctly, and that the
  resend countdown still works. Did not submit a real verification attempt
  (would have consumed one of the backend's 5 real attempts against an
  actual registration for no reason).
- Srijit then reported a second real bug from that same on-device check:
  the entered digits weren't visible in the boxes at all — text looked cut
  off/overflowing to the left. Cause: shrinking each box to 44px wide (to
  fit 6 instead of 4) left the default `OutlineInputBorder` content padding
  eating almost the entire box, so the digit had nowhere to render. Fixed
  by adding `isDense: true` and an explicit vertical-only `contentPadding`
  to the boxes' `InputDecoration`. Re-verified for real on-device again —
  a fresh signup attempt actually reached the OTP screen this time, showing
  all 6 digits clearly, bold, and centered.
- Ran `flutter analyze` (0 issues) and `flutter test` (all 18 suites pass).
- NEXT: get a real signup fully verified end-to-end (needs the actual
  6-digit code from the backend dev's server log for whichever phone number
  is used); biometric login follow-up; remaining Phase 1 trading screens.

### [Auth logic (Phase 2) wired to the real backend] — 2026-08-08
- The backend dev delivered `API_DOC_from_backend.md` — a verified Laravel
  Sanctum API contract for signup, phone-OTP verification, login, logout,
  session lookup, and forgot/reset password. Replaced ALL of Phase 1's dummy
  auth (fake name derivation, unchecked OTP boxes, in-memory-only state)
  with real calls against it, per client confirmation to connect directly
  rather than build a local fake.
- New `lib/core/network/` layer (first backend-calling code in this app):
  `api_config.dart` (base URL, overridable via `--dart-define=API_BASE_URL=...`
  for pointing at the backend dev's local machine), `api_client.dart` (`http`
  package wrapper), `api_exception.dart` (parses the doc's §6 error shape).
- New `lib/core/storage/session_storage.dart` — `flutter_secure_storage`
  wrapper for the Bearer token, behind an interface so tests can fake it.
- `lib/features/auth/repository/auth_repository.dart` — the `repository/`
  folder ARCHITECTURE.md had already planned but never built. Implements
  all 8 endpoints (§5.1–5.8); `authRepositoryProvider` makes it swappable
  for a fake in tests.
- Rewrote `auth_provider.dart`: `AuthStatus`/`AuthState` now carry a real
  `User` + Bearer token instead of a bare `displayName` string.
  `AuthNotifier` adds `restoreSession`, `signUp`, `verifySignupOtp`, `login`,
  `logout`, `requestPasswordResetOtp`, `resetPassword`.
- Added real auth-gated routing — the app previously had **none**
  (`initialLocation: '/home'`, no login wall at all). `app_router.dart`'s
  `appRouter` global became `routerProvider`, gated by a `redirect` callback
  reading `authProvider`, with a new `/splash` route (session restore on
  launch) and a `refreshListenable` bridging Riverpod to `go_router`.
  `app.dart` is now a `ConsumerWidget`.
- Removed `profile_screen.dart`'s "🛠️ Phase 1 Auth Preview" debug section
  (its own comment said to, once real auth-gated routing existed) — replaced
  with real account info (name/username/email/phone) and a working Logout
  button.
- Signup screen gained a Confirm Password field (backend requires
  `password_confirmation`) and a required Terms & Conditions checkbox
  (backend requires `terms_accepted: true`); Login also gained a required
  T&C checkbox (client-side only — `/login` has no such field). Username
  field now checks live against `GET /check-username` (debounced) and
  generates its own available alternatives when taken, since that endpoint
  returns no suggestions itself.
- Forgot/Reset password: the backend has no separate "verify code" endpoint
  — `POST /forgot-password/reset` checks the code and sets the new password
  in one call. Kept the existing two-screen flow, but the OTP screen for
  this purpose now just carries the code forward instead of validating it.
- Deferred: biometric login (needs `local_auth` + native setup — separate
  follow-up, per client confirmation).
- Hit and fixed a real bug this exposed: `app_router.dart`'s `redirect`
  handled leaving `/splash` only while `AuthStatus.unknown` — once status
  resolved to authenticated/unauthenticated it had no rule to leave splash
  at all, so every widget test pumping `TfnApp` spun on the splash screen's
  indeterminate progress indicator forever (`pumpAndSettle` timeout, since
  its animation keeps scheduling frames). Added an explicit "status resolved
  but still on splash" branch.
- Also hit and fixed an unrelated tool crash: adding `flutter_secure_storage`
  transitively pulled in `path_provider` → `path_provider_foundation`, whose
  current version needs Dart's native-assets feature (`objective_c`) for its
  Apple-platform code — this app has no macOS/Linux/Windows targets at all,
  but `flutter test` still runs on this macOS host and this Flutter
  3.38.7/Xcode 26.4.1 combo can't parse the otool output for that native
  code, crashing the tool entirely. Fixed with a `dependency_overrides:
  path_provider_foundation: 2.4.1` pin (pre-dates that rewrite) — confirmed
  with Srijit before touching anything global; no lasting changes were made
  outside this project.
- Every widget test that pumps `TfnApp` (`auth_ui_test.dart`,
  `home_ui_test.dart`, `shell_navigation_test.dart`, `widget_test.dart`,
  `market_ui_test.dart`, `news_ui_test.dart`) now overrides
  `authRepositoryProvider`/`sessionStorageProvider` with in-memory fakes
  (new `test/helpers/fake_auth.dart`) instead of hitting real network or the
  secure-storage platform channel — either logged-in or logged-out, per test.
  Rewrote `auth_ui_test.dart`'s flow entirely around this (Login/T&C gate,
  Forgot Password → OTP → Reset Password → back to Login, and a full
  Signup → OTP verify → Home path).
- Ran `flutter analyze` (0 issues) and `flutter test` (all 18 suites pass).
- NEXT: biometric login follow-up; remaining Phase 1 trading screens (Order
  Book/Position Book/Portfolio/Options chain); client sign-off on the
  Equity/Forex cut and IPO reinstatement (carried over from prior entries).

### [Live Calls pivoted from phone-dial categories to an admin message feed] — 2026-08-08
- Client changed the plan for Live Calls (REQUIREMENTS.md §5a): it's no
  longer admin-managed phone-number categories with a "Call" button —
  it's now an admin-posted message feed. Admin posts a message with a
  header (title) and a short description; approved users see it in a
  list, newest first, along with when it was published.
- Replaced the old phone-dial-categories implementation entirely (full
  replacement, not additive) — `CallCategory` → new `AdminMessage` model
  ([admin_message_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/live_calls/models/admin_message_model.dart):
  id, header, description, publishedAt), `CallCategoryCard` → new
  [admin_message_card.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/live_calls/widgets/admin_message_card.dart)
  (renders header, description, and a manually formatted "Aug 8, 14:30"
  style timestamp — no `intl` dependency added, following the same manual
  formatting convention already used in Community Chat's
  `message_bubble.dart`).
- `live_calls_provider.dart`: `liveCallCategoriesProvider` →
  `liveCallMessagesProvider`, now returning the dummy message list sorted
  newest-first. `liveCallsAccessProvider` (the course-purchase/wallet-top-up
  eligibility stand-in) is unchanged — same access gating as before, per
  client confirmation.
- Added 4 dummy messages in
  [live_call_messages.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/mock_data/live_call_messages.dart)
  (replacing `live_call_categories.dart`), with `publishedAt` relative to
  `DateTime.now()` — matching the convention in `mock_data/chat_messages.dart`.
- Removed the now-unused `url_launcher` dependency from pubspec.yaml (it
  existed solely for the old dial-button flow) and ran `flutter pub get`.
- `live_calls_screen.dart`: `_CategoryList` → `_MessageList` rendering
  `AdminMessageCard`s; locked-state copy updated from "unlock advisory
  call access" to "unlock Live Calls updates"; AppBar title and the
  Phase 1 "Demo access" toggle are unchanged.
- Updated REQUIREMENTS.md §5a, ARCHITECTURE.md's `live_calls/` folder
  entry, and ADMIN_CRM_NOTES.md §6 to describe the message feed instead
  of phone categories. Also fixed a stale "Open Questions #7" cross-reference
  in ADMIN_CRM_NOTES.md — REQUIREMENTS.md's Open Questions list currently
  numbers the Live Calls access-threshold question as #5.
- Rewrote `test/live_calls_ui_test.dart` for the new shape (locked state →
  toggle → `AdminMessageCard`s with header text; provider test checks
  message count + newest-first ordering). Checked `test/home_ui_test.dart` —
  its Live Calls assertions only check the AppBar title and locked-state
  text, both unchanged, so no edits needed there.
- Ran `flutter analyze` (0 issues) and `flutter test` (all 16 suites pass).
- NEXT: same as prior entries — client sign-off on the Equity/Forex cut and
  IPO reinstatement, then Order Book/Position Book/Portfolio screens and
  the Options option-chain view.

### [Syllabus courses moved to the top of the Courses catalog] — 2026-08-04
- Srijit asked for the 3 syllabus-derived courses (`course_5`/`course_6`/
  `course_7`, added in the entry below) to sit at the top of the catalog.
  Reordered `mock_data/courses.dart` to `course_5, course_6, course_7,
  course_1, course_2, course_3, course_4` (was course_1-4 first).
- **Found + fixed a real test bug this reorder exposed**:
  `test/courses_ui_test.dart` seeded its own mini catalog via
  `mockCourses[0]`/`mockCourses[1]` — by **array index**, not by `id`. Once
  the reorder shifted those indices to `course_5`/`course_6`, 4 of the 5
  tests in that file broke (assertions expecting "Equity Trading
  Fundamentals"/"Options Trading Masterclass" found nothing). Fixed by
  changing the seed to `mockCourses.firstWhere((c) => c.id == 'course_1')`
  /`'course_2'` — robust to catalog reordering, which is exactly the kind
  of change this bug shows the test needed to survive.
- Ran `flutter analyze` (0 issues) and `flutter test` (all 16 suites pass).
- NEXT: same as prior entries — client sign-off on the Equity/Forex cut and
  IPO reinstatement, then Order Book/Position Book/Portfolio screens and
  the Options option-chain view.

### [Fixed: certificate card overflow on the approved-state action row] — 2026-08-03
- Srijit reported "right overflowed by 6.9px" on the course detail screen's
  certificate card after tapping "Demo: approve now".
- Root cause: `certificate_card.dart`'s bottom `Row` is
  `[Download button (disabled)] Spacer() [TextButton: "Demo: revoke
  approval"]` once approved. The `TextButton` had no flex, so its intrinsic
  width plus the Download button's width could exceed the row's available
  width on narrower screens — `Spacer` only claims *leftover* space, it
  doesn't shrink non-flexible siblings that don't fit.
- Fix: wrapped the `TextButton` in `Flexible` with `TextOverflow.ellipsis`
  on its label, so it shrinks/truncates instead of overflowing when the
  Download button is also present.
- Verification: added a regression case to `test/courses_ui_test.dart`'s
  existing certificate-approval test — narrows the test surface to a real
  phone width (360×800, matching how this only reproduces on-device, not at
  the default 800×600 test canvas) and asserts `tester.takeException()` is
  `null` after approving. Confirmed it actually catches the bug by
  temporarily reverting the fix and rerunning (failed with a 211px
  overflow at that width — same root cause as Srijit's 6.9px on his device,
  difference explained by font scale/DPI), then reapplied the fix and
  reran (passes). Ran `flutter analyze` (0 issues) and `flutter test` (all
  16 suites pass).

### [Syllabus courses added; Signup Full Name field; Home greeting now dynamic + name-aware] — 2026-08-03
- **Courses mock data**: added 3 new courses to `mock_data/courses.dart`
  (`course_5`/`course_6`/`course_7`) sourced from the client's
  `TRADE FOR NATION Syllabus Modified.docx`, one course per semester
  (Semester I – Foundation of Stock Market, Semester II – Trading in Stocks
  with Proper Execution & Strategy, Semester III – Advanced Trading &
  Derivatives), each semester's ~15 classes mapped to a `CourseModule` in
  order plus one `CourseExam` for the semester-end exam. New categories
  `Foundation`/`Strategy`/`Derivatives` show up automatically as filter
  chips since `courseCategoriesProvider` derives categories from the course
  list rather than a fixed set.
- **Signup screen**: added a "Full Name" field (`signup_screen.dart`,
  between Email and Username) per Srijit's request.
- **Name capture + dynamic Home greeting**: added
  `features/auth/providers/auth_provider.dart` (`authProvider`, a
  `StateNotifierProvider<AuthNotifier, AuthState>` holding an in-memory,
  session-only `displayName` — no persistence, no backend, consistent with
  Phase 1). Signup's Sign Up button now stores the entered Full Name into
  it; Login's Login button derives a name from the email's local part
  (`priya.singh@x.com` → "Priya Singh") since the login form has no name
  field, falling back to a generic greeting for phone-based login. Both
  screens converted from `State`/`StatefulWidget` to
  `ConsumerState`/`ConsumerStatefulWidget` to read/write the provider.
  `home_screen.dart`'s greeting is no longer the static "Welcome Srijit
  👋🏻" — it now reads `authProvider` (falling back to "Trader" if neither
  signup nor login has happened yet this session) and computes
  "Good morning/afternoon/evening/night" from `DateTime.now().hour`.
- What's mocked vs real: everything here is Phase 1 UI/local-state only —
  no real auth, no persisted user profile. Phase 2 will replace
  `authProvider`'s in-memory name with the actual authenticated user
  fetched from the Laravel API.
- Verification: updated `test/home_ui_test.dart` and
  `test/shell_navigation_test.dart`, which both hardcoded the old
  `"Welcome Srijit 👋🏻"` string, to instead match any of the 4 possible
  time-based greetings against the "Trader" fallback name (via a `RegExp`),
  since the greeting is now time-dependent and can't be asserted as a fixed
  string. Ran `flutter analyze` (0 issues) and `flutter test` (all 16
  suites pass).
- NEXT: same as prior entries — client sign-off on the Equity/Forex cut and
  IPO reinstatement, then Order Book/Position Book/Portfolio screens and
  the Options option-chain view. Separately, Phase 2 will need to decide
  how `authProvider`'s name interacts with real backend auth (e.g. whether
  the Full Name field is even sent to Laravel, or if Login's derived-name
  trick should be replaced with the real stored profile name).

### [On-device verification of the IPOs work: found + fixed a real Home→Market tab-jump bug] — 2026-08-03
- Ran the app on Srijit's connected physical Android device (`flutter run`,
  OPPO CPH2737, Android 16) to visually confirm the IPOs work in the entry
  below, instead of relying on widget tests alone.
- Confirmed by screenshot: the Market tab's 5 sub-tabs render in the right
  order (Watchlist, Futures, Options, IPOs, Commodity); the IPOs list shows
  correct status badges and price-band/lot-size/date text; the Apply flow
  (lot stepper → live-recalculated estimated amount → submit → "Application
  Submitted (Demo)" dialog) works correctly end-to-end.
- **Found a real bug, not caught by `flutter test`**: tapping Home's "IPOs"
  quick action on a fresh app launch switched to the Market tab but landed
  on the Watchlist sub-tab instead of jumping to IPOs. Root cause:
  `MarketScreen` used `ref.listen` on `marketTabRequestProvider` to react to
  Home's jump request, but `ref.listen` only fires on a value *change after
  registration* — since Home sets that request before `MarketScreen` is
  ever built (true on the very first visit to Market in a session), the
  listener wasn't attached yet when the value changed, so the very first
  jump was silently missed. Widget tests didn't catch this because
  `pumpAndSettle` collapses the exact ordering that exposes the bug.
- **Fix**: `market_screen.dart`'s `initState` now also reads
  `marketTabRequestProvider` directly (`ref.read`, not just the `ref.listen`
  in `build`) and uses it as the `TabController`'s `initialIndex`, clearing
  the request via `addPostFrameCallback` once mounted. `ref.listen` still
  handles subsequent jumps while `MarketScreen` is already alive (e.g. a
  second Home→IPOs tap in the same session). Verified fixed on-device with
  a fresh relaunch — Home → IPOs now lands directly on the IPOs sub-tab.
- Also used a temporary `debugPrint` in `ipo_apply_sheet.dart` to rule out a
  suspected second bug in the Apply→Submit flow — turned out to be my own
  tap-coordinate miscalculation (tapping the modal scrim above the sheet,
  not the button) — no actual bug there. Removed the debug print once ruled
  out.
- Reran `flutter analyze` (0 issues) and `flutter test` (all 16 suites
  pass) after the fix, then did a final clean on-device relaunch.
- NEXT: same as the entry below — client sign-off on the Equity/Forex cut
  and IPO reinstatement, then Order Book/Position Book/Portfolio screens
  and the Options option-chain view.

### [IPOs reinstated: docs updated + IPOs sub-tab added to Market, wired to Home] — 2026-08-03
- **Sudden plan change, same day as the Equity/Forex/IPO scope cut below:**
  the client reinstated IPOs. Equity and Forex remain removed; IPOs are
  back as a 5th Market sub-tab, positioned **before Commodity**: Watchlist,
  Futures, Options, **IPOs**, Commodity.
- Updated all 4 docs: `REQUIREMENTS.md` (§0 Market bullet, §2's removal note
  now covers only Equity/Forex + a new "IPOs reinstated" note, restored §2a
  IPOs with its original open questions, §2b's tab list now has 5 sections,
  §4 Home's IPOs quick-action restored, Open Questions list restored IPO
  item), `ARCHITECTURE.md` (folder tree + nav structure section), 
  `PAPER_TRADING_FEATURES.md` (header/scope note, restored section 11 IPOs
  detail, restored the 3 `/ipos*` endpoint rows), `AGENTS.md` (pillar-1
  description). Flagged again in every doc: IPOs being cut and reinstated
  within the same session is worth a direct client sanity-check.
- Added `models/ipo_model.dart` (`IpoListing`, `IpoStatus`: upcoming/open/
  closed/listed) and `mock_data/ipo_listings.dart` (5 dummy IPOs spanning
  every status) — IPOs don't fit the `Instrument` model (no live price) and
  don't use the shared Buy/Sell order engine, so they get their own model
  and a separate "Apply" flow instead.
- Added `widgets/ipo_card.dart` (company/status/price-band/lot-size/dates
  card, "Apply" enabled only while status is `open`) and
  `widgets/ipo_apply_sheet.dart` (lot-quantity stepper + demo confirmation
  dialog, mirroring `OrderSheet`'s demo pattern) and
  `screens/market/ipo_screen.dart` (filtered by the Market tab's shared
  search bar, matching company name).
- `MarketScreen` now uses an explicit `TabController` (was `DefaultTabController`)
  so it can be driven externally. Added `providers/market_tab_provider.dart`
  (`marketTabRequestProvider`, a nullable `StateProvider<int>` consumed once
  then reset to `null` so repeat requests still fire) — `MarketScreen`
  listens via `ref.listen` and calls `_tabController.animateTo(...)`.
- **Connected Home's IPOs quick action to the new tab**: it now sets
  `marketTabRequestProvider` to `MarketTab.ipos` and does
  `context.go('/market')` — same tab-switch pattern as "Virtual Trading" —
  instead of pushing the old standalone `/ipos` `ComingSoonScreen`. Removed
  that now-unused route from `app_router.dart`.
- What's mocked vs real: IPO list, apply flow, and lot quantity are all
  dummy/local — no wallet deduction or allotment logic (Phase 5, pending
  the open questions in REQUIREMENTS.md §2a).
- Verification: extended `test/market_ui_test.dart` with an IPOs sub-tab
  section (list, Apply → lot stepper → submit → demo confirmation, plus a
  scroll-to-find check for a second IPO). Also fixed two **pre-existing,
  unrelated** test failures noted in the entry below — `home_ui_test.dart`
  and `shell_navigation_test.dart` both still asserted the old
  `"Good morning, Trader"` greeting and the old Forex `'USD/INR'` Market
  assertion; updated both to match the current Home greeting and the
  Watchlist tab's default seeded symbol, and updated `home_ui_test.dart`'s
  IPOs-tap assertion for the new tab-switch behavior. Ran `flutter analyze`
  (0 issues) and `flutter test` — all 16 suites pass.
- NEXT: get client sign-off on the Equity/Forex cut and the IPO
  reinstatement (and the Orders-merge question), then build Order
  Book/Position Book/Portfolio screens and the Options option-chain view.

### [Phase 1 Market tab built: Watchlist/Futures/Options/Commodity sub-tabs] — 2026-08-03
- Built the real `MarketScreen` per REQUIREMENTS.md §2b: internal header
  (search bar + pinned "Orders"/"Portfolio" round icon buttons, not part of
  the swipeable tabs) below the shell's top bar, plus a `DefaultTabController`
  tab selector (same pattern as `CoursesScreen`) switching between 4
  sections in the requested build order: **Watchlist, Futures, Options,
  Commodity**.
- Added mock data per segment: `mock_data/futures_contracts.dart` (index &
  stock futures), `options_contracts.dart` (Call/Put contracts),
  `commodities.dart` (MCX contracts) — replacing the now-deleted
  `forex_pairs.dart`.
- Added `providers/market_instruments_provider.dart` (per-segment +
  combined instrument lists), `market_search_provider.dart` (search query
  shared by all 4 tabs), and `providers/watchlist_provider.dart`
  (`StateNotifier<Set<String>>` of starred symbols, seeded with 3 defaults
  so Watchlist isn't empty on first load — Phase 1 dummy state, not
  persisted or multi-list yet).
- Added shared `widgets/instrument_list_item.dart` (symbol/name/segment
  badge/price/change card with a star watchlist toggle) and
  `utils/instrument_search.dart` (symbol/name substring filter) so the 4
  tab screens don't duplicate the same card/filter logic.
- Generalized the old Forex-only detail screen and order sheet into
  `screens/market/instrument_detail_screen.dart` and
  `widgets/order_sheet.dart` (renamed from `ForexDetailScreen`/
  `ForexOrderSheet`) — same order-type engine (Market/Limit/SL/CO/BO/GTT/
  AMO), now generic across Futures/Options/Commodity per REQUIREMENTS.md §2.
- **Deleted dead Forex code** (flagged in the 2026-08-03 scope-cut entry
  below, now actually removed since this pass touched the exact same
  files): `forex_screen.dart`, `forex_detail_screen.dart`,
  `forex_order_sheet.dart`, `mock_data/forex_pairs.dart`. Updated
  `MarketSegment` enum to `futures`/`options`/`commodity` only.
- Rewired `app_router.dart`: `/market` now builds `MarketScreen`,
  `/market/detail` builds `InstrumentDetailScreen`. Added `/orders` and
  `/portfolio` top-level `ComingSoonScreen` placeholders for the header's
  pinned buttons — deliberately NOT deciding whether "Orders" merges Order
  Book + Position Book, since that's still an open question (REQUIREMENTS.md
  §2b) pending client confirmation.
- What's mocked vs real: everything — instrument lists, prices, the
  watchlist star toggle, and order placement are all dummy/local state, no
  backend calls (Phase 5 wires the real trading engine + wallet).
- What's NOT built yet: the Options segment is a flat contract list, not
  the full option-chain view (strike ladder, Call/Put filter, expiry
  selector — PAPER_TRADING_FEATURES.md §6); Order Book/Position
  Book/Portfolio screens are still placeholders.
- Verification: rewrote `test/market_ui_test.dart` to cover all 4 sub-tabs,
  the shared search bar, the watchlist star toggle, the full Buy → Bracket
  Order → place order flow, and the Orders/Portfolio placeholders. Ran
  `flutter analyze` (0 issues) and `flutter test market_ui_test.dart` (all
  passed). Fixed a `RenderFlex` overflow in the order sheet's header row
  (`Expanded` + ellipsis) exposed by the longer Futures/Options/Commodity
  symbol names vs. the old short Forex pairs.
- **Pre-existing, unrelated test failures found while running the full
  suite** (not touched, not caused by this pass): `home_ui_test.dart` and
  `shell_navigation_test.dart` both assert `"Good morning, Trader"`, but
  `home_screen.dart` has read `"Welcome Srijit 👋🏻"` since the 2026-07-31
  Home rebuild entry below — these two test files were never updated to
  match. Flagging for a future pass.
- NEXT: build the Options option-chain view and Order Book/Position
  Book/Portfolio screens once the Orders-merge question is resolved with
  the client; separately, fix the stale `home_ui_test.dart`/
  `shell_navigation_test.dart` greeting-text assertions.

### [Scope cut: Equity/Forex/IPOs removed; Market tab internal layout confirmed] — 2026-08-03
- **SCOPE CUT (flagged, not yet fully final):** Equity, Forex, and IPOs are
  removed from the app entirely — not folded into another feature. Market
  tab's paper-trading scope is now **Futures + Options + Commodity only**.
  Equity was a planning assumption (inferred from Angel One's structure),
  never an explicit client ask. Forex and IPOs **were** explicit client
  requirements earlier in the project (Forex had its own bottom-nav tab
  before moving into Market; IPOs were explicitly requested — "there is
  ipos as well") — so this is a genuine scope reduction, not a cleanup of
  assumptions. **Needs a direct sanity-check with the client before treated
  as fully final**, since two of the three cuts were confirmed asks.
- **New Market tab internal layout confirmed:** below the shell's persistent
  top bar (still Wallet + Profile), Market now has its own internal header —
  a search bar plus two pinned round icon buttons ("Orders", "Portfolio",
  not part of the swipeable tabs). Below that, a horizontally swipeable
  slider tab selector (same pattern as Courses' Explore/Purchased sub-tabs)
  switches between 4 sections: **Watchlist, Futures, Options, Commodity**.
  Watchlist now only covers Futures/Options/Commodity — no more
  Equity/Forex ambiguity.
- **Open question (not decided, needs client confirmation):** does the
  "Orders" button combine Order Book + Position Book into one screen, or
  do they stay separate?
- Checked for the "Wishlist" → "Watchlist" typo the client flagged as fixed
  elsewhere — grepped every `.md` and `.dart` file (case-insensitive), found
  **zero instances** of "Wishlist" anywhere in the current doc/code set, so
  nothing to fix on that item.
- Updated: `REQUIREMENTS.md` (§0 Market bullet, §2 rewritten with removal
  note + segment list, new §2b Market internal layout, §2a IPOs replaced
  with a removal pointer, §4 Home quick-actions dropped to 6 blocks, Open
  Questions trimmed/renumbered), `ARCHITECTURE.md` (`trading/` folder tree,
  nav structure section, top-bar section note), `PAPER_TRADING_FEATURES.md`
  (header, wallet/orders/holdings segment lists, §9 title, §10/§11 replaced
  with removal pointers, IPO rows dropped from the endpoint table).
- **No code touched this pass** — docs-only, per explicit instruction.
  Existing dead code flagged for a future pass: `forex_screen.dart` /
  `forex_detail_screen.dart` (in `trading/screens/market/`),
  `forex_order_sheet.dart`, `mock_data/forex_pairs.dart`, the
  `MarketSegment.equity`/`.forex` enum values in `instrument_model.dart`,
  the Forex-screen imports/routes in `app_router.dart`, the `/ipos`
  placeholder route, the Home screen's IPOs quick-action card, and
  `test/market_ui_test.dart` (currently tests Forex-specific behavior under
  the Market tab).
- Also fixed: `AGENTS.md`'s "Where to look" table pointed to `docs/*.md`
  paths, but these files actually live at the repo root — no `docs/` folder
  exists. Updated the table to root-relative paths, plus a couple of stale
  same-issue `docs/PAPER_TRADING_FEATURES.md` / `docs/ADMIN_CRM_NOTES.md`
  references inside `REQUIREMENTS.md` itself. Also updated `AGENTS.md`'s
  pillar-1 description ("virtual stock, forex, and IPO trading") to match
  the scope cut above.
- NEXT: get client sign-off on the Equity/Forex/IPO cut and the Orders
  vs. Order Book/Position Book question, then start the code-impact pass
  (remove dead Forex/IPO code, build the real Market tab shell with its
  internal header + Watchlist/Futures/Options/Commodity swipeable tabs).

### [Fixed real root cause of Home's uneven card gaps: intrinsic sizing instead of fixed heights] — 2026-07-31
- Sixth same-day follow-up: after the earlier "unify the gap constant" fix,
  Srijit sent an annotated screenshot showing the gaps were still visibly
  uneven — the boxes he drew around each gap made clear some were much
  taller than others despite the `SizedBox(height: 12)` constant being
  identical everywhere.
- Root cause: three of the card rows (Live Calls/News, IPOs, Certifications)
  were wrapped in a `SizedBox(height: 108)` sized for a taller card that no
  longer applied (none of these three have a subtitle), so each of those
  cards had ~20px of dead space baked in at the bottom, *inside* the card's
  border, before the real 12px gap even started. The other rows (banner,
  Courses, Community Chat) had no such mismatch, so their gaps looked
  correctly tight by comparison — same constant, very different visual
  result.
- Fix in [home_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/screens/home_screen.dart): removed every hardcoded `SizedBox(height: ...)`
  wrapper around a card — cards now size to their own content. The Live
  Calls/News row uses `IntrinsicHeight` (+ `CrossAxisAlignment.stretch`) so
  both cards still match height even though they're siblings, without
  forcing an arbitrary fixed number. Also lowered the shared gap constant
  from 12px to 10px per Srijit's "minimal" ask.
- What's mocked vs real: purely visual — no logic changes.
- Verification: Ran `flutter analyze` (0 issues) and `flutter test
  test/home_ui_test.dart` (passed). Rebuilt the release APK on the connected
  Android device — this time the `adb` screenshot shows every gap reading as
  the same tight size, including the previously-oversized ones around Live
  Calls/News, IPOs, and Certifications.
- Suggested next step: same as prior entries — IPOs (REQUIREMENTS.md §2a
  open questions) or the Market segment switcher remain the next unbuilt
  pieces.

### [Search bars moved closer to the top bar on Courses/News/Market] — 2026-07-31
- Fifth same-day follow-up: Srijit asked for the search bar on every tab
  that has one to sit a little higher, closer to the shell's top bar.
- [courses_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/courses_screen.dart) and [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart): search bar's top padding reduced from
  8px to 4px (bottom padding unchanged at 8px, so it doesn't collide with
  the category chip row below it).
- [forex_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/market/forex_screen.dart): the whole watchlist `ListView`'s top padding reduced from
  16px to 8px (search bar is the list's first item, so this moves it up
  without needing a separate wrapper).
- What's mocked vs real: purely visual — no logic changes.
- Verification: Ran `flutter analyze` (0 issues) and `flutter test` (all 16
  passed). Rebuilt the release APK on the connected Android device and
  visually confirmed the tighter top spacing on Courses and Market via
  `adb` screenshots.
- Suggested next step: same as prior entries — IPOs (REQUIREMENTS.md §2a
  open questions) or the Market segment switcher remain the next unbuilt
  pieces.

### [Home screen card gaps unified] — 2026-07-31
- Fourth same-day follow-up: Srijit noticed the gaps between Home's cards
  were uneven and asked for them to be smaller and consistent on every side.
- [home_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/screens/home_screen.dart): the greeting-to-banner gap had been 20px while every
  other inter-card gap (vertical between rows, horizontal between the two
  cards in a row) was 16px. Replaced every one of those `SizedBox` gaps with
  a single `_gap = 12.0` constant, so the whole screen now reads as one
  consistent grid instead of a mix of 16/20px spacing.
- What's mocked vs real: purely visual — no logic changes.
- Verification: Ran `flutter analyze` (0 issues) and `flutter test
  test/home_ui_test.dart` (passed). Rebuilt the release APK on the connected
  Android device and visually confirmed even spacing across all cards via
  an `adb` screenshot.
- Suggested next step: same as prior entries — IPOs (REQUIREMENTS.md §2a
  open questions) or the Market segment switcher remain the next unbuilt
  pieces.

### [Home rebuilt to match Stitch "home_launcher" card layout + greeting; Courses tab font/search width tweaks] — 2026-07-31
- Third same-day follow-up: Srijit said the `home_launcher` mockup's exact
  card arrangement "looks cool" and asked for it directly (not just the
  2-column grid re-skin from the first restyle pass), plus a
  "Good morning, {name}" greeting at the top. Also asked to shrink the
  Explore/Purchased Courses tab label font and narrow all 3 search bars for
  more breathing room.
- [quick_action_block.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/widgets/quick_action_block.dart): reworked from a single vertical-tile layout into
  two layouts — the existing vertical tile (icon/label/subtitle stacked,
  used for Live Calls/News/IPOs/Certifications) and a new `horizontal: true`
  row layout (icon left, label+subtitle right, used for Courses and
  Community Chat). Added `trailingIcon` (chevron on the Community Chat row)
  and `highlightSubtitle` (renders the subtitle in primary color, used for
  Community Chat's activity line) — the `filled` Virtual Trading banner
  reuses the same row-layout builder.
- [home_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/screens/home_screen.dart): replaced the "Quick Actions" heading + 2-column
  `GridView` with the mockup's exact structure — greeting + subtitle,
  featured Virtual Trading banner, full-width Courses row, a Live
  Calls/News two-column row, a half-width IPOs card (`Expanded` + empty
  `Expanded` spacer to hold the column width), a full-width Community Chat
  row, and a half-width Certifications card. Greeting text is a static
  "Good morning, Trader" (no real auth/user-name data exists yet in Phase 1,
  and a live time-of-day greeting would make widget tests non-deterministic)
  — Courses subtitle still shows real progress % when a course is in
  progress. Community Chat subtitle changed from the mockup's fabricated
  "84 new messages" to generic "Join the conversation" (no real unread-count
  data backs a specific number).
- [courses_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/courses_screen.dart): `TabBar` now sets an explicit smaller
  `labelStyle`/`unselectedLabelStyle` (`bodySmall` instead of the Material 3
  default). Search bar padding widened from 16px to 28px horizontal on all
  3 search bars ([courses_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/courses_screen.dart), [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart), [forex_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/market/forex_screen.dart)) so
  the pill-shaped bar is narrower and the surrounding page has more
  breathing room, per Srijit's request.
- Updated [home_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/home_ui_test.dart) and [shell_navigation_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/shell_navigation_test.dart) — both asserted
  the old `'Quick Actions'` heading text, now assert `'Good morning, Trader'`
  instead. All `QuickActionBlock` label/navigation assertions were
  unaffected since the 7 card labels and their `onTap` destinations didn't
  change, only the layout around them.
- What's mocked vs real: purely visual/copy — no logic, provider, or route
  changes beyond what already existed (Courses progress subtitle still
  reads real `purchasedCoursesProvider` state).
- Verification: Ran `flutter analyze` (0 issues) and `flutter test` (all 16
  passed, after updating the two greeting-text assertions). Rebuilt the
  release APK on the connected Android device and visually confirmed the
  new Home card layout (including scrolling to see the greeting) and the
  narrower Courses search bar + smaller tab label font via `adb` screenshots.
- Suggested next step: same as prior entries — IPOs (REQUIREMENTS.md §2a
  open questions) or the Market segment switcher remain the next unbuilt
  pieces.

### [Search bars made rounded/pill-shaped; bottom nav bar shrunk] — 2026-07-31
- Second same-day follow-up: Srijit asked for the search bars (Courses,
  News, Market) to be smaller with round corners, and the bottom nav bar
  smaller too.
- Learned the hard way that setting only `InputDecoration.border` does
  nothing once a global `InputDecorationTheme` already defines
  `enabledBorder`/`focusedBorder` (it does for this app's [app_theme.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/theme/app_theme.dart)) —
  those two theme values win over the widget's plain `border`, so the first
  attempt at rounding the search bars silently had no visual effect. Fixed
  by setting `enabledBorder`/`focusedBorder` explicitly on each search
  field's own `InputDecoration` instead, at a 24px pill radius (only these
  three search fields — the rest of the app keeps the design system's 4px
  input radius).
- [courses_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/courses_screen.dart), [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart), [forex_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/market/forex_screen.dart)'s search bars:
  24px pill-rounded `enabledBorder`/`focusedBorder`, tighter
  `contentPadding` (8px vertical instead of 10).
- [app_theme.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/theme/app_theme.dart)'s `navigationBarTheme`: added `height: 60` (Material 3 default is
  80), shrank icon size to 22 and label font size to 11 — applies to both
  light and dark themes since both share this builder.
- What's mocked vs real: purely visual — no logic/test-string changes.
- Verification: Ran `flutter analyze` (0 issues) and `flutter test` (all 16
  passed). Rebuilt the release APK twice on the connected Android device —
  once to catch the border-override bug via screenshot comparison (corners
  were still square), then again after the `enabledBorder`/`focusedBorder`
  fix, confirming visibly rounded pill search bars and a shorter bottom nav
  bar across Home, Market, Courses, and News.
- Suggested next step: same as prior entries — IPOs (REQUIREMENTS.md §2a
  open questions) or the Market segment switcher remain the next unbuilt
  pieces.

### [Slimmed down Courses/News search+filter headers and Chat input bar] — 2026-07-31
- Follow-up to the same-day Stitch restyle pass: Srijit flagged (via
  annotated screenshots) that the search bar + category filter chip rows on
  Courses and News, and the message composer on Community Chat, still
  looked "big and old school" and were eating too much vertical space above
  the body content.
- [courses_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/courses_screen.dart) and [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart): tightened the search bar's
  outer padding and `contentPadding`, shrank the prefix/clear icons, and
  replaced the default `FilterChip` styling with a new private
  `_CompactFilterChip` (in each file, matching the codebase's existing
  duplicate-the-pattern convention between these two screens) using
  `VisualDensity.compact` + `MaterialTapTargetSize.shrinkWrap` + tighter
  label/chip padding. Category chip row height dropped from 44px to 34px.
- [message_input_bar.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/community_chat/widgets/message_input_bar.dart): reduced the text field's `contentPadding` and
  made the send `IconButton.filled` compact (smaller icon, `minimumSize`
  36×36) so the composer bar sits slimmer above the bottom nav.
- What's mocked vs real: purely visual — no logic, provider, or test-string
  changes.
- Verification: Ran `flutter analyze` (0 issues) and the affected suites
  (`courses_ui_test.dart`, `news_ui_test.dart`, `community_chat_ui_test.dart`
  — all passed, since `FilterChip` is still present in the tree just wrapped
  by the new compact widget). Rebuilt the release APK and re-verified on the
  connected Android device via `adb` screenshots of Courses, News, and
  Community Chat (Active state) — all three sections visibly slimmer, more
  body content visible above the fold.
- Suggested next step: same as prior entry — IPOs (REQUIREMENTS.md §2a open
  questions) or the Market segment switcher remain the next unbuilt pieces.

### [Visual restyle to Stitch "Modern Equity Interface" design] — 2026-07-31
- Srijit supplied a Stitch design export (`stitch_modern_equity_interface/`
  — screenshots + reference HTML + `DESIGN.md` token files) in two palettes:
  "Emerald Graphite" (light) and "Obsidian Emerald" (dark). Restyled Home,
  the app shell, Market/Forex, Courses, and Community Chat to match —
  colors, typography, spacing, and shape only. No new features, no logic
  changes, no navigation changes, per explicit instruction.
- Added [app_theme.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/theme/app_theme.dart) (new `lib/core/theme/` folder): full Material 3
  `ColorScheme`/`TextTheme`/`AppBarTheme`/`NavigationBarThemeData`/
  `CardThemeData`/`InputDecorationTheme`/button/chip/divider themes for both
  palettes, built directly from each mockup's `DESIGN.md` token list. Wired
  into [app.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/app.dart) as `theme: AppTheme.light, darkTheme: AppTheme.dark` (was a
  single blue `ColorScheme.fromSeed` for both), keeping `ThemeMode.system`.
- Bundled 4 fonts as local assets (not `google_fonts`, per Srijit's choice):
  Geist, Hanken Grotesk, Inter, JetBrains Mono — downloaded from their
  official OFL sources into `assets/fonts/`, registered in `pubspec.yaml`.
  Light theme uses Hanken Grotesk (headings) + Inter (body); dark theme uses
  Geist for both; both use JetBrains Mono for labels/mono data (tickers,
  prices, category pills).
- Since Home/shell/`ComingSoonScreen` already sourced all colors from
  `Theme.of(context)`, most of their restyle came free from the new
  `AppTheme`. Added an optional `subtitle` line and a `filled` (high-emphasis)
  variant to [quick_action_block.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/widgets/quick_action_block.dart) to match the mockup's tile density —
  Courses tile shows real progress % (via `purchasedCoursesProvider`) when a
  course is in progress, other tiles use static descriptive copy (no
  fabricated stats like invented unread-message counts).
- Restyled [forex_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/market/forex_screen.dart) (card rows + a decorative, non-functional
  search bar — deliberately not wired to filtering logic), [forex_detail_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/market/forex_detail_screen.dart), and [forex_order_sheet.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/widgets/forex_order_sheet.dart) — replaced hardcoded
  `Colors.green`/`Colors.red`/`Colors.white` with themed
  `colorScheme.primary`/`error`/`onPrimary`/`onError`. Deliberately did NOT
  add the mockup's Indices Overview/Watchlist/Insights/Trending Sectors
  sections — those need new mock data/content the app doesn't have, which
  Srijit confirmed is out of scope for this pass (Forex list stays the only
  content on Market).
- Restyled all Courses screens/widgets ([courses_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/courses_screen.dart), [course_detail_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/course_detail_screen.dart), [certifications_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/certifications_screen.dart), [course_card.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/widgets/course_card.dart), [rating_stars.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/widgets/rating_stars.dart)) and Community Chat
  screens/widgets ([chat_feed_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/community_chat/screens/chat_feed_screen.dart), [message_input_bar.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/community_chat/widgets/message_input_bar.dart)) — replaced
  remaining hardcoded `TextStyle`/color literals with theme tokens. The
  existing locked/blocked/active chat states already matched the mockup's
  "Unlock Community Chat" paywall screen structurally, so this was color/
  shape/typography only.
- Found and fixed a real bug during device testing: the new `subtitle` line
  in `QuickActionBlock` caused a 12px `RenderFlex` overflow in the Home grid
  tiles (fixed `childAspectRatio: 1.15` cell height). Fixed by tightening
  tile padding/icon size/spacing and lowering `childAspectRatio` to `1.0` in
  [home_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/screens/home_screen.dart).
- What's mocked vs real: purely visual — no provider, model, or route
  changes beyond the Home subtitle wiring (which only reads already-existing
  `purchasedCoursesProvider` state).
- What's broken/incomplete: the light and dark Stitch mockups turned out to
  be two different layouts (not true light/dark twins of one design) — per
  Srijit's call, the light mockup's structure is the single source of truth
  for both themes; the dark mockup's extra sections (market segment tabs,
  sparkline watchlist rows) were not built.
- Verification: Ran `flutter analyze` (0 issues) and `flutter test` (all 16
  test cases passed) after every screen's restyle. Also built and ran the
  release APK on a connected physical Android device, drove it via `adb`
  through Home → Market → Courses → Community Chat (locked + active demo
  states), and visually compared screenshots against the 4 supplied mockup
  images.
- Suggested next step: continue toward Phase 1 completion — IPOs still has
  open questions pending (REQUIREMENTS.md §2a); otherwise the Market segment
  switcher (Equity/Futures/Options/Commodity alongside the existing Forex)
  remains the next major unbuilt piece, and would be a good candidate to
  restyle at build time rather than retrofit.

### [Fixed: Certifications page download button crashing on tap] — 2026-07-31
- Root cause: [certifications_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/certifications_screen.dart)'s certificate tile had both a disabled
  trailing `IconButton` (`onPressed: null`) AND a `ListTile.onTap` that
  pushed `/courses/detail`. A disabled button doesn't claim the gesture
  arena, so tapping it let the tap fall through to the `ListTile`'s own
  `onTap` — which then crashed with a go_router "duplicate key" Navigator
  assertion (a red error screen), because that route lives inside the
  Courses tab's nested shell navigator, not the root navigator this screen
  pushes from.
- Fix: removed `ListTile.onTap` entirely — the certificate tile is now
  fully non-interactive (matches the "deactivate the download" request:
  no tap-through path exists anymore, not just a visually-disabled button).
- Verification: added a regression test to [certifications_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/certifications_ui_test.dart) asserting the Download button's `onPressed` is null and that
  tapping it throws no exception. Ran `flutter analyze` (0 issues) and
  `flutter test` (all 16 test cases passed).

### [Certificate download button disabled for now] — 2026-07-31
- Both certificate download affordances — the `FilledButton.icon` in
  [certificate_card.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/widgets/certificate_card.dart) (course detail screen) and the `IconButton` in
  [certifications_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/certifications_screen.dart) (Certifications list) — now have `onPressed: null`
  instead of a no-op closure, so they render disabled/greyed-out with a
  tooltip explaining download isn't available yet, rather than silently
  doing nothing when tapped.
- Updated `certificate_card.dart`'s approved-state description text to
  match ("Download isn't available yet" instead of "ready to download").
- No test changes needed — existing assertions only checked the "Download"
  text/label is present, which still holds. Ran `flutter analyze` (0
  issues) and `flutter test` (all 15 test cases passed).

### [Certifications screen built] — 2026-07-31
- Built [certifications_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/certifications_screen.dart) (`features/courses/screens/`): lists every course
  where `isPurchased && certificateApproved` are both true, sourced from the
  same `coursesProvider` the Courses tab already uses — so toggling a
  certificate's approval (currently the "Demo: approve now" button on
  `CourseDetailScreen`) is immediately reflected here too. Shows an empty
  state ("No certificates yet") when nothing is approved.
- Rewired [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart)'s `/certifications` route from `ComingSoonScreen` to the real `CertificationsScreen`.
- Updated REQUIREMENTS.md §4 (Home): Certifications previously specced as
  "navigates to Courses tab's Purchased Courses sub-tab" — since the
  certificate-approval state now exists, changed to navigate to this
  dedicated Certifications screen instead (only approved certificates, not
  every purchased/completed course).
- What's mocked vs real: certificate approval is still the Phase 1 demo
  toggle on the course detail screen (no real Admin CRM action yet).
- Verification: Updated [home_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/home_ui_test.dart) (Certifications tap now expects the real empty-state screen, not `ComingSoonScreen`). Added [certifications_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/certifications_ui_test.dart) covering the empty state and a certificate appearing/disappearing as its approval is toggled. Ran `flutter analyze` (0 issues) and `flutter test` (all 15 test cases passed).
- Suggested next step: IPOs (open questions pending, REQUIREMENTS.md §2a),
  or the Market segment switcher (Equity/Futures/Options/Commodity
  alongside the existing Forex).

### [Courses search bar + dynamic category chips added] — 2026-07-31
- Added [courses_filter_provider.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/providers/courses_filter_provider.dart), mirroring News's `news_filter_provider.dart` pattern exactly: `CourseFilterState`/`CourseFilterNotifier` behind `courseFilterProvider`, `courseCategoriesProvider` (dynamic categories derived from the full catalog, not just one tab), and `filteredExploreCoursesProvider`/`filteredPurchasedCoursesProvider` (search matches title + instructor, category is exact-match).
- Rebuilt [courses_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/courses_screen.dart) as a `ConsumerStatefulWidget` (was stateless) to host a search `TextField` + horizontally-scrollable category `FilterChip` row above the Explore/Purchased `TabBar`, same structure as `news_screen.dart`'s `_buildSearchBar`/`_buildCategoryChipsRow`.
- Filter state is shared across both sub-tabs (one search box, one category
  selection affects both Explore and Purchased lists at once), unlike News
  which only has one list — empty-state messages distinguish "no courses at
  all" from "no courses match your filter" in both tabs.
- Verification: Added a 4th test to [courses_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/courses_ui_test.dart) covering dynamic category chips, text search narrowing Explore Courses, clearing search, and a category filter carrying over correctly to Purchased Courses. Ran `flutter analyze` (0 issues) and `flutter test` (all 13 test cases passed).

### [Phase 1 Courses screen built] — 2026-07-31
- Built `features/courses/` per ARCHITECTURE.md's planned structure:
  [course_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/models/course_model.dart) (`Course`, `CourseModule`, `CourseExam`, `CourseReview`), [courses_provider.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/providers/courses_provider.dart) (`CoursesNotifier` with `purchaseCourse`/`toggleModuleCompletion`/`toggleCertificateApproval`, plus `exploreCoursesProvider`/`purchasedCoursesProvider` derived from the `isPurchased` split), widgets ([course_card.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/widgets/course_card.dart), [rating_stars.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/widgets/rating_stars.dart), [module_tile.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/widgets/module_tile.dart), [certificate_card.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/widgets/certificate_card.dart)), and screens ([courses_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/courses_screen.dart), [course_detail_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/course_detail_screen.dart)).
- Implements REQUIREMENTS.md §6: two sub-tabs (Explore Courses / Purchased
  Courses, via `DefaultTabController`), a purchased course is fully removed
  from Explore, module checklist with video/text/document icons + completion
  checkboxes (interactive once purchased), multiple exams per course,
  ratings & reviews, and a certificate gated on admin approval — a
  completed + purchased course shows "pending admin approval" until
  approved, with a clearly-commented Phase 1 demo button standing in for
  the (out-of-scope) Admin CRM approval action.
- Added 4 dummy courses in [courses.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/mock_data/courses.dart); `course_1` starts pre-purchased with every
  module complete but certificate not yet approved, so the Purchased tab and
  the certificate-pending state are both visible without extra setup.
- "Buy Course" skips the real Razorpay/Stripe gateway entirely (Phase 3
  logic) — tapping it just flips `isPurchased` locally.
- Rewired [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart)'s `/courses` branch to add a nested `detail` route (same `state.extra` pattern as Market/News), and replaced the `CoursesScreen` placeholder body.
- What's mocked vs real: catalog, purchase, module completion, and
  certificate approval are all local/dummy — no payment gateway, no
  backend, no persistence beyond the current session.
- What's broken/incomplete: no real payment flow or admin approval action
  yet (Phase 3) — the certificate "Demo: approve now" button is a temporary
  Phase 1 stand-in.
- Verification: Updated [home_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/home_ui_test.dart) and [shell_navigation_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/shell_navigation_test.dart) (Courses tab now expects "Explore Courses", not the old placeholder text). Added [courses_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/courses_ui_test.dart) covering the Explore/Purchased split, purchasing from the detail screen, and the certificate approval toggle — seeded with a small 2-course catalog (via a new `CoursesNotifier.seeded` constructor) to avoid rendering more picsum.photos network thumbnails than the test sandbox needs. Ran `flutter analyze` (0 issues) and `flutter test` (all 12 test cases across 11 suites passed).
- Suggested next step: IPOs (open questions pending, REQUIREMENTS.md §2a),
  Certifications (still `ComingSoonScreen`), or the Market segment switcher
  (Equity/Futures/Options/Commodity alongside the existing Forex).

### [Phase 1 Community Chat global feed built + bottom nav label shortened] — 2026-07-31
- Bottom nav label for the Chat tab shortened from "Community Chat" to
  "Chat" in [bottom_nav_bar.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/shell/widgets/bottom_nav_bar.dart), so all 5 tab labels read evenly (Home,
  Chat, Market, Courses, News). The tab's top-bar title, Home quick-action
  label, and route name are left as "Community Chat" — only the nav bar
  label itself changed.
- Built `features/community_chat/` per ARCHITECTURE.md's planned structure:
  [chat_message_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/community_chat/models/chat_message_model.dart) (`ChatMessage`: id, senderName, text, timestamp), [community_chat_provider.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/community_chat/providers/community_chat_provider.dart) (`ChatAccess` enum — locked/blocked/active — via `chatAccessProvider`, and `chatMessagesProvider`/`ChatMessagesNotifier` holding the feed + a local `postMessage` action), [message_bubble.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/community_chat/widgets/message_bubble.dart), [message_input_bar.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/community_chat/widgets/message_input_bar.dart), [unlock_prompt.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/community_chat/widgets/unlock_prompt.dart), and [chat_feed_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/community_chat/screens/chat_feed_screen.dart).
- Implements all 3 states from REQUIREMENTS.md §3: locked (no course
  purchase — shows `UnlockPrompt` with a button to Courses), blocked (admin
  block — shows a dedicated blocked state), and active (scrollable message
  feed with sender name + timestamp per bubble, plus a text-only composer —
  posting appends locally, standing in for the real "simple form submission"
  + short-interval-polling backend described in the client's plan).
- A "Demo access" `SegmentedButton` (Phase 1 only, clearly commented) lets
  all 3 states be reviewed without waiting on Phase 3 (course purchase) or
  backend-side admin block/unblock logic.
- Added 4 dummy messages in [chat_messages.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/mock_data/chat_messages.dart).
- Rewired [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart)'s Community Chat shell branch from `ComingSoonScreen` to the real `ChatFeedScreen`.
- What's mocked vs real: message feed, access state, and message posting are
  all local/dummy — no backend, no persistence beyond the current session.
- What's broken/incomplete: no real course-purchase or admin block/unblock
  logic yet — the "Demo access" selector is a temporary Phase 1 stand-in.
  Polling/real-time delivery mechanism still unconfirmed with backend dev
  (see REQUIREMENTS.md §3 and Open Questions).
- Verification: Updated [bottom_nav_bar.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/shell/widgets/bottom_nav_bar.dart) label, [shell_navigation_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/shell_navigation_test.dart) (nav destination text + no more ComingSoonScreen assertion), and [home_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/home_ui_test.dart) (Community Chat quick action now expects the real locked-state UI). Added [community_chat_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/community_chat_ui_test.dart) covering all 3 access states and posting a message. Ran `flutter analyze` (0 issues) and `flutter test` (all 10 test suites passed).
- Suggested next step: both items flagged as still-`ComingSoonScreen` on
  Home (IPOs, Certifications) remain unbuilt — IPOs has open questions to
  resolve first (REQUIREMENTS.md §2a); otherwise, move to Market's segment
  switcher (Equity/Futures/Options/Commodity alongside the existing Forex).

### [Phase 1 Live Calls screen built] — 2026-07-31
- Built `features/live_calls/` per ARCHITECTURE.md's planned structure:
  [call_category_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/live_calls/models/call_category_model.dart) (`CallCategory`: id, name, phoneNumber), [live_calls_provider.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/live_calls/providers/live_calls_provider.dart) (`liveCallCategoriesProvider` for the dummy category list, `liveCallsAccessProvider` — a Phase 1 `StateProvider<bool>` standing in for the real course-purchase/wallet-top-up eligibility check that doesn't exist until Phase 2/5), [call_category_card.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/live_calls/widgets/call_category_card.dart), and [live_calls_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/live_calls/screens/live_calls_screen.dart).
- Added 7 dummy categories (Intraday, Short Term, Mid Term, Long Term, Forex,
  Commodity, Options) in [live_call_categories.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/mock_data/live_call_categories.dart), matching REQUIREMENTS.md §5a.
- Call button uses the `url_launcher` package (new dependency, added to
  pubspec.yaml) with a `tel:` URI to open the native dialer pre-filled with
  the category's number — dialer only, does not auto-place the call.
- Locked/upsell state (`_LockedState` in live_calls_screen.dart) shown by
  default since no real eligibility exists yet; a "Demo access" Switch in
  the AppBar (Phase 1 only, clearly commented) lets both states be reviewed
  without waiting on Auth/Wallet logic.
- Rewired [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart)'s `/live-calls` route from `ComingSoonScreen` to the real `LiveCallsScreen`.
- What's mocked vs real: category list and eligibility are both dummy/toggle
  state; the dialer launch itself is real (fine per REQUIREMENTS.md §5a,
  since it's just a platform API call, not backend logic).
- What's broken/incomplete: no real auth/wallet-driven eligibility yet — the
  "Demo access" switch is a temporary Phase 1 stand-in, to be replaced once
  Phase 2 (auth) and Phase 5 (wallet) logic exists.
- Verification: Updated [home_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/home_ui_test.dart) (Live Calls tap now expects the real locked-state screen, not ComingSoonScreen). Added [live_calls_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/live_calls_ui_test.dart) covering the locked state, the access-toggle reveal, and the category list/provider. Ran `flutter analyze` (0 issues) and `flutter test` (all 8 test suites passed).
- Suggested next step: build the real Community Chat global feed UI (still
  the ComingSoonScreen placeholder) — the other item flagged in the prior
  entry's NEXT.

### [Doc alignment pass — verified all docs match client's updated plan] — 2026-07-31
- Verified `REQUIREMENTS.md`/`ARCHITECTURE.md` against the client's
  spreadsheet (`TFN Project Details - Updated new.xlsx`) module by module —
  all 6 modules (Authentication, Courses, News, Community Chat, Paper
  Trading, Live Calls) confirmed accurately reflected, no contradictions.
- Found and fixed two gaps where other docs hadn't caught up to the
  2026-07-30 plan update:
  - `ADMIN_CRM_NOTES.md` (new file) — this was referenced as already
    created by both `REQUIREMENTS.md` §10 and the entry below, but never
    actually existed. Created it now with the CRM-Admin-side notes for all
    6 modules, reference/handoff only, no code impact.
  - `PAPER_TRADING_FEATURES.md` — added the confirmed buy/sell order-flow
    logic (balance check, limit/stop trigger execution, sell holding+P&L
    check) to section 2, and the wallet depletion/reset-timer open
    question to section 1 — both were already in `REQUIREMENTS.md` but
    missing from this backend-handoff doc.
- `CONVENTIONS.md`, `LEARNING_NOTES.md`, `README.md` reviewed and left
  unchanged — none of them track feature scope, so nothing there could be
  out of sync with the client's plan.
- No code touched this pass — doc-only alignment, per explicit instruction.
- NEXT: with docs now fully aligned, move to implementing the plan in
  code — starting with Live Calls (now fully scoped) and/or the real
  Community Chat feed UI (global model), both still placeholders.

### [Client's updated project plan incorporated] — 2026-07-30
- Community Chat SPEC FINALIZED (no code impact yet — confirmed still
  placeholder per prior entry): it's a single global public chat feed, not
  private groups. Text-only, gated to users who've purchased a course, admin
  can delete messages/block-unblock users, likely short-interval polling
  ("every second") rather than true WebSocket real-time — CONFIRM polling vs
  real-time with backend dev before building Phase 5 logic.
- Live Calls fully scoped (previously an unresolved "Coming Soon" area):
  admin-managed dynamic phone number categories (Intraday, Forex, Commodity,
  etc.), tap-to-dial via native dialer. Not yet built — currently still the
  shared ComingSoonScreen placeholder per the 2026-07-28 entry.
- Auth: added requirements for username uniqueness + suggestions on signup,
  and a Terms & Conditions checkbox on BOTH Signup and Login (not just Signup)
- Courses: certificates now require ADMIN APPROVAL before a user can see/
  download them; purchased courses confirmed to fully leave "Explore"
- Wallet: possible recurring balance reset/timer mechanic surfaced in
  client's plan — NOT YET CLARIFIED, flagged as an open question to raise
  with the client directly before Phase 5
- Admin CRM Panel discovered in client's plan (admin login, course
  authoring, news approval, chat moderation, trading oversight, Live Calls
  management) — CONFIRMED OUT OF SCOPE for this Flutter project, separate
  system/developer. Captured as a reference doc in docs/ADMIN_CRM_NOTES.md
  (new file) for handoff, since none of it is built here.
- Updated: REQUIREMENTS.md (Auth, Community Chat rewrite, new Live Calls
  section 5a, Courses, Wallet, new Admin CRM Panel section), 
  ARCHITECTURE.md (community_chat folder updated for global-chat model,
  new live_calls/ feature folder added), ADMIN_CRM_NOTES.md (new)
- NEXT: build Live Calls screen (now fully scoped) and/or the real
  Community Chat feed UI (global model) — both currently still placeholders

### [Forex→Market refactor, bottom nav + top bar rebuilt] — 2026-07-28
- Moved `forex_screen.dart` and `forex_detail_screen.dart` from `trading/screens/forex/` into `trading/screens/market/`, replacing the old bare `market_screen.dart` placeholder. The `/market` route now renders what used to be the Forex tab; internal navigation changed from `/forex/detail` to `/market/detail`. Class names (`ForexScreen`, `ForexDetailScreen`) and mock data (`mockForexPairs`) were kept as-is — Market currently has one segment (Forex), and the Equity/Futures/Options/Commodity/IPOs segment switcher is deferred to a later pass.
- Rebuilt [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart) shell branches to the new 5-tab order: Home, Community Chat, Market, Courses, News. The old top-level `/community-chat` placeholder route was removed and re-registered as a shell branch instead (so it behaves as a persistent tab, not a pushed screen). Added a new top-level `/notifications` placeholder route.
- Updated [bottom_nav_bar.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/shell/widgets/bottom_nav_bar.dart): replaced the Forex destination with Community Chat (forum icon) in slot 2.
- Rebuilt [dynamic_top_bar.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/shell/widgets/dynamic_top_bar.dart) to be config-driven instead of a hardcoded per-index switch, reading a new [top_bar_config.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/shell/models/top_bar_config.dart) (`TopBarConfig`, `kTopBarConfigs`) per ARCHITECTURE.md's shell section. Per-tab icons now match REQUIREMENTS.md: Market shows Wallet + Profile; every other tab shows Notification + Profile. Notification icon is new — it opens the `/notifications` placeholder since no real notification feature exists yet.
- Added an optional `showAppBar` flag to [coming_soon_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/widgets/coming_soon_screen.dart) so it can be embedded as the Community Chat tab's body (`showAppBar: false`, relying on the shell's own top bar) while still working as a full pushed placeholder screen elsewhere (IPOs, Live Calls, Certifications, Notifications).
- Updated Home's Community Chat quick-action tile from `context.push('/community-chat')` to `context.go('/community-chat')` since it's now a tab switch, not a pushed route.
- What's mocked vs real: Community Chat is still placeholder-only (its real UI — groups list, chat screen, invite flow — is a separate future feature build, not part of this pass). Notification icon opens a placeholder; no notification feature exists yet.
- What's broken/incomplete: Market has no segment switcher yet — it's still just the Forex watchlist. Equity/Futures/Options/Commodity/IPOs segments remain unbuilt.
- Verification: Rewrote [shell_navigation_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/shell_navigation_test.dart) for the new tab order and per-tab top bar icons (Wallet only reachable from Market, Notification everywhere else), updated [home_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/home_ui_test.dart) for Market now showing the Forex watchlist and Community Chat being a tab switch instead of a pushed route, and renamed `forex_ui_test.dart` to [market_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/market_ui_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (all 6 test suites passed).
- Suggested next step: Build the new UI implementation phase (per user direction) — likely starting with the Market segment switcher (Equity/Futures/Options/Commodity/IPOs tabs) or the real Community Chat screens.

### [Major nav restructuring — Forex→Market, Community Chat added] — 2026-07-28
- Forex removed as its own bottom-nav tab, now a segment inside Market
  (alongside Equity/Futures/Options/Commodity/IPOs)
- New Community Chat tab added in Forex's old bottom-nav slot (groups,
  invite-by-username, accept flow — mostly server-side, Phase 1 UI only)
- IPOs added as a new Market segment
- Top bar changed from universal Wallet+Profile to per-tab dynamic icon sets
- Home's Community Chat/IPOs/Certifications quick actions now point to real
  destinations instead of Coming Soon placeholders
- Updated: REQUIREMENTS.md, ARCHITECTURE.md, PAPER_TRADING_FEATURES.md
- NEXT: refactor already-built Forex screens into Market, rebuild bottom nav
  + top bar config, build Community Chat fresh

### [News tab search & dynamic category filtering] — 2026-07-27
- Created [news_filter_provider.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/providers/news_filter_provider.dart) with `NewsFilterState`, `NewsFilterNotifier`, `newsFilterProvider`, `newsCategoriesProvider`, and `filteredNewsProvider`.
- Dynamically extracted distinct news categories at runtime from `newsListProvider` (`mockNewsItems`), ensuring categories with no articles are never displayed as empty chips.
- Refactored [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart) into a `ConsumerStatefulWidget` to embed a search input bar (filtering headlines & descriptions case-insensitively as the user types) and a horizontally scrollable row of dynamic category `FilterChip` widgets with an "All" option.
- Configured composed search and category filtering so both filters apply simultaneously.
- Preserved existing `NewsCard` design, topic badges, and video play-icon corner overlays without modification.
- Updated [news_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/news_ui_test.dart) covering search text entry, category chip selection, composed filtering, filter clearing, empty states, and card detail navigation.
- Verification: Ran `flutter analyze` (0 issues) and `flutter test` (all 6 test suites passed).

### [Home quick-action launcher & Auth preview relocation] — 2026-07-27
- Replaced temporary Phase 1 debug section on [home_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/screens/home_screen.dart) with real launcher grid layout containing 7 quick-action blocks.
- Configured "Virtual Trading" as a featured full-width block spanning 2 columns at the top, maintaining standard block styling without extra highlighting, while placing the remaining 6 blocks (Courses, Live Calls, News, IPOs, Community Chat, Certifications) in a 2-column grid below.
- Created reusable tile widget [quick_action_block.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/widgets/quick_action_block.dart).
- Wired Home launcher tab switching for "Virtual Trading" (`context.go('/market')`), "Courses" (`context.go('/courses')`), and "News" (`context.go('/news')`).
- Created reusable placeholder screen [coming_soon_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/widgets/coming_soon_screen.dart) and registered top-level placeholder routes (`/live-calls`, `/ipos`, `/community-chat`, `/certifications`) in [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart) for 4 new feature areas surfaced on Home as placeholders pending a requirements update after a client discussion.
- Relocated the temporary Phase 1 Auth preview section (Login & Sign Up buttons) from Home screen to [profile_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/profile/screens/profile_screen.dart).
- Created [home_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/home_ui_test.dart) and updated [auth_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/auth_ui_test.dart), [shell_navigation_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/shell_navigation_test.dart), and [news_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/news_ui_test.dart).
- Verification: Ran `flutter analyze` (0 issues) and `flutter test` (all 6 test suites passed).

### [News card category badges refactored] — 2026-07-25
- Added `category` (`String`) field to [news_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/models/news_model.dart) to represent topic tags (e.g., "RBI Policy", "Stock Market", "Forex").
- Added realistic category tags to all 8 mock items in [news_items.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/mock_data/news_items.dart).
- Refactored [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart) to display topic categories as primary card badges instead of media format text labels.
- Replaced large format badges with a subtle, small play-icon corner overlay on video thumbnails only. Image and description cards have no format indicators.
- Updated [news_detail_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_detail_screen.dart) to display category topic tags.
- Updated [news_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/news_ui_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (all 5 test suites passed).


### [Phase 1 news tab UI built] — 2026-07-25
- Created [news_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/models/news_model.dart) defining `NewsType` enum (`video`, `image`, `description`) and `News` data class without an `approved` field.
- Created mock dataset [news_items.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/mock_data/news_items.dart) with 8 dummy articles covering video, image, and text formats.
- Created Riverpod provider [news_provider.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/providers/news_provider.dart) exposing the mock news list.
- Replaced placeholder [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart) with a news feed card list displaying media thumbnails, play icon overlay for video items, titles, description previews, and dates.
- Built [news_detail_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_detail_screen.dart) supporting video player placeholder, full image viewer, and text body.
- Registered `/news/detail` nested sub-route in [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart).
- What's mocked vs real: Static mock articles and video container placeholder; no real news feed API or video player package (wired in Phase 4).
- Verification: Created [news_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/news_ui_test.dart) and updated [shell_navigation_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/shell_navigation_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (all 5 test suites passed).
- Suggested next step: Build Phase 1 Market tab sub-sections UI (Equity, Futures, Options, Commodity) or Courses tab UI.

### [Forgot Password flow completed & model naming fixed] — 2026-07-24
- Renamed OTP model file to [otp_purpose_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/models/otp_purpose_model.dart) adhering to `CONVENTIONS.md` (`*_model.dart` naming rule).
- Updated [forgot_password_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/forgot_password_screen.dart) to navigate to `OtpScreen` with `OtpPurpose.passwordReset` upon tapping "Send Reset Request".
- Updated [otp_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/otp_screen.dart) to accept `OtpPurpose` parameter. When `OtpPurpose.passwordReset`, "Verify OTP" executes `context.push('/reset-password')`.
- Created [reset_password_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/reset_password_screen.dart) with New Password and Confirm Password fields, non-empty and matching validation. On success, executes `context.go('/login')` with a confirmation SnackBar.
- Registered `/reset-password` route in [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart).
- What's mocked vs real: Form navigation and UI validation only; no real backend reset API calls (wired in Phase 2).
- Verification: Updated [auth_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/auth_ui_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (4/4 test suites passed).

### [Phase 1 forex tab UI built] — 2026-07-24
- Created shared [instrument_model.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/models/instrument_model.dart) with `MarketSegment` enum (`equity`, `futures`, `options`, `commodity`, `forex`) and `Instrument` class.
- Added mock data in [forex_pairs.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/mock_data/forex_pairs.dart) containing 6 currency pairs (USD/INR, EUR/USD, GBP/USD, JPY/INR, AUD/USD, EUR/INR).
- Built Riverpod provider [order_entry_provider.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/providers/order_entry_provider.dart) to manage order entry form UI state (Buy/Sell, order type, product type, GTT/AMO toggles, conditional fields).
- Replaced placeholder [forex_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/forex/forex_screen.dart) with currency pair watchlist displaying prices and green/red daily change badges.
- Built [forex_detail_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/forex/forex_detail_screen.dart) with metrics header, TradingView chart placeholder container, and BUY/SELL bottom action bar.
- Built [forex_order_sheet.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/widgets/forex_order_sheet.dart) supporting Market, Limit, SL-Market, SL-Limit, Cover Order (CO), Bracket Order (BO), GTT, and AMO with conditional field rendering and order summary dialog.
- Registered `/forex/detail` sub-route in [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart).
- What's mocked vs real: Dummy watchlist data and simulated order summary dialog only; no real order engine or API calls (wired in Phase 5).
- Verification: Added [forex_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/forex_ui_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (all passed).
- Suggested next step: Build Phase 1 Market tab sub-sections UI (Equity, Futures, Options, Commodity).

### [Phase 1 auth screens UI built] — 2026-07-24
- Built reusable auth widgets in `features/auth/widgets/`:
  - [country_code_picker.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/widgets/country_code_picker.dart): Modal bottom-sheet country code selector defaulting to 🇮🇳 India (+91).
  - [password_field.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/widgets/password_field.dart): Password input widget with eye icon show/hide toggle.
- Created 4 Auth screens in `features/auth/screens/`:
  - [login_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/login_screen.dart): Tab toggle between Email and Phone login modes, password field, "Remember me" checkbox, "Forgot password?" link (`context.push`), Login button (`context.go('/home')`), and Signup link.
  - [signup_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/signup_screen.dart): Phone (with `CountryCodePicker`), Email, Username, Password, Sign Up button (`context.push('/otp')`), and Login link.
  - [otp_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/otp_screen.dart): 4-digit auto-advancing OTP boxes, 30s resend timer UI, and Verify button (`context.go('/home')`).
  - [forgot_password_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/auth/screens/forgot_password_screen.dart): Email or Phone reset request field with UI confirmation dialog.
- Registered top-level routes `/login`, `/signup`, `/otp`, and `/forgot-password` in [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart).
- Added temporary Phase 1 Auth preview section on [home_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/screens/home_screen.dart).
- What's mocked vs real: Static/dummy UI layout only; no real API calls or OTP verification ("1111" matching will be wired in Phase 2).
- Verification: Added [auth_ui_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/auth_ui_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (3/3 test suites passed).
- Suggested next step: Build Phase 1 Home tab launcher UI or Market tab sub-sections UI (Equity, Futures, Options, Commodity).

### [Phase 1 navigation shell built] — 2026-07-24
- Built `features/shell/` navigation skeleton: [main_shell_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/shell/screens/main_shell_screen.dart), [bottom_nav_bar.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/shell/widgets/bottom_nav_bar.dart) (5 tabs: Home, Forex, Market, Courses, News), and [dynamic_top_bar.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/shell/widgets/dynamic_top_bar.dart) (dynamic title + persistent Wallet & Profile icon actions).
- Configured [app_router.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/core/router/app_router.dart) with `StatefulShellRoute.indexedStack` using 5 independent branches (`/home`, `/forex`, `/market`, `/courses`, `/news`) to maintain independent navigation stacks per tab. Added header doc comment explaining the decision.
- Created 7 placeholder screens:
  - Home tab: [home_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/home/screens/home_screen.dart)
  - Forex tab: [forex_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/forex/forex_screen.dart)
  - Market tab: [market_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/trading/screens/market/market_screen.dart)
  - Courses tab: [courses_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/courses/screens/courses_screen.dart)
  - News tab: [news_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/news/screens/news_screen.dart)
  - Wallet: [wallet_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/wallet/screens/wallet_screen.dart)
  - Profile: [profile_screen.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/features/profile/screens/profile_screen.dart)
- Setup app root in [main.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/main.dart) and [app.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/lib/app.dart) with Riverpod `ProviderScope`.
- What's mocked vs real: Navigation skeleton and placeholder UI screens only.
- Verification: Added [shell_navigation_test.dart](file:///Users/srijitsantra/projects/Office_work_with_git/GIT/TFN%20%28Trade%20For%20Nation%29/test/shell_navigation_test.dart). Ran `flutter analyze` (0 issues) and `flutter test` (all passed).
- Suggested next step: Build Phase 1 Auth screens UI or Home tab launcher UI.

### [Full Angel One trading feature parity added] — YYYY-MM-DD
- Expanded order types: Market, Limit, SL-Market, SL-Limit, Cover Order,
  Bracket Order (Robo), GTT, AMO, OCO — plus Intraday (MIS) vs Delivery (CNC)
  product types and Basket Orders
- Added Order Book + Position Book as distinct views from Portfolio/Holdings
- Watchlist upgraded to support multiple, named, customizable lists
- Added Option Chain view (Call/Put filter, strikes, expiry) for Options segment
- Added Price Alerts feature
- Flagged Trade Ideas/AI advisory and Option Strategy Builder as backlog
  (not part of the 6 build phases)
- Updated: REQUIREMENTS.md (trading section), PAPER_TRADING_FEATURES.md
  (major rewrite — sections 2–8 restructured, endpoint table expanded),
  ARCHITECTURE.md (new screens for order book, position book, option chain, alerts)
- Still no code written — nav shell is still the recommended Phase 1 starting point

### [Navigation & wallet design locked in] — YYYY-MM-DD
- Bottom nav finalized: Home, Forex, Market (Equity/Futures/Options/Commodity
  sub-tabs), Courses (Explore/Purchased), News
- Top bar finalized as dynamic per-tab, with persistent Wallet + Profile icons
- Wallet redefined: virtual balance is funded by a **real-money purchase**
  (nominal amount → fixed virtual money), not a free starting balance
- Updated: REQUIREMENTS.md (new Nav, Home, Wallet sections; Market/Forex
  segment split), ARCHITECTURE.md (shell/home/wallet feature folders, trading
  restructured into market sub-segments), PAPER_TRADING_FEATURES.md (wallet
  purchase endpoints, per-segment order fields, TradingView chart note)
- Still no code written — next step is Phase 1, starting with the nav shell
  (bottom nav + dynamic top bar) since every screen depends on it

### [Project created] — YYYY-MM-DD
- Repo scaffolded per ARCHITECTURE.md
- Docs created: AGENTS.md, REQUIREMENTS.md, ARCHITECTURE.md, CONVENTIONS.md,
  PROGRESS.md, LEARNING_NOTES.md, PAPER_TRADING_FEATURES.md
- No code written yet — next step is Phase 1, starting with Auth screens
  (Login, Signup, OTP, Forgot Password)

<!--
Template for future entries — copy this block and fill in:

### [Short title of what was done] — YYYY-MM-DD
- What was built (be specific: file paths, screen/feature names)
- What's mocked vs real
- What's broken/incomplete
- Suggested next step
-->
