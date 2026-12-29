# Tsumiru fork (xYesh) — feature roadmap

Fork of Suwayomi/Suwayomi-Tsumiru. Web/PWA only (served by Suwayomi as `webUIFlavor=CUSTOM`).
Suwayomi-Server stays stock upstream (content, sources, downloads, chapter state).
Contract = Suwayomi GraphQL. Our additions live in new files so upstream merges stay cheap.

Already done (branch `yesh`):

- WebGL `MAX_TEXTURE_SIZE` probe on web (`utils/web_texture_limit*.dart`).
- `WebTallPageImage` — webtoon pages taller than the GPU texture limit are sliced with a 2D canvas
  and stacked (`reader/.../infinity_continuous/web_tall_page_image*.dart`), `cutTallPages` no longer
  gated to non-web, `webPageIntrinsicSize` for prefetch heights.

## Roadmap

### Phase 0 — fork hygiene + quick wins (client only)

| # | Item | Notes |
|---|---|---|
| 0.1 | Rebase `yesh` onto upstream `main` | brings history filter fix, per-series chapter filters, long-strip memory fixes, Simple Login re-sign-in |
| 0.2 | Tall-page slicing in **paged** reader too | reuse `WebTallPageImage` slices in the paged modes (single/double page) |
| 0.3 | "Next unread chapter" / "Resume" actions on series page + library card | uses `manga.firstUnreadChapter` |
| 0.4 | Library "Continue reading" shelf | recent series with progress, from history |
| 0.5 | Random picker ("What should I read?") | filters: unread, category, min rating |
| 0.6 | History screen polish | date groups, progress bar, per-row remove |

### Phase 1 — `reader-api` (own history + stats backend)

Small service of ours: stdlib/python (or FastAPI) + SQLite in `/central-db/reader.db`.
Endpoints: `POST /events`, `GET /history`, `DELETE /history`, `GET /stats`, `GET /lists`, …

| # | Item | Notes |
|---|---|---|
| 1.1 | `reader-api` service + compose entry | read events (chapter open, page progress, completed), history, stats |
| 1.2 | Fork writes read events | hook into reader progress flush + chapter completion |
| 1.3 | History screen reads our ledger | dedupe per series, real **Clear history** (also zeroes Suwayomi state via GraphQL), delete entry |
| 1.4 | Reading stats page | heatmap calendar, chapters/week, pages, time estimate, streak, per-genre |
| 1.5 | Sync old Suwayomi history into ledger | one-time import from `chapters(lastReadAt>0)` |

### Phase 2 — Lists

| # | Item | Notes |
|---|---|---|
| 2.1 | Custom lists (in reader-api) | create/rename/reorder, add series from series page or library, list covers, list screen |
| 2.2 | Smart lists / saved searches | e.g. `rating>=8 unread`, reading / paused / dropped, "stale > 30d" |
| 2.3 | Import public lists | AniList / MangaDex lists by username → library or external list |
| 2.4 | "Best unread" auto lists | top score, shortest (fewest chapters), newest updates |

### Phase 3 — Discover

Backed by `reader-api` as a cache/proxy (rate limits, one outbound path).

| # | Item | Notes |
|---|---|---|
| 3.1 | Discover tab in bottom nav | MangaDex trending / popular / new, genre chips, add to library |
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
