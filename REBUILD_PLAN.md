# TFN rebuild plan (new design, restored from the lost build)

Reference: `design_reference/README.md` + screenshots, `Video_Document_View.jpg/` photos, and the
client's change list below.
Phase note: this is polish/redesign work on top of the existing Phase 1-4 code, not a new numbered phase.

## Client's change list (what the new version must have)
1. Redesign Signup, Login, Forgot password and every other page using the Claude Design mockups.
2. Rebuild the Home screen and add some new features to it.
3. New floating bottom navbar; redesign the top bar too.
4. A media player made for course videos, with notes on the go; a redesigned document viewer for
   comfortable reading, with highlighting, easy moving between pages, and marking pages.
5. The whole app's design changes in the new version.
6. Redesign the Profile page.
7. Check the Contact support and Live calls pages too.
8. A few more additions, visible on the Profile page.

## Decisions (confirmed with Srijit, 2026-11-20)
- Extra features added beyond the lost build: highlight toolbar, saved-highlights list,
  tap-note-to-seek, resume-where-you-left-off.
- Highlights / bookmarks / notes / streak data stay ON THE PHONE ONLY (local storage), same as streak.
- Bottom nav has 4 tabs: Home, Chat, Courses, News (no Market tab).

## Step 0 - Safety first (before any code)
1. Copy the project to a new folder `TFN-rebuild` (leave the original untouched).
2. `git init`, add a proper `.gitignore` (build/, .dart_tool/), first commit = "baseline before rebuild".
3. Commit after every step below. (Originally built on Flutter 3.35.7; moved to Flutter 3.50.1 on
   2026-11-20 - see the toolchain entry in PROGRESS.md.)

## Step 1 - Design foundation (`lib/core/theme`, `lib/core/widgets`)
- Colour tokens (cream background, deep green, gold accent, tinted tile colours), light + dark.
- Text styles: sans body, monospace label style (tabs, chips, section headers).
- Shared widgets: pill chip, segmented toggle, rounded card, PREMIUM badge, empty state, round icon button.
- New top bar (logo tile, TFN / Trade For Nation, headset, avatar) and floating 4-tab pill navbar.
  Remove the Market tab from the shell and router.

## Step 2 - Auth screens
Login (Email/Phone toggle), Signup, Forgot password (with the email-OTP-disabled notice),
Contact support (guest), Terms (version chip + I Agree). Logic stays as it is today.

## Step 3 - Home + streak
Greeting + streak chip, Continue learning card, Courses for you carousel, streak card,
"How your streak works" sheet, weekly-goal picker (1/2/3/5/7/10h), quick tiles, Latest news.
New `lib/features/streak/`: local storage of study seconds per day; counts only while a video plays
or a document is open; 1 min = a study day; resets after a missed day; week = Mon-Sun.

## Step 4 - Courses, News, Chat
Restyle course list (Explore/Purchased), course detail (progress, rating, curriculum, exam, buy bar),
News list, Chat locked state. Keep all current API wiring and gating rules.

## Step 5 - Profile + My Notes + Certifications + Live Calls + Support
Profile page sections as captured; My Notes (search, grouped by course then lesson, delete);
Certifications and Live Calls restyled; Support ticket screens restyled.

## Step 6 - Video player (`lib/features/courses/...`)
Custom controls (play/pause, +-10s, seek bar, speed sheet, fullscreen), watermark, Notes | Lessons tabs,
timestamped notes with delete, Mark-module-complete gate, SECURE window flag.
Extras: tap a note to seek; remember last position per lesson (resume).

## Step 7 - Document viewer
Continuous page scroll, header (title, page n/N, PREMIUM, search, bookmark), reading-progress line,
bottom bar (prev / All-pages panel / next / night mode), search with orange match highlights,
watermark, pinch-zoom, SECURE flag.
Extras: selection toolbar with Highlight (colours) / Note / Bookmark / Copy; saved-highlights list
that jumps to the page; resume at last page.

## Step 8 - Verify
`flutter analyze`, `flutter test` (fix tests that reference removed Market/old widgets), run on the
emulator and phone, compare screen-by-screen against `design_reference/`. Update PROGRESS.md.

## Risks / open items
- Dart/Flutter version drift: now on Flutter 3.50.1 (Gradle 9.5, AGP 9.3.1, NDK pinned to 27, pdfrx
  capped below 2.7) - see PROGRESS.md before upgrading anything.
- Highlight storage needs a stable way to anchor to text (page number + text range); simple version first.
- Dark theme was never captured from the latest build - will design it from the light tokens.
- Backend docs arrived (`docs/backend/BACKEND_API_STATUS.md`, 20 Nov 2026); its §12 lists where the
  live code differs from the older guide - courses/auth wiring may need updates to match.
