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
| 0.6 | History screen polish | **done** — Clear history (bulk `updateChapters` + ledger wipe) and per-row "Remove from history" action sheet (`7d162e83`) |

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

Lists = Suwayomi categories (chosen over reader-api lists so Suwayomi stays the source of truth).

| # | Item | Status / notes |
|---|---|---|
| 2.1 | Custom lists | **done** — `LibraryGroupStyle.shelves` (default): continue reading shelf, one horizontal shelf per category, `⋮` → Add books (checkbox picker) / Rename / Move up-down / Delete, `+ New list`, `All series`; series page tag button + "Set categories" menu item; commit `20911244` |
| 2.2 | Smart lists / saved searches | todo — e.g. `rating>=8 unread`, reading / paused / dropped, "stale > 30d" — as extra auto shelves (computed client-side from `libraryMangaListProvider`) |
| 2.3 | Import public lists | todo — AniList / MangaDex lists by username → Suwayomi categories |
| 2.4 | "Best unread" auto lists | todo — top score, shortest (fewest chapters), newest updates |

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
| 3.1 | Discover page (MangaDex popular / trending / latest) | **done (v1)** — `/more/discover`, grid + covers, tap → MangaDex page; still todo: genre chips, add-to-library, a nav tab instead of More |
| 3.2 | AniList trending + recommendations | "because you read X" (AniList recommendations) |
| 3.3 | Offline/source discover | use Suwayomi sources (Browse) — already exists; add global search entry point |
| 3.4 | Personalised feed | from ledger genres/lists; v2 |

### Phase 4 — Extras

- Reading goals + yearly summary.
- Weekly digest via Hermes cron (new chapters, backlog nudge).
- Export/import lists.

## Next up — candidates (ranked, 2026-12-29)

1. **Discover v2** — genre/tag chips + sort, **add to library from a Discover card** (search Suwayomi sources by title → add + pick first chapter), Discover as a proper nav entry.
2. **Smart auto shelves** — computed on the home page from library data, no server work: *Unread*, *Updated this week*, *Paused (>30d)*, *Top rated unread*.
3. **Reading goal + weekly summary** — chapters/week goal (shared prefs), progress ring on the Stats screen.
4. **Weekly digest (Hermes cron)** — new chapters across the library + backlog nudge → chat message.
5. **Import AniList/MangaDex lists** → Suwayomi categories.
6. **History screen from the ledger** — group by day, from reader-api (ours, not Suwayomi's filter).
7. **Paged-reader tall-page slicing** (0.2).
8. **Export / import lists** (JSON backup of categories).

## How to build

See the `local-architecture` skill → `references/suwayomi-manga-server.md` § Building the forked Tsumiru
web bundle. Never build inside the hermes container; use the 4g throwaway container, then swap
`/opt/docker/suwayomi/data/webUI` and refresh `/tmp/Tachidesk/webUI-serve`.
