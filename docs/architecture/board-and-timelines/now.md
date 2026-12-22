# Now Screen

The Now tab: what it shows and how it orders the board.

## Now

The navigation title is Kano's greeting `こんまほ〜` in every language (the
tab keeps its **Now** label), and the bar's leading end carries an
**Unofficial** mark, a small Berry capsule as on the web board's header.

### Layout

The board's layout follows the window's `ScreenLayout` and width:

- **One column:** On iPhone and in compact-width iPad windows, and in a wide
  window too narrow for the dashboard, the sections below form one list in
  the [readable column](tabs-and-layout.md), in the order listed. In a wide
  window the spotlight's cover sits beside its details.
- **Dashboard:** In a wide layout (a Mac window, or an iPad window at regular
  width) at least as wide as the side column plus a 440 pt main column, the
  board is two lists side by side, as the web board's wide layout sets the
  next-up stage beside the profile card. The main column holds any failure
  banner, the spotlight ticket with its cover beside its details (above them in
  a column too narrow for both), the Bilibili live card, Coming Up, and
  Recently; the side column (360 pt) after a divider holds the profile card, On
  Sale, and the freshness footer. Each column scrolls on its own, so the
  spotlight stays at the top of the window. Both widths scale with text size,
  and the two columns together are at most 1160 pt wide, centered in a wider
  window.

The board's sections (below any failure banner):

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
  entries (one per event) under **Recently**.
- **EventTicketRow:** Shared ticket row showing the large JST time ("About …"
  or "Time TBA"), relative phrase (clock phrase on today's date or within 12
  hours, otherwise Japan days), title in the content language, and one metadata
  line (platform, type, tag, in progress, pending or suspected cancellation,
  members, sale marks). Live rows turn red with `● Live` and end time; done rows dim; cancelled rows strike through and show
  their state. Tapping opens the entry in **Schedule**.
- **On Sale:** Projection sales with opening and closing JST times.
- **Freshness footer:** One line showing the status summary (warnings,
  running, failed, or not read for a day; the freshness header when healthy),
  turning orange with a warning symbol when the last run failed or any source
  is over a day old. Tapping opens a detail sheet with per-source read times
  and device check time.
- **Navigation subtitle:** "Updated" with the last collection run's JST time,
  adding its Japan day when the run is before today; blank while the run's time
  is unknown or too far ahead of the device clock.

Pull to refresh reloads the dashboard and Coming Up's range; Coming Up also
reloads whenever a new dashboard snapshot arrives.
