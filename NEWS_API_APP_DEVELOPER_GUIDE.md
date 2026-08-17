# News Section — App Developer Integration Guide

> Scope: this document covers **only the News section** — how it works end-to-end between the
> Laravel backend (Admin Panel) and the Flutter mobile app, and the exact API contract needed
> to safely pull real data into the app. For every other module (Auth, Certificates, Courses,
> etc.) see `FLUTTER_APP_API_GUIDE.md`.
>
> **Last verified against the actual code:** 10 Aug 2026 — `app/Http/Controllers/Api/NewsController.php`,
> `app/Http/Resources/NewsArticleResource.php`, `app/Http/Resources/NewsCategoryResource.php`,
> `app/Models/NewsArticle.php`, `routes/api.php`.

---

## 1. How the News section works, end to end

News articles reach the app through exactly one path, and there is no other way for an
article to become visible:

```
                    ┌─────────────────────────┐        ┌──────────────────────────┐
  External News API │  FetchExternalNewsJob    │        │  Admin writes an article │
  (source: "api")    ───────────────────────►   │  news_articles  │  ◄───────────  directly (source: "admin")
                    └─────────────────────────┘        └──────────────────────────┘
                                    │  every new row is created with
                                    │  status = "pending"
                                    ▼
                         ┌─────────────────────────┐
                         │   Admin Approval Queue   │   Admin clicks Approve or Reject
                         │   (/admin/news)          │   in the Admin Panel
                         └─────────────────────────┘
                                    │
                    status flips to "approved" ───────────► only now is the article
                    (or "rejected", which is a          reachable by GET /api/v1/news
                    dead end — never shown anywhere)
```

Two important guarantees for you as the app developer:

1. **`pending` and `rejected` articles are never returned by the API, under any parameter
   combination.** The filter happens server-side inside the Controller
   (`NewsArticle::where('status', 'approved')`) — it is not something the app has to filter
   out itself, and there is no "show me everything" mode. You will never accidentally leak an
   unapproved article to a user.
2. **There is no distinction in the API response between an article pulled from the external
   News API and one an Admin typed directly into the panel.** Both end up as identical rows in
   the same table, go through the same approval step, and come back in the exact same JSON
   shape. Your app never needs to know or care which one it is.

### 1.1 Sorting

Articles are always returned **newest-published-first** (`ORDER BY published_at DESC`). There
is no way to request a different sort order — don't build a "sort by" UI control expecting the
API to support it, it will simply be ignored.

### 1.2 Categories are independent of articles

Categories (`news_categories`) are a flat, admin-managed list (e.g. "Markets", "IPO",
"Economy"). An article's category is optional — a published article can have **no** category
at all. Your UI must handle `"category": null` gracefully (e.g. show nothing, or an "Uncategorized" chip — your choice, the backend doesn't prescribe it).

Categories are **not** scoped to only categories that currently have an approved article — the
category list endpoint returns every category that exists, including ones with zero published
articles right now. If you're building a filter chip row, don't assume every chip will return
results.

---

## 2. Authentication

Both endpoints require a valid Laravel Sanctum bearer token — the same token your app already
obtains from `POST /api/v1/login` (or `/api/v1/register/verify-otp`) as part of the Auth flow.
There is no separate "News API key" or public/anonymous access — a logged-out user cannot read
news through this API.

**Every request must include:**

```
Authorization: Bearer <token>
Accept: application/json
```

If the header is missing or the token is invalid/expired/revoked, you get a `401` — see
Section 5.

---

## 3. Endpoints

### 3.1 `GET /api/v1/news` — List approved articles

**Full URL (example, adjust host to your environment):** `https://<your-domain>/api/v1/news`

**Auth:** required (`Authorization: Bearer <token>`)

**Query parameters:**

| Parameter | Type | Required | Description |
|---|---|---|---|
| `category_id` | integer | No | When present, only returns articles whose `category_id` matches this value. Omit it (or send an empty string) to get articles from every category. |
| `page` | integer | No | Standard Laravel pagination page number. Defaults to `1`. See Section 3.3 for the pagination envelope. |

There is **no** `per_page` parameter exposed — the page size is fixed server-side at **20**
articles per page (not admin-editable, not overridable by the client). Do not send `per_page`
expecting it to change anything; it will be silently ignored.

**Request example:**

```
GET /api/v1/news?category_id=3&page=2
Authorization: Bearer 1|abcdef1234567890...
Accept: application/json
```

**Success response — `200 OK`:**

```json
{
  "data": [
    {
      "id": 42,
      "title": "Nifty closes at record high amid strong FII inflows",
      "content": "The Nifty 50 index closed 1.2% higher today as foreign institutional investors...",
      "image_url": "https://your-domain.com/storage/news/nifty-record.jpg",
      "category": "Markets",
      "published_at": "2026-08-09T14:30:00+00:00"
    },
    {
      "id": 41,
      "title": "RBI holds repo rate steady at 6.5%",
      "content": "The Reserve Bank of India's Monetary Policy Committee voted unanimously...",
      "image_url": null,
      "category": null,
      "published_at": "2026-08-08T09:15:00+00:00"
    }
  ],
  "links": {
    "first": "https://your-domain.com/api/v1/news?page=1",
    "last": "https://your-domain.com/api/v1/news?page=5",
    "prev": "https://your-domain.com/api/v1/news?page=1",
    "next": "https://your-domain.com/api/v1/news?page=3"
  },
  "meta": {
    "current_page": 2,
    "from": 21,
    "last_page": 5,
    "links": [ { "url": null, "label": "&laquo; Previous", "active": false }, ... ],
    "path": "https://your-domain.com/api/v1/news",
    "per_page": 20,
    "to": 40,
    "total": 92
  }
}
```

#### Field-by-field reference — one article object inside `data[]`

| Field | Type | Nullable? | Notes |
|---|---|---|---|
| `id` | integer | No | Stable, permanent identifier. Safe to use as a local cache/DB primary key. |
| `title` | string | No | Plain text. Not pre-escaped for HTML — if you render it in a `WebView`/HTML context, escape it yourself; if you render it as native text (`Text` widget), use as-is. |
| `content` | string | No | The full article body. This project has **no** short-description/full-body split — `content` is the entire article text. If you need a preview/snippet on a list screen, truncate it client-side (e.g. first N characters). There's no separate `excerpt` field to ask for. |
| `image_url` | string \| `null` | **Yes** | An absolute, ready-to-load URL. Can point to either (a) the original external News API's own remote image, used as-is, or (b) a file uploaded through the Admin Panel and served from this backend's own storage — **you cannot tell which from the URL, and you don't need to.** Always check for `null` before rendering an `<Image>`/`Image.network` widget — a news article is allowed to have no image at all (Decisions Log item 18: News is Title + Description + *optional* Thumbnail/Image only, never a video). |
| `category` | string \| `null` | **Yes** | The category's **name only** (e.g. `"Markets"`) — not an object, not an ID. If you need the category's `id` (e.g. to pre-select a filter chip after tapping into an article), you must cross-reference it against the separate `GET /api/v1/news-categories` response by name. |
| `published_at` | string \| `null` | **Yes** (see warning below) | ISO 8601 datetime with a UTC offset, e.g. `"2026-08-09T14:30:00+00:00"`. Parse with your platform's standard ISO 8601 parser (`DateTime.parse()` in Dart handles this format natively). |

**⚠️ Known edge case to defend against — a `null` `published_at`:** an admin-authored article
only gets a real `published_at` timestamp automatically at the moment it is approved (a fix
applied 08 Aug 2026 — before that fix, admin-authored articles could sit with a `null`
`published_at` forever). If you ever encounter an old article from before that fix, or any
future data inconsistency, `published_at` could theoretically be `null` for an `approved`
article. **Your app must not crash if `published_at` is `null`** — fall back to "Date
unavailable" or similar rather than assuming the field is always present. This is the single
most important defensive check in this entire integration.

**Explicitly absent from this response — do not build UI expecting these:**
- No `author` field (the Admin Panel doesn't attribute an admin-authored article to a named
  byline in the API — only `created_by_admin_id` internally, which is never exposed).
- No `updated_at` (only `published_at`).
- No `video_url` of any kind — News never carries video, ever (Decisions Log item 18).
- No `slug` — articles are addressed by numeric `id` only.
- No `is_featured`/`is_breaking` flag or similar — there is no "pin to top" mechanism in this
  module; sort order is always strictly by `published_at`.

---

### 3.2 `GET /api/v1/news-categories` — List all categories

**Full URL:** `https://<your-domain>/api/v1/news-categories`

**Auth:** required (`Authorization: Bearer <token>`)

**Query parameters:** none. This endpoint takes no filters and is **not paginated** — it always
returns the full category list in one response, alphabetically ordered by name.

**Request example:**

```
GET /api/v1/news-categories
Authorization: Bearer 1|abcdef1234567890...
Accept: application/json
```

**Success response — `200 OK`:**

```json
{
  "data": [
    { "id": 1, "name": "Economy" },
    { "id": 3, "name": "IPO" },
    { "id": 2, "name": "Markets" }
  ]
}
```

Note this is **not** wrapped in a `links`/`meta` pagination envelope like `/news` is — it's a
plain `JsonResource::collection()`, which only ever produces the `{"data": [...]}` wrapper, no
pagination keys at all. Don't write pagination-handling code for this endpoint; there's nothing
to paginate.

#### Field-by-field reference — one category object inside `data[]`

| Field | Type | Nullable? | Notes |
|---|---|---|---|
| `id` | integer | No | Use this value as `category_id` when calling `GET /api/v1/news?category_id=...`. |
| `name` | string | No | Display label. Unique across all categories (enforced server-side — the Admin Panel cannot create two categories with the same name). |

**Can be empty:** if no Admin has created any categories yet, this returns `{"data": []}` — an
empty array, not an error, not `null`. Your category-filter UI should hide itself gracefully
(not show a broken empty row) in this case.

---

### 3.3 Pagination envelope (applies to `/news` only)

`GET /api/v1/news` uses Laravel's standard `paginate()` output shape. If your HTTP client
layer already has a generic "Laravel paginator" model, reuse it — this endpoint follows the
convention exactly, no customization:

- `data` — the array of article objects for the current page.
- `meta.current_page` / `meta.last_page` / `meta.total` / `meta.per_page` — use these to build
  infinite-scroll or a page indicator. `meta.per_page` will always currently read `20`, but
  read it from the response rather than hardcoding `20` in your app, in case it's ever made
  admin-configurable later.
- `links.next` — `null` when you're on the last page. The simplest infinite-scroll check is:
  `if (response.links.next == null) { stopPaging(); }`.

---

## 4. Recommended request flow for the app

1. On the News tab's first load, fire both requests in parallel:
   - `GET /api/v1/news-categories` → populate filter chips
   - `GET /api/v1/news` (no `category_id`) → populate the "All" feed, page 1
2. When the user taps a category chip: re-call `GET /api/v1/news?category_id={id}`, reset to
   page 1, replace the list (don't try to filter the already-fetched "All" list client-side —
   always re-fetch, since the backend is the single source of truth for what's approved).
3. On scroll-to-bottom: call `GET /api/v1/news?page={current+1}` (and `&category_id=...` if a
   filter is active), append results, stop once `links.next` is `null`.
4. **Do not cache/store `pending` state anywhere in the app** — there is no "preview a pending
   article" mode for App Users; if an article isn't in the `/news` response, it does not exist
   from the app's point of view, full stop.

---

## 5. Error responses you must handle

| HTTP status | When it happens | Response body shape |
|---|---|---|
| `401 Unauthorized` | Missing `Authorization` header, or the token is invalid/expired/revoked (e.g. the user logged out on another device, or an Admin suspended their account). | `{"message": "Unauthenticated."}` |
| `422 Unprocessable Content` | You send a `category_id` value that fails validation (e.g. a non-numeric string). In practice this endpoint has very loose validation — `category_id` isn't required to actually exist as a real category, an unmatched id just returns an empty `data: []`, not an error. A `422` here would only come from a genuinely malformed query string. | `{"message": "...", "errors": {"category_id": ["..."]}}` |
| `429 Too Many Requests` | Not currently rate-limited on these two specific News routes (no `throttle:` middleware is applied to `/news` or `/news-categories` — only the Auth endpoints are throttled). Listed here for completeness in case that changes later; don't rely on the absence of a limit today as a permanent guarantee. | `{"message": "Too Many Attempts."}` |
| `500 Internal Server Error` | An unexpected backend failure. Should not happen in normal operation — if you see this consistently, report it, it indicates a real bug, not a data/permission issue on your end. | `{"message": "Server Error"}` (in production; a full stack trace only appears if the backend is misconfigured to show debug output, which it should never be in production) |

**A `200` with `data: []` is not an error** — it's a completely valid, expected response
meaning "no approved articles currently match this query" (e.g. a brand-new category with
nothing published to it yet, or you've paged past the last page — though in that specific case
you'd get a `422`/empty depending on how far past you go; always check `links.next`/`meta.last_page`
rather than blindly incrementing `page`).

---

## 6. Data-safety checklist for your implementation

Use this as your PR checklist when building the News feature in the app:

- [ ] Every article render path checks `image_url != null` before attempting to load an image.
- [ ] Every article render path checks `category != null` before rendering a category chip/label.
- [ ] Every article render path checks `published_at != null` before formatting a date — falls
      back to a placeholder string instead of crashing a date parser on `null`.
- [ ] `content` is treated as plain text unless you specifically know you're rendering inside
      a `WebView`, in which case you HTML-escape it yourself before injection (the backend does
      **not** pre-sanitize `content` for HTML embedding — it's stored and returned as the
      admin/API-source typed it).
- [ ] Category filtering always triggers a fresh network request — never implemented as a
      client-side filter over a previously-fetched "all articles" list.
- [ ] A `401` anywhere in the News feature triggers the same "session expired, please log back
      in" flow your app already uses elsewhere — not a News-specific error screen.
- [ ] Pagination stops based on `meta.last_page`/`links.next`, never on a hardcoded page count.
- [ ] No UI assumes every category has at least one article, and no UI assumes every article
      has a category.

---

## 7. Questions for the backend team (nothing outstanding right now)

This document reflects the News API exactly as currently implemented and tested end-to-end
(see `PROGRESS_REPORT.md`'s 08 Aug 2026 entry and `MVC_API_ROUTES_DOCUMENTATION.md` Part C).
There are no pending/blocked decisions affecting this module — News is fully built on both the
Admin and API side. If a future need arises (e.g. push notifications on new articles, a
search/`?q=` parameter, or per-article "read" tracking), that would be a **new feature
request**, not something this integration guide is currently missing — raise it with the
backend team as a proposed addition, per this project's standing "no changes without approval"
rule.
