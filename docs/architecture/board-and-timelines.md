# Board and Timelines

The app uses a sidebar-adaptable `TabView` in two presentations:

- **Tab bar** (iPhone, iPad's bar at the top, compact iPad windows): **Now**,
  **Schedule**, **Posts**, **Videos**, and **More**.
- **Sidebar** (macOS, and iPad when the bar at the top turns into one): the
  first four tabs, then More's screens as tabs of their own in two sections,
  **Archive** (**Journey**, **Works**, **LINE BLOG**) and **App**
  (**Settings**, **About**). More is not listed. On macOS the sidebar has only
  **Archive**: Settings and About open in windows of their own (see
  [Targets and platforms](targets-and-platforms.md)).

Each window's `AppRouter` follows the presentation its tabs report through
`tabBarPlacement` and builds the tab list from it. When an iPad switches
presentations, a selected tab the new one does not list moves to the same
screen: a sidebar tab to More opened at that screen, and More to the sidebar tab
of the screen it shows (**Journey** while it shows its list). Only that root
screen carries over. Deep links and cross-tab buttons select tabs uniformly; the
notification settings link opens Settings ▸ Notifications in either
presentation, waiting for the first report when it arrives before the first
frame. On macOS it opens the Settings window on its **Notifications** pane
instead.

On wide iPad and Mac windows, reading-focused views (`Now`, `Posts`, `Videos`,
entry details, `Journey` timeline/milestones, `Works` releases/participation,
`LINE BLOG` reader/comments, `Settings`, `Notifications`, and `About`) center
their content using
`readableContentWidth()` (672 pt base width, scaling with text size). List
indexes (`More`, `Works`, `LINE BLOG` index), grids, `Schedule` months, and
`MediaViewer` span the full width and adapt to free resizing and orientation
changes.

## Now

The navigation title is Kano's greeting `こんまほ〜` in every language (the
tab keeps its **Now** label), and the bar's leading end carries an
**Unofficial** mark, a small Berry capsule as on the web board's header.

Top-to-bottom layout (below any failure banner):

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
  [Design](../development/design.md)). Narrow cards try tighter spacing, cap
  link text at extra-large then large sizes, and scale handles before wrapping
  only at accessibility text sizes. Counts show `summary.counts` as symbol +
  number buttons: `upcomingEvents` opens **Schedule** on today, `posts` (over
  `meta.postWindowDays`) opens **Posts**, and `videos` (the API's seven-day
  window) opens **Videos**; each carries its full phrase, such as "34 posts in
  3 days", as VoiceOver label and pointer tooltip. The row is omitted without
  `summary.counts` and wraps at accessibility text sizes. The banner and
  the avatar open the [image viewer](media-and-viewer.md#image-viewer) over
  both (banner first), captioned with the display name and **Banner** or
  **Avatar**, which VoiceOver also reads for each; VoiceOver reads the
  display name once as a heading.
- **Spotlight ticket and Bilibili live:** Shows `projection.spotlight` (live,
  next with countdown and links, or latest video); a next entry whose event
  `view.state` is `ongoing` and that is not on air is headed **Happening
  Now** without a countdown. Its cover opens the image
  viewer captioned with its title. Bilibili `liveNow` renders its own card
  when not in the spotlight.
- **Coming Up:** Lists up to five entries across today and the next 13 Japan
  days via `CalendarReader` (when the service cannot be read, the days left of
  the latest [cached range](api-and-caching.md#networking-caching-and-refresh)),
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

## Schedule

Monday-first Japan-date months modeled after Calendar. `ScheduleScreen` picks
one of two layouts from `EnvironmentValues.screenLayout` (see
[Targets and platforms](targets-and-platforms.md#shared-ios-ipados-and-macos-platforms)):
the phone layout on iPhone and compact-width iPad, and the
[wide layout](#wide-layout) on a Mac window and regular-width iPad.
`ScheduleModel`, the open entry sheet, and the deep-link handling sit above
both, so an iPad changing width keeps the month and the selected day.

### Phone Layout

The phone layout follows iPhone Calendar:

- **Fixed header:** Active month name (`November 2026`, or `Nov 2026` at
  accessibility sizes) stays pinned as a large-style header without collapsing
  into the navigation bar. The bar holds **Today** (leading) and the mode and
  calendar subscription menus (trailing; `webcal://` to `/api/calendar.ics` in
  the interface language, plus HTTPS share).
- **Modes:** Menu lists **Compact**, **Stacked**, **Details**, divider, and
  **List** (default), persisted in `AppSettings.scheduleModeKey`. The first
  three are named levels of one zoomable grid; the level the grid rests on is
  kept in `AppSettings.scheduleGridLevelKey`. Months draw edge-to-edge with
  only their own days, hairline top rules per week segment, gray weekend
  numerals, and tinted today numerals.
  - **List:** Pins the active month, weekday row, and up to three tag-color
    segments per day capsule (dimmed when all entries are done or cancelled)
    above a pull-to-refresh day list. Vertical dragging translates the active
    and neighboring months smoothly clipped to the month area; crossing one
    third of the month height (with momentum on release) commits the adjacent
    month and animates the four-to-six-week height change (Reduce Motion
    cross-fades). Every day exposes VoiceOver Previous/Next Month actions. Day
    rows omit repeated `JST` suffixes in favor of one "Times in JST" caption
    when timed entries exist; untimed entries sort first, then by start time in
    server order.
  - **Grid:** Vertically scrolling months under the pinned month title and
    weekday row, reading the visible month plus two months on each side. The
    month in view is the first whose weeks reach below the top third of the
    grid (`ScheduleGridGeometry`), so it holds at every row height. Tapping a
    day opens it in **List**.
- **Grid zoom:** The week row's height is the grid's one variable
  (`ScheduleGridZoom`), resting on six levels (`ScheduleGridLevel`, at the
  default text size and scaled with it): Compact 70 pt, Stacked 96 pt, Details
  120 pt, then 164, 232, and 320 pt. What a day draws follows the height
  (`ScheduleGridMarks`): dots below 84 pt, bars below 108 pt, then one tinted
  title line per entry, as many as fit in 17 pt each, with `+n` taking the
  last line and never truncating. Accessibility text sizes fold every level
  to dots.
  - **Pinch:** A vertical `MagnifyGesture` over the grid stretches the rows
    with the fingers, resisting a little past the first and last levels, and
    keeps the week under the pinch's centre at the same point
    (`ScheduleZoomAnchor`, scrolling the week to a unit point worked out from
    its height). On release the rows settle with a spring on the level nearest
    by ratio, a quick flick carrying on to the next level (at once under Reduce
    Motion); the menu then checks Compact, Stacked, or Details for levels with
    titles. The pinch takes priority over the days' buttons and stops the
    grid scrolling while it runs.
  - **Menu and VoiceOver:** Choosing Compact, Stacked, or Details settles on
    that level the same way around the week at the top. Each grid day offers
    VoiceOver **Zoom In** and **Zoom Out** actions that step through all six
    levels.
  - **Drawing:** Week rows alone read the height (`ScheduleWeekHeight`), and
    days read only what to draw, which changes at the thresholds with a
    0.15 s cross-fade, so resizing redraws no day between thresholds and no
    month is indexed again; every grid mark carries its title from the start.
- **Mode transitions and drawing:** List and grid share one underlying day cell
  layout so numerals resize and move in place over a 0.4 s spring (cross-fade
  under Reduce Motion; instant for deep links); List's month turns into the
  grid at the level it rests on. `ScheduleMonthDays` indexes entries off the
  main actor; value equality excluding action closures limits redraws to
  changed days or loaded months. A month's equality does count whether it has
  List's paging actions, which only the month on screen carries, so the
  neighbour a swipe brings on screen gains them. The month name, the
  selection, and the month being read are each read by the small views that
  show them, so a change of month redraws neither the grid nor the screen
  around it.
- **Colors and entries:** Colors derive from `view.typeCode` in `ScheduleTag`
  (`KanoNaviComponents`), falling back to `eventType` when the service omits
  the type code because an activity label (`view.activityCode`) stands in for a
  plain stream, and stay ≥ 4.5:1 on Details tints and widget
  backgrounds. Day entries come from `view.calendarEntries`. Tapping opens a
  detail sheet showing title, JST time, state, type/tag, platforms/links,
  **Confirmed** (when `provenance == "manual"` or `manualLocked` is set) vs.
  **Auto-detected**, sale window, and announcement link. Deep links select
  List for the target date and open the entry sheet when an event ID is given
  (see [Entry Links](#entry-links)).

### Wide Layout

The wide layout (`ScheduleWideContent`) follows Calendar on a Mac and a
regular-width iPad:

- **Toolbar:** A segmented **Month** / **List** control (in the middle of a
  Mac window's toolbar; at the leading end on iPad, where the tab bar takes
  the middle), the calendar subscription menu, and ‹ **Today** ›. The mode
  persists in `AppSettings.scheduleWideModeKey`
  (`ScheduleWideMode`, **Month** by default), separate from the phone
  layout's mode. The month name stands as a fixed header above either mode.
- **Month:** Weeks scroll freely below the short weekday row, each a fifth of
  the space so about five fill it (`ScheduleWideMonthScroll`). Rows follow
  `CalendarMonthScrolling`, after each platform's Calendar: on a Mac, weeks run
  on across months with no gap, days outside the month in view are dimmed
  (the dimming follows the scroll), and scrolling settles on a whole week; on
  iPad, each month starts on rows of its own with blank places around it and
  scrolling stops wherever it is let go. The month with the most days among the
  weeks at least half in view names the header and is the model's month
  (`ScheduleModel.browse(to:)`), so the months around it load as it changes;
  scrolling keeps the selection. The 1st of a month is named with its month
  (`Dec 1`, localized; the number alone where it does not fit), and today sits
  in a Berry capsule, the only day marked. Each day lists its entries from its month's
  `ScheduleMonthDays`: a timed entry as a tag-color dot, title, and JST start;
  an untimed one as its title on its tag's tint (`ScheduleWideEntryLine`). A
  sale's opening and closing calendar entries are two such lines, each on its
  own day with its sale mark (**Opens**, **Closes**) before the title; the
  days between show nothing of the sale. Where a cell leaves the title too
  little room beside the mark, the line drops the mark. A cell narrower than
  the time column drops the times, and entries past the lines that fit
  (measured from a sample line at the current text size) fold into `+n`,
  which never truncates.
- **Month drawing:** The weeks of the months the grid can show are built once,
  with the row holding each day (`ScheduleWideWeekRows`), when those months
  change. Each week reads the month in view itself
  (`ScheduleWideWeekHost`) and draws the grid lines and the dimming over its
  days, so a change of month redraws the weeks on screen but neither the grid,
  the screen around it, nor any day; weeks and days compare as values, so
  scrolling or loading a month redraws only the weeks whose days change.
- **Day popover:** Clicking a day's `+n` opens a popover anchored to the day
  (`ScheduleWideDayPopover`), as Calendar's "more" popover: the day's date,
  a "Times in JST" caption when it has timed entries, and every entry of the
  day as a **List** row. Clicking one shows `ScheduleEventDetailView` in the same popover, with the
  day's date to go back.
- **List:** The phone layout's List month sits in a leading column with the
  selected day circled, beside the month's entries day by day under date
  headers, using the full width for titles. Selecting a day scrolls the
  entries to it or to the next day with entries.
- **Entries:** Clicking an entry opens `ScheduleEventDetailView` in a popover
  anchored to it, which shows a sale's whole window. The pointer highlights
  it, a tooltip (`help`) gives its sale mark, full title, and time, and its
  context menu offers **Show Details**, its platform links, **Original
  Announcement**, and **Copy Link** (the announcement).
- **Selection and links:** **Month** marks no selected day; clicking a day's
  empty space does nothing beyond opening its popover where its entries are
  dots. The model's selected day drives **List**: clicking a day in its month
  selects it and shows the day's month. ‹ **Today** › and the commands keep
  it, and deep links keep the mode on screen, select the target date
  (scrolling **Month** to its week), and open an entry in the sheet.
- **Commands:** View ▸ **Month** (`⌘1`) and **List** (`⌘2`), **Go to Today**
  (`⌘T`), **Previous Month** (`⌘←`), and **Next Month** (`⌘→`)
  (`ScheduleCommands`, also listed for an iPad hardware keyboard). They act only
  while Schedule is on screen, through the `scheduleMonthPaging` and
  `scheduleWideMode` focused scene values; in the phone layout only the paging
  commands apply. In **Month**, ‹ **Today** › and the commands scroll the week
  of today (selecting it) or of the 1st of the month before or after to the
  top (`ScheduleWideScrollRequest`); in **List** they page the month.
- **Accessibility:** Each day reads its full date, today, and its entry count,
  with Previous/Next Month actions and, when it has entries, a **Show
  Entries** action that opens its popover; each entry reads its sale mark,
  title, and time. At accessibility text sizes entries fold into dots, and
  clicking a day with entries opens its popover. Switching modes
  cross-fades, and scrolling by command or control jumps without animation
  under Reduce Motion.

### Entry Links

A link to an entry (a notification, a widget, or a row on **Now**) opens the
entry as the service has it. `ScheduleModel.focusEvent(id:known:)` reads
months after the link arrives, without waiting for reads already running, and
`ScheduleEventSearch` looks in turn at:

1. the months of the copies the app has: the dashboard snapshot's event, and
   the event in a loaded month;
2. the month on screen and the one after it, last month, this month, and next
   month, together;
3. each later month with entries, following the calendar's `adjacent.next`
   for up to four months (`ScheduleEventSearch.laterMonths`). A sale already
   open is found here by its close.

The service has no read of a single entry, so the search reads whole months.
Links come from notifications, widgets and **Now**, which name entries of the
coming days, so the walk of step 3 stays short: a link to an entry the service
no longer has costs at most the months of steps 1 and 2 and four more.

The sheet opens on the event's first calendar day, a sale's opening. An entry
that no month holds opens nothing.

When the service cannot be read, or the answer takes over five seconds while
the app has a copy, the copy received from the service last opens instead: the
dashboard's, a loaded month's, or that of a month read from the cache. A month
of step 1 that cannot be read ends the search. A newer link cancels the one
before it, which then selects and opens nothing.

Reads of a month are numbered as they start (`ScheduleModel`): a month never
goes back from a later read to an earlier one, and a read that started before
the service changed leaves its month out of date, to be read again.

## Posts

Reverse-chronological timeline from `/api/posts` (`until` cursor, 50 items
per page) of one `kind`: posts (the default, sent without `kind`), own
replies to other accounts, own accounts' reposts, or all of them, where a
repost takes its place at the repost. Items show in blocks, grouped by Japan
month with a dynamic navigation subtitle naming the topmost visible month.
Blocks follow the web board (`PostTimelineBlock`): a post joins the block
after it when that block's first post answers it (`replyToStatusId`) from the
same account, neither promoted, so an own thread reads oldest first, keyed by
its newest post and placed at its first post's time; a repost joins the block
after it when the same account reposted on the same Japan day.

- **Cards:** Grouped inset style with account avatar (resolved from
  `accountAvatars` then dashboard entries, falling back to profile avatar for
  own posts or handle initial / person symbol for promoted posts), `@handle` or
  `Bilibili` (never mid), JST time, top-right X logo or Bilibili logo/name
  link, content-language text with **Show Original**, up to four ready images
  with `+N`, and nested quoted posts (including deleted/withheld placeholders
  with links). A post with `repostedBy` opens with a muted repost line,
  "Reposted by @account", naming those accounts as one locale list, as the
  web board does; any other promoted post, a related account's, carries the
  **Agency Post** chip (`PostMark`). A post with `deletedOnX: true` shows a
  gray **Deleted** chip (VoiceOver and pointer help: "Deleted from X") in
  place of its X button and links nowhere on X; its quote keeps its own
  link. A quote with `deletedOnX: true` carries the same chip after its
  time and offers no **Open Quoted Post** button.
- **Replies and threads:** A reply (`kind: "reply"`) opens with its
  `replyTo` status above it, joined to the reply's avatar by a connector: a
  24 pt avatar, name, `@handle`, time, two lines of content-language text
  and up to four 52 pt thumbnails, with its own X button or **Deleted**
  chip. An unavailable `replyTo` is one **Replying to @handle** link to where
  it was. A reply's text and translations drop the @handles they open with
  (`PostMentions`, handles of 1–15 characters); an own thread's post drops
  only its own account's. A thread's later posts show a dot and their time
  (with the date once the thread runs past its first Japan day), set in on
  the connector. `ownReposts` are muted lines under the post: the repeat
  mark, "@account reposted", the time and a **Deleted** chip for a repost X
  no longer has.
- **Reposts:** A run of reposts opens with "@account reposted", or "@account
  reposted N posts" and the Japan date with the span of times. Each reposted
  `status` is a compact row: a 32 pt avatar (its `authorAvatarUrl`, else the
  handle's initial), name, `@handle`, original time, two lines of text, the
  X button, and the first image at the trailing edge (stacked under the
  avatar and image at accessibility sizes). The first two rows show; **Show
  N More** reveals the rest. A reposted status's `quote` is not shown. A
  status X deleted carries the **Deleted** chip and links nowhere; a repost
  X deleted carries the chip ("Repost deleted from X"). A shown status's
  time names its year when it is not its post's or repost's.
- **Images:** A tile opens the image viewer over its post's ready images, or
  its quote's, captioned with its `alt` and an **Open Post** link (platform
  logo). A media item of `kind` `video` or `gif` is a still and carries a
  round play mark or a GIF tag. With a `videoUrl`, the viewer's page for it
  plays that file ([Video pages](media-and-viewer.md#video-pages)), a GIF
  looping muted. Without one, the tile opens the post (or the quoted post)
  through `openURL`, where it plays, and in the viewer its caption offers
  **Play Video on X** or **Play GIF on X**; a deleted post's or quote's
  still has no page and opens the viewer. The `+N` tile always opens the viewer, which
  reaches the images it hides. An unknown `kind` shows as a photo. VoiceOver
  reads `alt` (after "Video" or "GIF" for a still) or the kind, with a hint
  saying what the tile does.
- **Controls:** Leading **Type** menu (**Posts**, **Replies**, **Reposts**,
  **All**; its icon is the chosen kind's) and **Filter** menu (**All**, then
  the month index's `accounts.x` and `accounts.bilibili`, which include
  archive-only X accounts and are the same for every kind, with the kind's
  `accountCounts` totals; only **All** until an index loads; unknown/unfollowed
  accounts fall back to **All**), and trailing **Month** picker over the
  kind's `/api/posts/months`. Each kind, start month and account is a
  timeline of its own, and each kind has its own month index. The kind starts
  at **Posts** on launch. An empty timeline names its kind.
- **Consistency:** Appending pages deduplicates offset shifts; revision changes
  or mismatched page revisions reload loaded pages atomically while anchoring
  the topmost visible post (or inserting above at the very top). Reads of the
  loaded pages are numbered as they start (`PostTimelineModel`): a read that
  started before the service changed, or one served from the cache, leaves
  the timeline out of date, so a new revision reads it again at once and
  showing it again reads it too.

## Videos

Reverse-chronological timeline of dated videos from `/api/videos` (`until`
cursor, 50 videos per page), led on the newest view by an **On Air** section
for `live` / `started` items ahead of scheduled reservations:

- **Cards:** Plain list (16 pt spacing), 16:9 cover (12 pt corners, requesting
  the matching width copy) with lower-trailing status or duration,
  lower-leading `Shorts` badge, upper-leading availability mark, platform
  circle, semibold title in content language (with translate glyph when
  translated), and secondary metadata line. Context menu previews the cover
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
[reaching the service again](api-and-caching.md#cached-and-stale-data-on-screen)
reads the page again.

## Month Picker

Shared by **Posts** and **Videos** (`KanoNavi/Shared/MonthPicker/`): sheet on
iPhone, popover on iPad/Mac. Leads with **Newest**, followed by years from the
current Japan year down to the oldest indexed month in a four-column grid (two
columns at accessibility text sizes). Active months display item counts and
allow selection; empty or future months stay dimmed. Choosing closes the grid,
and the timeline moves to the month once the grid has closed, so it is not
rebuilt under the closing animation.

## More and Sidebar Tabs

In the tab bar, **More** lists **Journey**, **Works**, and **LINE BLOG**, then
**Settings** and **About**, and pushes each onto its `NavigationStack`. In the
sidebar each of these screens is a tab whose own `NavigationStack` shows it at
the root. Both presentations draw the same screens (`MoreDestinationScreen`),
so a Journey milestone's **View in Works** pushes the release onto the stack it
is in.

- **Settings:** Notifications status, the selected server's name linking the
  server list ([Servers](servers.md)), Content Language menu, the system App
  Language / Language & Region link, and a one-line footer telling the two
  languages apart. On Mac the Settings window shows General, Notifications,
  and Server panes.
- **About:** A centered header with the app icon (`AboutIcon`, a 72 pt copy of
  the app icon), the app name, the version, and the unofficial project
  statement; a link to the selected server's web board; links to the app's source
  (`kano-navi-apple`), the service's source (`kano-navi`), and the app's
  license (GNU AGPL v3.0, `AGPL-3.0`); and a footnote naming the
  `AboutCredits.models`.

Settings, Notifications, and About are `Form`s in the grouped style on every
platform, so a Mac window shows the same rounded groups as iPhone and iPad
instead of the Mac's default two-column form.

## Related Docs

- [API and caching](api-and-caching.md)
- [Archives](archives.md)
- [Media and viewer](media-and-viewer.md)
- [Design and interaction](../development/design.md)
