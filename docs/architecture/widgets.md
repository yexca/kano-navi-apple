# Widgets

`KanoNaviWidgets` provides the calendar widgets on iPhone, iPad, and macOS.

## Widget Families and Layouts

- **Upcoming** (`systemSmall`, `systemMedium`, `systemLarge`, and
  `systemExtraLarge` on iPadOS and macOS) leads with the active live entry, or
  the next non-cancelled current entry. An entry whose `view.state` is
  `ongoing` stays current until its `endsAt`. A timed, non-sale entry the
  read lists as `upcoming` whose start passes within the timeline stays
  current as **started** until its `endsAt` or, without one, three hours
  after its start (the service's grace for a timed stream without an end);
  only the next read says whether it is `live`, so the widget never labels it
  live itself:
  - **Small:** State capsule (`● Live` on red, or `In progress`, `Started`
    or `Next`), countdown for today or Japan day for later entries, title (up
    to three lines), and large JST time (or `Ends` and end time while live or
    in progress).
  - **Medium:** Lead entry plus a divider and up to three following entries with
    day, time, and title.
  - **Large:** Header with avatar, "This Week", and JST date range; seven-day
    Japan strip starting today (today filled, up to three tag-colored dots per
    day); lead entry card; and remaining entries grouped under compact day
    headings fitting available height.
  - **Extra Large:** Wide header and seven-day strip above a two-column split
    pairing the lead card with the remaining weekly entries.
  - **Accessibility text sizes:** Medium, Large, and Extra Large switch to a
    day-grouped list with time above title under an "Upcoming" header. Lead
    time and state rows cap scaling at large text sizes to preserve title
    space.
- **Lock Screen** (`accessoryRectangular`, `accessoryInline`) on iOS and iPadOS
  shows the lead entry. Rectangular heads it `Live`, `In progress`, `Started`
  or `Next` above its title and JST time, and caps text scaling at `xxxLarge`
  to keep three fixed lines readable; inline puts its JST time, or `Live`,
  `In progress` or `Started`, before its title.

## Visual Style and Shared Views

- Home Screen widgets use the Berry accent (`#DC4560` light, `#FF7088` dark)
  for capsules and today's marker, cream-to-pink or plum gradients, rounded
  system typography, and tag-colored entry times matching `ScheduleTag` (dimmed
  when done or cancelled).
- Accented/tinted rendering removes the background, switches colors to primary
  style, and collapses the week strip to one dot per day while keeping titles
  and status marks legible.
- Shared views (`KanoNaviComponents`) render JST times, dates, and live state;
  compact one-word sale, members, and cancellation capsules remain
  widget-specific to preserve title space in single-line rows.
- Unavailable, empty, and cached states each fit in one short line; cached
  snapshots show a cloud mark and `As of <JST time>` (mark alone in small and
  rectangular layouts).

## Timeline Provider, Caching, and Deep Links

- `UpcomingProvider` queries `/api/calendar` directly via `CalendarReader` for
  the six Japan days before today through 13 days ahead (`UpcomingLoader`),
  20 days in one read per reload, from the widget's own server, using the
  widget extension's own cache directory, requiring no App Group. The service
  lists an entry in a range by its start day, so the days before today keep
  an entry still under way, with the server's state: a stream that began
  before midnight in Japan while it is live or started, and an `ongoing`
  entry such as an exhibition until it ends. Six days always reach back to
  this week's Monday, as far as **Now**'s Coming Up reaches through the
  dashboard; an entry under way since an earlier day is not shown. Entries of
  those days that are over drop out as past. Failed reads fall back to cached
  pages marked stale (`isStale`): the range's own, or what is left of an
  [earlier day's](api-and-caching.md#networking-caching-and-refresh) while
  it still holds yesterday.
- Timeline entries regenerate at each entry start and end, sale open/close
  boundary, date-only day boundary, and the end of a started entry without an
  `endsAt`, requesting reload at the next transition or within 30 minutes,
  whichever comes first.
- `UpcomingConfigurationIntent` (`AppIntentConfiguration`) provides
  independent **Content Language** and **Server** parameters because widgets
  do not share `AppSettings` across an App Group. **Server** offers the
  built-in servers only ([Servers](servers.md#widgets)).
- Tapping an entry opens `kanonavi://event/<id>`; tapping a day in the strip
  opens `kanonavi://schedule?date=<YYYY-MM-DD>`; tapping elsewhere opens
  today's date in **Schedule**.

## Related Docs

- [Board and timelines](board-and-timelines.md)
- [Notifications](notifications.md)
- [Targets and platforms](targets-and-platforms.md)
