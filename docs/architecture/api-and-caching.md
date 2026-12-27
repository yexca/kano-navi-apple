# API and Caching

## API Contract

The [`kano-navi` Public API](https://github.com/yexca/kano-navi/blob/main/docs/architecture/public-api.md)
owns the server contract, and `kano-navi`'s
[`src/types.ts`](https://github.com/yexca/kano-navi/blob/main/src/types.ts)
defines the exact JSON shapes and closed code sets.

- The models follow the current service only: every field the service always
  sends, such as the dashboard `projection`, the event and video `view`
  objects, `summary.counts`, `accountAvatars`, and `meta.revision`, is
  required, and a response without one fails to decode. A dashboard whose
  `projection.version` is not `1` is an incompatible response: the app keeps
  its last good snapshot and displays that the service needs an update, with
  no local fallback derivation.
- Closed code sets decode into Swift enums with an `unknown(String)` case so a
  new server code degrades to a neutral label instead of failing the response.
  Open strings (`typeCode`, milestone `kind`, store `platform`) stay strings with
  a label table and neutral fallback. A LINE BLOG block or inline of an unknown
  `type` decodes as an unknown case while the rest of the article renders.
- A link the contract allows to be `null` decodes as absent when it is blank,
  not a URL, or a web address without a host, as the web board shows no link
  for an empty one; in `accountAvatars` such an entry is left out, as for an
  account without a saved avatar. Only that link is lost, never its record or
  response. A required link (a post's, quote's, video's, alternate's, live
  room's, or resource's `url`, and the profile's `xUrl` and `youtubeUrl`) is
  the record's only destination, and the dashboard `projection` names records
  by id, so the app does not drop the record: the response fails to decode
  and the last good copy stays on screen.
- Timestamps decode as ISO 8601 with and without fractional seconds. Japan
  dates (`YYYY-MM-DD`) decode into `JapanDate`, not `Date`.
- A Journey milestone `date` preserves its stored precision (`YYYY`, `YYYY-MM`,
  or `YYYY-MM-DD`, matching `datePrecision`) in a `JourneyDate` without guessing
  a day, and `dateEnd` decodes as `JapanDate`.
- Archive reads (Journey, Works, LINE BLOG) supply localized text as
  `{"ja", "zh-CN", "en"}` objects with `null` for missing languages.
  `LocalizedText.resolved(for:fallback:)` selects the content language when
  non-empty, falling back to English, Japanese, then Chinese (or Japanese,
  English, Chinese for LINE BLOG). Release titles, names, and upload fields are
  plain strings shown as written.
- The service writes its media root-relative (`/media/...`, `/assets/...`).
  These resolve under the selected server's address, its path included, as API
  requests do, so a server behind a path prefix
  ([Servers](servers.md#adding-a-server)) serves `<prefix>/media/...`. A
  service with a CDN writes absolute media URLs on the CDN's host instead; these
  are kept as sent, so media may come from a host other than the server's and
  loads over HTTPS only ([Media and viewer](media-and-viewer.md#images)).
- Third-party addresses (`sourceUrl`, `sourcePage`, `archiveUrl`, `watchUrl`,
  link `href`s, post and store pages, and X/YouTube/Bilibili pages) are never
  resolved against the service or fetched; they open via `openURL`. Each one
  passes `OutsideURL` first, which keeps only an `http` or `https` address with
  a host: any other scheme a server sends (`tel:`, the app's own `kanonavi:`
  routes, another app's) gets no link or button. Watch pages for Works platform
  IDs are built in-app (`PlatformVideoIDs`) to match the web board. Addresses
  the app writes itself (settings, mail, calendar subscriptions) do not pass
  through `OutsideURL`.
- `/api/health`'s `lastSync.message` is never displayed; only `status` is used.

Endpoints read by the app and widgets:

- `/api/dashboard?days=7`
- `/api/dashboard/events`
- `/api/dashboard/revision`
- `/api/calendar`
- `/api/posts`, `/api/posts/months`
- `/api/videos`, `/api/videos/months`
- `/api/works`, `/api/works/upload-list`, `/api/works/uploads`
- `/api/journey`
- `/api/lineblog`, `/api/lineblog/posts/{id}`, `/api/lineblog/posts/{id}/comments`
- `/api/calendar.ics` (subscription link only)

Journey, Works, and LINE BLOG reads carry no `revision` and revalidate through
ETags alone.

## Networking, Caching, and Refresh

- `APIClient` is a `Sendable` value built from the base URL and a `URLSession`.
  Requests send `If-None-Match` with the cached ETag; HTTP `304` preserves the
  cached body. When that body no longer decodes, as after an update changes a
  model, the client removes it and asks once more without `If-None-Match`;
  the answer replaces the entry, and a second `304` fails as
  `http(status: 304)`. Failures map to typed `APIError` values: `offline`
  (the device has no connection), `unreachable` (it has one, but no response
  arrived), `http(status)`, `decoding`, `incompatible`, and `cancelled`.
- API requests and the revision stream follow a redirect only to an HTTPS
  address on the same host and port as the request (`RedirectPolicy.sameServer`,
  applied by `RedirectGuard` in `URLSessionTransport` and
  `URLSessionRevisionStream`). The app reads API data from the selected server
  alone, so a redirect to another host or to plain HTTP is not followed: the
  request ends with the redirect response, an `http(status)` failure that keeps
  the last good data on screen.
- `FileResponseCache` stores raw JSON bodies, ETags, and fetch timestamps in
  the caches directory (one JSON file per request); unreadable files are
  removed. `ResponseCache.loadImmediately(key:)` and
  `CalendarReader.cachedResultImmediately(from:to:)` read synchronously on the
  caller's thread at launch so the first frame draws saved data and shows
  "Loading…" only when nothing is cached.
- `CalendarReader` fetches all pages of a date range in server order and builds
  Coming Up's 14-day range, the widget's range from six days before today
  through 13 days ahead, and Schedule's 42-day month grids. The last page is
  `totalPages`, else the page that `total` entries fill at the page size, and
  never past 50 pages; a page that claims another after the last fails the
  read as `decoding`, so a listing that never ends is not taken as a complete
  range. When the network
  fails and all pages in range are cached, it returns the cached pages marked
  stale (`isStale` / `isFromCache`) with the oldest page's `fetchedAt`. A
  cancelled read throws `APIError.cancelled` and is never answered from the
  cache. The widget extension runs `CalendarReader` against its own container
  cache directory. `APIClient.readResult(_:)` provides the same stale-cache
  fallback for single requests.
- A range that starts today, or a set number of days before it, moves at
  Japan midnight, so its cache key changes then. When the range itself is not
  completely cached, `CalendarReader` uses the complete cached range of the
  same length with the latest earlier start that still covers the first day
  asked for, in `cachedResult(from:to:)` and
  `cachedResultImmediately(from:to:)` as well as after a failed read. A read
  whose first days only keep entries still under way names a later day it
  needs instead (`readResult(from:to:needing:)`): the widget's range needs
  yesterday, so an earlier range stands in only while it holds yesterday.
  - The range's own cached pages always come first, whatever their age: such
    a range is read only on its first day, so a later start is also a later
    read.
  - The result holds only the days asked for, by the service's range rule: an
    event's `startsOn`, or for a sale its `endsOn`, is in range. The days past
    the cached range's end are missing, and `adjacent` is empty.
  - It is marked stale with the cached range's own `fetchedAt`.
  - A range that starts later or does not reach the first day needed is not
    used.
  - Month grids (`month(containing:)`) use their own cached pages only, so a
    month never shows part of another month's data as if it were complete.
- While any of the app's scenes is active, `DashboardStore`
  (`@MainActor @Observable`):
  - opens an SSE connection (`URLSessionRevisionStream` + `SSEDecoder`) to
    `/api/dashboard/events`, waits a random 0–3 second jitter when a pushed
    revision differs from the current snapshot before reloading, and falls back
    to polling `/api/dashboard/revision` every 30 seconds after three consecutive
    stream errors, or at once on HTTP `503`, a `Retry-After`, or any other
    answer that is not an event stream, such as `404` (retrying the stream
    after five minutes, or `Retry-After` when longer); another server error,
    such as a proxy's `502` or `504`, counts as a stream error; without a
    stream source, it polls every 30 seconds;
  - compares each polled or pushed revision with the snapshot's own, so a
    change whose reload fails is reloaded at the next poll or pushed
    revision; while the stream is open, which pushes each revision once, a
    pushed change whose reload fails is also reloaded 30 seconds later;
  - schedules a reload at `projection.nextTransitionAt` for time-dependent
    transitions without a revision bump, and wakes its wait when a refresh
    brings a transition earlier;
  - revalidates every minute via ETag;
  - reloads when a scene becomes active while none was, and on pull to refresh.
- Streaming and polling stop once no scene is active (see
  [Windows](targets-and-platforms.md#windows)). While immediate alerts or timed
  reminders are on, `BackgroundRefreshScheduler` queues a `BGAppRefreshTask`
  (`<bundle-id>.refresh`) on iOS or an `NSBackgroundActivityScheduler` activity
  on macOS, as [Notifications](notifications.md#background-refresh) describes;
  widgets refresh on their own timeline.
- `DashboardStore` exposes `snapshot`, `phase` (`idle`, `loading`,
  `refreshing`, `failed(error)`), `fetchedAt`, and `source` (`cache` until a
  refresh succeeds, then `network`). A refresh that returns an equal dashboard
  leaves `snapshot` and `source` untouched; Coming Up keeps its range when
  entries match, so foreground returns avoid redundant animation. Returning to
  the foreground does not overwrite the live snapshot with disk cache, and a
  failed phase stays visible while the next refresh runs.
- `DocumentModel` (`KanoNavi/Shared/Document/`) wraps single-document archive
  reads (`Journey`, `Works`, `LINE BLOG` index, article, and comments) on
  `APIClient.cached(_:)` and `APIClient.readResult(_:)`. These documents do not
  poll; pull to refresh, **Try Again**, and re-appearing after a failure
  trigger a reload. `DocumentStatusNotice`, `DocumentUnavailableView`, and
  `DocumentView` present saved-copy and error states uniformly; `StatusNotice`
  is shared with `PostTimelineStatusNotice` and `VideoTimelineStatusNotice`.

## Cached and Stale Data on Screen

Every screen preserves what it displays and states where the data came from:

- **Now:** Draws the cached snapshot in place at launch without shifting
  layout. If the first refresh runs longer than one second, an "Updating…"
  capsule floats over the bottom of the list (VoiceOver announces "Showing data
  saved on this device from \<JST date and time\>") and disappears on
  completion. A failed refresh shows an error banner with **Try Again** above
  the content and a footer noting the saved copy or last received snapshot with
  its JST time. Coming Up displays its cached 14-day range, or what is left of
  an earlier day's, while loading and
  shows "Couldn't update the schedule. Showing the copy from \<JST date and
  time\>" with **Try Again** when cached fallback is used.
- **Schedule:** Retains loaded months and day entries on failure, displaying
  each month's notice above it (List shows the active month's notice) with the
  saved JST timestamp and **Try Again**.
- **Posts and Videos:** Read their cached first page synchronously when built,
  displaying "Loading…" only with an empty cache, and read their loaded pages
  again when the dashboard revision changes, pull to refresh, or **Try Again**.
  Failed initial loads, reloads, or next-page fetches keep the timeline on
  screen and display a one-line notice with **Try Again** (at the end of the
  list for a failed next page).
- **Reaching the service again:** Each time `DashboardStore` reads the
  dashboard from the service (`onServiceReached`), Schedule, Posts, and Videos
  read again what a failed read or the cache left on screen, so they recover
  on their own; what is current is not read:
  - Schedule reads such months among the month on screen and the two on each
    side of it; other such months are read again when shown.
  - Posts and Videos read such a timeline, a next page whose read failed, and
    a month index that did not load.
- **Single documents:** `DocumentStatusNotice` shows "Couldn't update this
  page. Showing the copy from \<JST date and time\>" for cached copies, or notes
  that the data already on screen remains visible, with **Try Again**;
  `DocumentUnavailableView` explains offline, unreachable, HTTP status,
  decoding, or update-needed failures when nothing is cached.
- **Widgets:** Show cached data with a cloud mark and "As of \<JST time\>"
  (mark alone in small and rectangular layouts), or "Schedule unavailable" when
  no cached range covers today.

## Related Docs

- [Core boundaries](core-boundaries.md)
- [Media and viewer](media-and-viewer.md)
- [Board and timelines](board-and-timelines.md)
- [Archives](archives.md)
