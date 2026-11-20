# Latest-build design reference (captured 2026-11-20 from phone, adb)

Screenshots (`phone_*.png`) were taken from the LATEST build installed on the
phone (package `com.example.tfn`). Document viewer and video player set the
Android SECURE flag, so they can't be screenshotted; their layout is recorded
from the accessibility tree (`ui_doc_viewer.xml`, `ui_video_player.xml`).

## Global look
- Cream background, deep-green primary, gold accent for PREMIUM/price.
- Monospace labels (tab names, section headers, chips); sans for body.
- Top bar: rounded logo tile, "TFN" + "Trade For Nation", round headset
  (support) button, round green-outlined avatar with initials (opens Profile).
- Floating pill bottom nav, 4 tabs: Home, Chat, Courses, News (NO Market tab).
  Selected tab = light-green pill behind icon + label.

## Screens captured
- Home: greeting + first name, streak chip, "Continue learning" card,
  "Courses for you" carousel (See all), streak/weekly-goal card (Goal 3h, editable),
  more content below (not yet scrolled/captured).
- Chat: locked state ("Community Chat is locked", Explore Courses button).
- Courses: search, category chips, Explore/Purchased(count) segmented toggle,
  large course cards (PREMIUM badge, price, rating; Purchased cards show
  "Continue learning" + "Lifetime access").
- Course detail: hero, duration/students/modules tiles, "Your progress" with
  Continue learning, Rate this course (stars + Submit), average rating,
  About, Curriculum (expandable modules, PDF/video lessons), Exam, Buy bar.
- News: search, category chips, list rows with thumbnail.
- Profile: avatar card, stats (Courses/Certificates/Notes), MY LEARNING
  (My notes, Certifications, Live calls), ACCOUNT (email, phone, username,
  change password), PREFERENCES (Appearance System/Light/Dark, Haptic feedback
  System/On/Off), HELP AND LEGAL (Contact support, Terms, Privacy), Log out,
  Delete my account.
- My Notes: empty state; hint says notes are typed under the video.
- Certifications: empty state.
- Live Calls: cards with BUY badge, segment/time-frame, Entry/Target/Stop Loss,
  risk chip, status chip (Expired) and timestamp.

## Document viewer (from accessibility tree)
Back; "Module 1 / Page 1 of 7"; Premium course badge; Search in document;
Bookmark this page; reading-progress bar (14%); watermark "Name · ••••427"
(user name + masked phone); bottom bar: Previous page, Show all pages,
Next page, Switch to night reading; "Module completed" button.
Highlighting UI not seen yet (probably appears on text selection).

## Video player (from accessibility tree)
Watermark (name + masked phone); Premium badge; lesson title; tabs
Notes | Lessons; note input "Type below to save a note at the moment you are
watching"; Save note button; "Finish this module to unlock" gate button.

## Not captured yet
Signup / Login (new design) / Forgot password / OTP, Contact-support form &
ticket list, Home below the fold, dark theme, exam screens, notifications.

## Streak feature (Home screen, captured 2026-11-20)
- Card under "Courses for you": flame icon, "N day streak", subtitle "2h 58m left this week",
  "Studied today" chip (shown once today's minimum is met), progress bar, "X min this week",
  tappable "Goal 3h" + pencil. Tapping the flame opens "How your streak works" sheet.
- Top-bar chip next to greeting also shows flame + streak count (0 before first study).
- Rules (from the in-app sheet): a study day = at least 1 minute of study in a day, counted only
  while a lesson VIDEO is playing or a lesson DOCUMENT is open on screen. Next study day -> +1.
  Not studied yet today -> streak safe until midnight. Miss a whole day -> resets to 0.
- Weekly goal bar sums Mon-Sun study time vs goal, resets every Monday.
  Goal picker bottom sheet options: 1h, 2h, 3h (default, checked), 5h, 7h, 10h.
- Storage: "Study time and streaks are saved on this phone only." (local, no backend).
- Verified live: after ~1 min in a video lesson, "0 min" became "2 min this week" and
  streak went 0 -> 1 with "Studied today".

## Home screen full order (top to bottom)
Top bar -> greeting + streak chip -> Continue learning card -> Courses for you carousel (See all)
-> Streak card -> 2x2 quick tiles (Live calls "Expert calls", Community "Join the chat",
My notes "Your lesson notes", Certificates "Earned so far", each with its own tint)
-> Latest news (See all, 3 rows) -> faint "TFN / Trade For Nation" footer.

## Auth screens (captured 2026-11-20 after logout; phone_auth_*.png)
- Login: centered round TFN logo, "Welcome Back" / "Log in to continue learning", Email|Phone segmented
  toggle (selected = light-green fill), labelled fields ("Email address", "Password" with show/hide eye),
  Phone mode = +91 country picker (flag) + "10-digit number", "Remember me" checkbox, "Forgot password?" link,
  "I agree to the Terms & Conditions" checkbox (link opens Terms), green full-width "Log In",
  "Don't have an account? Sign up", "Need help? Contact support" (headset icon).
- Forgot password ("Reset your Password"): back arrow, lock icon tile, Email|Phone toggle, amber notice
  "Email OTP verification is temporarily disabled. Please use your registered mobile number...",
  phone field, "Send Reset Request".
- Signup ("Create your TFN Account" / "Learn trading and join the community"): Phone (+91), Email,
  Full name, Username ("Choose unique username"), Password ("min 8 char..."), Confirm Password,
  Terms checkbox, "Sign Up", "Already have an account? Log in", "Need help? Contact support".
- Contact Support (logged-out): "Can't log in, or stuck signing up?..." , "Call me" | "WhatsApp me" toggle,
  phone, Subject, Description (optional), Submit.
- Terms & Conditions: top bar + back, version chip "Version v1.3 - 15 Jul 2026", numbered sections
  (About TFN, Education only not investment advice, Risk of loss...), sticky green "I Agree" button.
- Logout: confirm dialog "Log out? You will need to log in again to continue." [Cancel] [Log out].
- Not captured: OTP screen (needs a real signup/OTP send), dark theme.
- NOTE: phone_auth_support.png has an unrelated WhatsApp notification banner overlaid; harmless but delete if you share the folder.

## Document viewer + video player (from 14 photos in ../Video_Document_View.jpg/, taken 2026-11-20 13:46-13:47)
### Document viewer
- Header: back arrow; "Module 1" over "Page N of 7"; gold PREMIUM pill; search icon; bookmark icon.
  Thin gold reading-progress line sits under the header (grows as you go).
- Body: PDF pages stacked in one vertical scroll with grey separators; white pages on cream. A faint
  diagonal watermark "Archisman Saha ....427" (name + masked phone) is drawn across every page.
- Bottom bar: [<] prev | "Page 1 of 7 ^" pill | [>] next | moon button. Below it a grey disabled
  "Module completed" button with a check (enabled/green state is the same shape as video's button).
- Tapping the page pill opens an "All pages" panel ABOVE the bar: horizontal thumbnail strip, each with a
  numbered badge (current page = green border + green badge, others dark-grey badge), plus a
  "Bookmarked (0)" chip (filters to bookmarked pages). Pill chevron flips ^ / v. Page area shrinks to fit.
- Night reading: moon button switches page to dark navy with light text (links turn orange) and the button
  becomes a green sun icon to switch back.
- Search: tapping magnifier turns the header into an X + "Search in document" field ("Type to search the
  document"), up/down arrows, status line "Match 1 of 3 . page 1", matches highlighted ORANGE in the text,
  keyboard shows a blue search key.
- NOT seen in photos: text-selection highlight tool, bookmarked-page list contents (the client's change list in REBUILD_PLAN.md says
  highlighting exists - still unverified).

### Video player
- Top 16:9 area (dark): back arrow overlay, watermark "Name ....427" top-right, centre round pause/play,
  rewind-10 and forward-10 buttons either side, gold progress bar with white thumb, "0:07 / 0:25",
  "1x" speed chip, fullscreen icon.
- Fullscreen = landscape: same controls, title top, vertical-looking seek in rotated phone, "1x" chip and
  exit-fullscreen icon in corners, watermark kept.
- Speed sheet (tap 1x): title "Playback speed"; 0.5x, 0.75x, Normal (green check), 1.25x, 1.5x, 2.0x.
- Under the video: PREMIUM pill, lesson title, pill tabs Notes | Lessons (selected = light-green).
  Notes tab: empty text "No notes yet. Type below to save a note at the moment you are watching."
  Input "Add a note at 0:18" (the time updates live with playback) + round green "+" button.
  Keyboard open -> video stays pinned at top, list area shrinks.
  Lessons tab: card per lesson (equalizer icon when current, title, module name subtitle, mono "Playing").
- Bottom: full-width green "Mark module complete" button with check (before the video is finished the
  real build shows the locked "Finish this module to unlock" version seen in the accessibility dump).
- Seen saved notes: none (list was empty in every photo); tap-note-to-seek behaviour unverified.

## Follow-up photos (14:03-14:04)
- Saved video notes (Notes tab): each note is a rounded card row = tan mono timestamp chip ("0:03"),
  the note text, and an X delete button on the right. Input below still says "Add a note at 0:19"
  (live time) with the green + button.
- My Notes screen (Profile > My notes / Home tile): top bar back + "My Notes" + an icon at far right
  (export/copy-style icon); a "Search your notes" field with magnifier; notes GROUPED by course
  (course title in small uppercase mono, tan colour, e.g. "XERCTVBYNJK210826") then a card per lesson
  ("new test video") listing its notes with the same timestamp chip + text + X.
- Document text selection: the PDF text is real selectable text. Long-press shows green selection handles
  and a green highlight on the word; the floating toolbar offers ONLY "Copy" and "Select all"
  - there is NO Highlight / Note / Bookmark action in it. So the change list's "highlight any portion"
  is not visible in this build (either missing or hidden elsewhere) - treat as a feature to build.
- Viewer supports pinch-zoom (page 3 photo shows a zoomed table clipped at the edges).

## Decisions for the rebuild (2026-11-20)
Extras to add: highlight toolbar, saved highlights list, tap note to seek, resume where you left off.
Storage: phone only (local), same as streak. See ../REBUILD_PLAN.md.
