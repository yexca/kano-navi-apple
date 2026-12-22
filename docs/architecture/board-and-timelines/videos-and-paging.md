# Videos, Paging, and Month Picker

The Videos tab, the paging the Posts and Videos timelines share, and the
month picker.

## Videos

Reverse-chronological timeline of dated videos from `/api/videos` (`until`
cursor, 50 videos per page), led on the newest view by an **On Air** section
for `live` / `started` items ahead of scheduled reservations:

- **Layout:** On iPhone and in compact iPad windows, a feed of one card per
  row (16 pt spacing) in the readable column. In wide windows (Mac, iPad at
  regular width) an adaptive grid spans the window: a column for every 240 pt
  (scaling with text size), 16 pt between columns, 24 pt between rows, 20 pt
  window margins, and month headers, notices, and the next-page row across all
  columns. The same card fills a grid cell, so the cover requests a smaller
  copy there.
- **Cards:** 16:9 cover (12 pt corners, requesting the matching width copy)
  with lower-trailing status or duration, lower-leading `Shorts` badge,
  upper-leading availability mark, platform circle, semibold title in content
  language (with translate glyph when translated), and secondary metadata
  line. Context menu previews the cover
  and lists alternate platforms, translation toggle, Copy Link, and Share;
  VoiceOver consolidates each card with custom actions.
- **Filters:** Leading **Kind** (`All`, `Streams`, `Videos`, `Shorts`) and
  **Platform** (`All`, `YouTube`, `Bilibili`) menus apply on-device and fetch
  additional pages until at least ten items match or the timeline ends.
  Trailing **Month** picker queries `/api/videos/months`.
- **Consistency:** Appending pages deduplicates offset shifts. A dashboard
  revision change reloads the loaded pages of the month on screen atomically
  while anchoring the topmost visible video (or inserting above at the very
  top), so a stream that has ended leaves **On Air**; other months read at an
  earlier revision reload when shown. A failed reload keeps the videos and
  shows the update notice.

## Timeline Paging

Shared by **Posts** and **Videos** (`ArchiveMoreRow`): the row at the end of
the list reads the next page while it is on screen, and again each time a
next-page read ends, even one that listed no new items, so a read it skipped
while another ran follows once that one ends. A next-page read waits for a
reload of the loaded pages that is running and goes on from its pages. After a
failed next-page read the row shows **Try Again** and waits: it reads on once a
reload of the loaded pages succeeds, and
[reaching the service again](../api-and-caching.md#cached-and-stale-data-on-screen)
reads the page again.

## Month Picker

Shared by **Posts** and **Videos** (`KanoNavi/Shared/MonthPicker/`): sheet on
iPhone, popover on iPad/Mac. Leads with **Newest**, followed by years from the
current Japan year down to the oldest indexed month in a four-column grid (two
columns at accessibility text sizes). Active months display item counts and
allow selection; empty or future months stay dimmed. Choosing closes the grid,
and the timeline moves to the month: on iOS once the grid has closed, so it is
not rebuilt under the closing animation, and on a Mac as the popover starts to
close, since macOS reports its content gone only late.

The Posts inspector shows the grid a year at a time (`MonthGridYearPager`):
the chosen month's year, or the current one for **Newest**, with arrows to the
years before and after. Choosing a month or **Newest** brings it back to that
year. macOS lays a tab out again each time it is selected, and the buttons of
every year at once took most of the time Posts needs to appear.
