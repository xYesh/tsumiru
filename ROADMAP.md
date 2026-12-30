# Tsumiru fork (xYesh) — feature roadmap

Fork of Suwayomi/Suwayomi-Tsumiru. Web/PWA only (served by Suwayomi as `webUIFlavor=CUSTOM`).
Suwayomi-Server stays stock upstream (content, sources, downloads, chapter state).
Contract = Suwayomi GraphQL. Our additions live in new files so upstream merges stay cheap.

Already done (branch `yesh`):

- WebGL `MAX_TEXTURE_SIZE` probe on web (`utils/web_texture_limit*.dart`).
- `WebTallPageImage` — webtoon pages taller than the GPU texture limit are sliced with a 2D canvas
  and stacked (`reader/.../infinity_continuous/web_tall_page_image*.dart`), `cutTallPages` no longer
  gated to non-web, `webPageIntrinsicSize` for prefetch heights.
- **Clear history** — History overflow menu → confirm → bulk `updateChapters` resetting
  `isRead=false` + `lastPageRead=0` for every chapter counting as history (that is what makes
  Suwayomi's history filter drop them), then wipes the reader-api ledger.
- **`reader-api` service** (`/opt/docker/reader-api`, :8089, tailnet :13443): SQLite ledger
  `/central-db/reader.db`; the fork posts a progress/complete event from `recordReadingProgress()`;
  `/api/events`, `/api/history`, `/api/stats`, `/api/discover` (MangaDex proxy, 10-min cache).
- **Reading stats screen** (`/more/stats`, bar-chart icon in the History top bar): chapters read /
  series / day streak, last-30-days bar chart, top series.
- **Discover screen** (`/more/discover`, More → Discover): MangaDex popular / trending / latest grid
  with covers; tap opens the MangaDex title page.
- **History from the ledger** — History tab/route is `HistoryLedgerScreen` (`history_ledger_screen.dart`):
  day groups (`Today / Yesterday / date` + `N ch · N series`) from reader-api `GET /api/history/days`
  (per-series title, cover, `Ch. 0–48` chapter ranges), tap → series, ⋮ → Remove from history;
  stats / Clear history / refresh in the top bar.
- **Rebrand** — the v5 badge in-app: `TsumiruLogo`, loading pulse (`TsumiruShimmerIndicator`),
  empty-cover placeholder, about / more / onboarding / login / desktop title bar, and the web boot
  splash. `web/icons/make_brand_assets.py` regenerates them from `icon-source.jpg`; old layered logo
  PNGs removed.

## Roadmap

### Phase 0 — fork hygiene + quick wins (client only)

| # | Item | Status / notes |
|---|---|---|
| 0.1 | Rebase `yesh` onto upstream `main` | done — no-op: upstream `main` == our base `3e314789` |
| 0.2 | Tall-page slicing in **paged** reader too | todo — reuse `WebTallPageImage` slices in the paged modes (single/double page) |
| 0.3 | "Next unread chapter" / "Resume" actions on series page + library card | mostly present upstream (Resume button uses firstUnreadChapter) |
| 0.4 | Library "Continue reading" shelf | **done** — horizontal shelf at the top of the library (`continue_reading_shelf.dart`), fed by reader-api `/api/history` (unfinished chapters only); tap → ReaderRoute |
| 0.5 | Random picker ("What should I read?") | already upstream: `randomLibraryEntryAction` |
| 0.6 | History screen polish | **done** — Clear history (bulk `updateChapters` + ledger wipe) and per-row "Remove from history" action sheet (`7d162e83`) |

### Phase 1 — `reader-api` (own history + stats backend)

Small service of ours: stdlib/python (or FastAPI) + SQLite in `/central-db/reader.db`.
Endpoints: `POST /events`, `GET /history`, `DELETE /history`, `GET /stats`, `GET /lists`, …

| # | Item | Status / notes |
|---|---|---|
| 1.1 | `reader-api` service + compose entry | **done** — `/opt/docker/reader-api`, :8089, tailnet :13443, DB `/central-db/reader.db` |
| 1.2 | Fork writes read events | **done** — `recordReadingProgress()` → `reportReaderApiProgress` (fire-and-forget) |
| 1.3 | History screen reads our ledger | **done** — `HistoryLedgerScreen` (day groups, per-series chapter ranges) via `GET /api/history/days`; per-series remove resets Suwayomi read flags + deletes ledger row |
| 1.4 | Reading stats page | partial — `/more/stats`: totals, streak, last-30-days bars, top series |
| 1.5 | Sync old Suwayomi history into ledger | **done** — `/opt/data/scripts/reader_ledger_import.py` (posts `/api/events` with the original `lastReadAt` as the event time; `--dry-run`) |

### Phase 2 — Lists

Lists = Suwayomi categories (chosen over reader-api lists so Suwayomi stays the source of truth).

| # | Item | Status / notes |
|---|---|---|
| 2.1 | Custom lists | **done** — `LibraryGroupStyle.shelves` (default): continue reading shelf, one horizontal shelf per category, `⋮` → Add books (checkbox picker) / Rename / Move up-down / Delete, `+ New list`, `All series`; series page tag button + "Set categories" menu item; commit `20911244` |
| 2.2 | Smart lists / saved searches | partial — auto shelves on the shelves home: **Updated this week**, **Unread**, **Paused** (started, 30+ days idle), **Top rated unread** (rating set) — computed client-side from `libraryMangaListProvider` in `smartShelvesFor()`; custom saved searches not yet |
| 2.4 | "Best unread" auto lists | partial — Top rated unread covered by 2.2; still todo: shortest (fewest chapters), newest updates |

### Phase 2.5 — PWA delivery

| # | Item | Status / notes |
|---|---|---|
| 2.5.1 | In-app update watcher | **done** — `web/index.html` `#app-update-watcher`: HEADs `main.dart.wasm` ETag on focus/visibility + 60s → "↻ New version — tap to update" pill → clears caches + reloads with `?appv=` (`926f74b4`) |
| 2.5.2 | `/refresh.html` reset page | **done** — diagnostics (SW registrations, cache keys), unregister/clear, two-step navigation (`74a1c21b`, `11282d75`) |
| 2.5.3 | Origin move | **done** — `:8443` stuck in the phone profile → app moved to `:15443` (tailscale serve → 127.0.0.1:8087); `:8443` mapping removed; yeshboard links + docs updated |

### Phase 3 — Discover

Backed by `reader-api` as a cache/proxy (rate limits, one outbound path).

| # | Item | Status / notes |
|---|---|---|
| 3.1 | Discover page (MangaDex popular / trending / latest) | **done (v2)** — `/more/discover`: section switch, MangaDex genre/theme **tag chips** (AND filter via `/api/discover/tags` + `tags=`), each card's **+** opens a source-search dialog (fetchSourceManga SEARCH across installed sources) → Add to library; tap card → MangaDex page. Remaining: proper nav entry (still under More) |
| 3.2 | AniList trending + recommendations | "because you read X" (AniList recommendations) |
| 3.3 | Offline/source discover | use Suwayomi sources (Browse) — already exists; add global search entry point |
| 3.4 | Personalised feed | from ledger genres/lists; v2 |

### Phase 4 — Extras

- Yearly summary.
- Weekly digest — **done (2026-12-30)**: the Monday `weekly-journal-review` bundle now has a **Reading** section (chapters, series, chapter ranges, vs last week) from reader-api `/api/range`; the cron prompt + journal-weekly-review skill ask for a reading line (no separate cron).
- Export/import lists.
- **Journal reading card — done (2026-12-30)** — reader-api `/api/day` (series titles + chapter ranges) and `/api/days` → Journal Log screen 📖 Reading card (`Reaper of the Drifting Moon · 0–48`) and Entries `📖 N ch` vitals line.

## Next up — candidates (ranked, 2026-12-30; Discover v2, smart shelves, journal reading + weekly digest, ledger history + rebrand shipped)

1. **Paged-reader tall-page slicing** (0.2).
2. **Export / import lists** (JSON backup of categories).
3. **Discover nav entry** — Discover in the nav instead of buried in More.
4. **Custom saved-search smart shelves** (2.2 rest) · **shortest-unread / newest-updates** auto shelves (2.4 rest).
5. **AniList trending + “because you read X”** (3.2) · global-search entry point (3.3) · personalised feed (3.4).

*Removed from the roadmap 2026-12-30 (user): reading goals (no reading goals wanted), AniList/MangaDex list import (not required).*

## How to build

See the `local-architecture` skill → `references/suwayomi-manga-server.md` § Building the forked Tsumiru
web bundle. Never build inside the hermes container; use the 4g throwaway container, then swap
`/opt/docker/suwayomi/data/webUI` and refresh `/tmp/Tachidesk/webUI-serve`.
