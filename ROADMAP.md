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

## Roadmap

### Phase 0 — fork hygiene + quick wins (client only)

| # | Item | Status / notes |
|---|---|---|
| 0.1 | Rebase `yesh` onto upstream `main` | done — no-op: upstream `main` == our base `3e314789` |
| 0.2 | Tall-page slicing in **paged** reader too | todo — reuse `WebTallPageImage` slices in the paged modes (single/double page) |
| 0.3 | "Next unread chapter" / "Resume" actions on series page + library card | mostly present upstream (Resume button uses firstUnreadChapter) |
| 0.4 | Library "Continue reading" shelf | **done** — horizontal shelf at the top of the library (`continue_reading_shelf.dart`), fed by reader-api `/api/history` (unfinished chapters only); tap → ReaderRoute |
| 0.5 | Random picker ("What should I read?") | already upstream: `randomLibraryEntryAction` |
| 0.6 | History screen polish | **Clear history** done; per-row remove still todo |

### Phase 1 — `reader-api` (own history + stats backend)

Small service of ours: stdlib/python (or FastAPI) + SQLite in `/central-db/reader.db`.
Endpoints: `POST /events`, `GET /history`, `DELETE /history`, `GET /stats`, `GET /lists`, …

| # | Item | Status / notes |
|---|---|---|
| 1.1 | `reader-api` service + compose entry | **done** — `/opt/docker/reader-api`, :8089, tailnet :13443, DB `/central-db/reader.db` |
| 1.2 | Fork writes read events | **done** — `recordReadingProgress()` → `reportReaderApiProgress` (fire-and-forget) |
| 1.3 | History screen reads our ledger | partial — Clear history wipes both; screen itself still Suwayomi-backed; per-entry delete todo |
| 1.4 | Reading stats page | partial — `/more/stats`: totals, streak, last-30-days bars, top series |
| 1.5 | Sync old Suwayomi history into ledger | **done** — `/opt/data/scripts/reader_ledger_import.py` (posts `/api/events` with the original `lastReadAt` as the event time; `--dry-run`) |

### Phase 2 — Lists

| # | Item | Notes |
|---|---|---|
| 2.1 | Custom lists (in reader-api) | create/rename/reorder, add series from series page or library, list covers, list screen |
| 2.2 | Smart lists / saved searches | e.g. `rating>=8 unread`, reading / paused / dropped, "stale > 30d" |
| 2.3 | Import public lists | AniList / MangaDex lists by username → library or external list |
| 2.4 | "Best unread" auto lists | top score, shortest (fewest chapters), newest updates |

### Phase 3 — Discover

Backed by `reader-api` as a cache/proxy (rate limits, one outbound path).

| # | Item | Status / notes |
|---|---|---|
| 3.1 | Discover page (MangaDex popular / trending / latest) | **done (v1)** — `/more/discover`, grid + covers, tap → MangaDex page; still todo: genre chips, add-to-library, a nav tab instead of More |
| 3.2 | AniList trending + recommendations | "because you read X" (AniList recommendations) |
| 3.3 | Offline/source discover | use Suwayomi sources (Browse) — already exists; add global search entry point |
| 3.4 | Personalised feed | from ledger genres/lists; v2 |

### Phase 4 — Extras

- Reading goals + yearly summary.
- Weekly digest via Hermes cron (new chapters, backlog nudge).
- Export/import lists.

## How to build

See the `local-architecture` skill → `references/suwayomi-manga-server.md` § Building the forked Tsumiru
web bundle. Never build inside the hermes container; use the 4g throwaway container, then swap
`/opt/docker/suwayomi/data/webUI` and refresh `/tmp/Tachidesk/webUI-serve`.
