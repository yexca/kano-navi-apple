# Now Screen

The Now tab: what it shows and how it orders the board.

## Now

The navigation title is Kano's greeting `こんまほ〜` in every language (the
tab keeps its **Now** label), and the bar's leading end carries an
**Unofficial** mark, a small Berry capsule as on the web board's header. The
dashboard hides the title, which stays the window's name, and carries the mark
beside Kano's name instead.

### Layout

The board's layout follows the window's `ScreenLayout` and width:

- **One column:** At a compact width (iPhone, and iPad windows such as Split
  View), and in a wide window too narrow for the dashboard, the sections below
  form one list in the [readable column](tabs-and-layout.md), in the order
  listed. In a wide window the spotlight's cover sits beside its details.
- **Dashboard:** In a wide layout (a Mac window, or an iPad window or a large
  iPhone in landscape at regular width) at least 800 pt wide, the board is
  [one page](#dashboard) with the spotlight beside Coming Up. The least width
  scales with text size, so larger text returns to one column sooner, as
  accessibility sizes do.

Turning a large iPhone or resizing a window can swap one layout for the other.
The board holds the image viewer above both (`nowPictureViewer(_:board:)`), so
an open picture stays open.

In one column the board's sections are (below any failure banner):

- **Profile card:** 128 pt cropped banner (top third in view, or soft fill),
  84 pt round avatar overlapping halfway in a ring of the card background (or
  neutral circle), the tagline (`Virtual Artist · ミリプロ SONA`) as a small
  kicker, display name, small uppercase romanized name, the catchphrase
  (`みんなの毎日を、まほろばに。`), one row of links, and one row of counts.
  In a compact width the card follows the web board's phone card: an 88 pt
  banner, a 64 pt avatar with the display name and romanized name beside it
  (under it at accessibility text sizes), the catchphrase across the card
  below them, and no tagline. Tagline and catchphrase are drawn in the app's
  Berry (`Color.berry`, the web board's accent at text contrast).
  Tagline and catchphrase are untranslated app copy set in Hiragino Sans
  (`Font.japanese`, scaled with their text styles) in every language, since
  the system font gives Japanese text Chinese glyphs under Simplified Chinese.
  Links list an X logo + `@handle` for each X account in
  `resources` (`x.com/<handle>` or `twitter.com`, falling back to `xUrl`), then
  YouTube (`youtubeUrl`) and Bilibili (first `bilibili.com` resource) as round
  logo-only buttons with VoiceOver platform names (the profile card is the
  deliberate exception to the logo-and-name link rule in
  [Design](../../development/design.md)). Narrow cards try tighter spacing, then
  smaller text sizes down to extra small, the same for every handle; the links
  wrap at accessibility text sizes, or when no size fits. Counts show
  `summary.counts` as symbol + number buttons: `upcomingEvents` opens
  **Schedule** on today, `posts` (over `meta.postWindowDays`) opens **Posts**,
  and `videos` (the API's seven-day window) opens **Videos**; each carries its
  full phrase, such as "34 posts in 3 days", as VoiceOver label and pointer
  tooltip. The row is omitted without `summary.counts` and wraps at
  accessibility text sizes. The banner and the avatar open the [image
  viewer](../media-and-viewer.md#image-viewer) over both (banner first),
  captioned with the display name and **Banner** or **Avatar**, which
  VoiceOver also reads for each; VoiceOver reads the display name once as a
  heading.
- **Spotlight ticket and Bilibili live:** Shows `projection.spotlight` (live,
  next with countdown and links, or latest video); a next entry whose event
  `view.state` is `ongoing` and that is not on air is headed **Happening
  Now** without a countdown. Its cover sits above its details, or beside them
  in a wide window, is left out at accessibility text sizes, and opens the
  image viewer captioned with its title. Bilibili `liveNow` renders its own card
  when not in the spotlight.
- **Coming Up:** Lists up to five entries across today and the next 13 Japan
  days via `CalendarReader` (when the service cannot be read, the days left of
  the latest [cached range](../api-and-caching.md#networking-caching-and-refresh)),
  omitting the spotlight's event (matched by `eventId` or shared stream/video
  URLs) and all sale entries (shown in **On Sale**). Entries are grouped under
  **Today**, **Tomorrow**, or weekday + date; empty days are omitted. Live and
  `ongoing` entries stay whatever their start date. The range holds only
  entries starting in it, so the dashboard's `live` and `ongoing` events the
  range lacks join it, such as a stream begun before Japan midnight; the
  dashboard carries this week's events and every started stream not yet over
  (see the `kano-navi`
  [bounded calendar](https://github.com/yexca/kano-navi/blob/main/docs/architecture/public-api/calendar-and-archives.md)).
  An event in both is listed once, with the range's state. An `ongoing`
  entry that is not a stream and began before this week's Monday, such as a
  long exhibition, is in neither, so Coming Up does not list it: the service
  lists it only in a range that holds its first day, however long ago that
  was. Today's other started
  entries remain for three hours after `endsAt` (or `startsAt` when `endsAt` is
  absent). Ends with **See Full Schedule**; when nothing is scheduled in two
  weeks, shows "Nothing scheduled in the next two weeks", a calendar
  subscription control, and up to two recently ended clock-timed dashboard
  entries (one per event) under **Recently**. When everything coming up is
  already in the spotlight or On Sale, the section is left out, link included
  (`NowComingUp.needsColumn`, for the [dashboard](#dashboard)'s column too). It
  stays when nothing is scheduled, since the page says so nowhere else, before
  the first read, and while it has a failed or saved read to report.
- **EventTicketRow:** Ticket row showing the large JST time ("About …"
  or "Time TBA"), relative phrase (clock phrase on today's date or within 12
  hours, otherwise Japan days), title in the content language, and one metadata
  line (platform, type, tag, in progress, pending or suspected cancellation,
  members, sale marks). Live rows turn red with `● Live` and end time; done rows dim; cancelled rows strike through and show
  their state. Tapping opens the entry's details
  (`ScheduleEventDetailView`) in a sheet over Now, from the copy Now holds;
  only **See Full Schedule** and the profile card's upcoming count lead to
  **Schedule**.
- **On Sale:** Projection sales with opening and closing JST times. Tapping
  one opens its details as a Coming Up entry's.
- **Freshness footer:** One line showing the status summary (warnings,
  running, failed, or not read for a day; the freshness header when healthy),
  turning orange with a warning symbol when the last run failed or any source
  is over a day old. Tapping opens a detail sheet with per-source read times
  and device check time.
- **Navigation subtitle:** "Updated" with the last collection run's JST time,
  adding its Japan day when the run is before today; blank while the run's time
  is unknown or too far ahead of the device clock.

### Dashboard

The page scrolls as a whole. Its content is at most 1160 pt wide (scaling with
text size), centered in a wider window; the banner always spans the window.
From the top:

- **Banner:** The profile's banner across the page, under the bar, and on
  under the sidebar with `backgroundExtensionEffect()`. Below the bar it takes
  13% of the page's width, between 108 and 200 pt. The bar's height is read
  outside the page, since what is measured on a view that reaches under the bar
  leaves the bar out.
- **Identity row:** The avatar over the banner's lower edge, the display name
  with the romanized name and the **Unofficial** mark, the catchphrase, and the
  profile card's links at the end of the row, or under the name where the row is
  too narrow. It has no tagline. Banner and avatar open the image viewer as the
  card's do.
- **Failure banner**, when a refresh failed.
- **Hero:** The spotlight on the page's one tinted surface (Berry at 10%), as
  tall as Coming Up beside it, with the time left at display size. Its cover is
  beside the details, above them in a narrow hero, and left out at accessibility
  text sizes. The Bilibili live card is under it.
- **Coming Up:** A 300 pt column (scaling with text size) of the next four
  entries, chosen as in one column, headed by the count of all that are coming
  up beyond those shown elsewhere and **See All**, which opens **Schedule** on
  today. An `EventAgendaRow` is the ticket row for a narrow column: the JST
  time, a bar in the entry's tag color, the title, and the metadata line. The
  day header names the day, so the relative phrase shows only as a clock phrase;
  **Recently**, without day headers, names each entry's date. Where one column
  leaves the section out, the column goes and the hero takes the row. Clicking
  an entry opens its details in a popover anchored to it (`nowEntryPopover`),
  as the wide Schedule does.
- **On Sale:** The sales as cards side by side, each opening its details in
  such a popover.
- **Latest Videos:** One row of the newest videos, as many as fit at 200 pt or
  more, at most eight, headed by the API's seven-day count, with **See All**
  opening **Videos**. They are the `projection.shelf` lead, `works`, `archives`
  and `shorts` merged newest first; reservations belong to Coming Up, and the
  spotlight's video is not repeated.

The bar's trailing end holds the data's status as one button in place of the
navigation subtitle and the freshness footer: the "Updated" line, or the status
summary while the run's time is unknown, after an info symbol, or an orange
warning symbol when the footer would warn. It opens the same detail sheet.

### First Read

Until a dashboard is read or loaded from the cache, Now shows a progress
indicator. When that first read fails, `NowUnavailableView` gives the reason in
one line with **Try Again**. When the server is the reason (it did not answer,
answered with an error, or sent something unreadable), **Switch Server** lists
the [servers](../servers.md#switching) in a menu, and choosing one starts Now
over on it. A device without a connection gets no such menu, since another
server would not answer either.

### Refreshing

Pull to refresh reloads the dashboard and Coming Up's range; Coming Up also
reloads whenever a new dashboard snapshot arrives.
