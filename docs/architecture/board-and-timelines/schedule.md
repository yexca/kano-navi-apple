# Schedule Screen

The Schedule tab: its modes, phone and wide layouts, and entry links.

## Schedule

Monday-first Japan-date months modeled after Calendar. `ScheduleScreen` picks
one of two layouts from `EnvironmentValues.screenLayout` (see
[Targets and platforms](../targets-and-platforms.md#shared-ios-ipados-and-macos-platforms)):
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
  only their own days, hairline top rules per week segment, and gray weekend
  numerals. Today's numeral is white in a tinted circle in the grid, which
  has no selected day; in **List**, where the circle marks the selected day,
  today is tinted until it is selected.
  - **List:** Pins the active month, weekday row, and up to three tag-color
    segments per day capsule (dimmed when all entries are done or cancelled)
    above a pull-to-refresh day list. Vertical dragging translates the active
    and neighboring months smoothly clipped to the month area; crossing one
    third of the month height (with momentum on release) commits the adjacent
    month and animates the four-to-six-week height change (Reduce Motion
    cross-fades). A drag that starts before the months have settled catches
    them where they are drawn (`ScheduleMonthDrawnOffset`) and goes on from the
    month they were settling on, so quick swipes each page
    (`ScheduleMonthSettling`). Every day exposes VoiceOver Previous/Next Month
    actions. Day rows omit repeated `JST` suffixes in favor of one "Times in
    JST" caption when timed entries exist; untimed entries sort first, then by
    start time in server order.
  - **Grid:** Vertically scrolling months under the pinned month title and
    weekday row, reading the visible month plus two months on each side. The
    month in view is the first whose weeks reach below the top third of the
    grid (`ScheduleGridGeometry`), so it holds at every row height. The lazy
    stack places a month it has not drawn by the heights of the ones it has,
    and so can move the grid by itself after a scroll; the grid therefore
    scrolls to the month it opens on, or that **Today** brings back, again
    until it has stayed at the top for 60 looks in a row, about a second, or
    until someone moves the grid (`ScheduleGridLanding`). It lets **Today**'s
    animated scroll end first. The months passed on the way do not change the
    title. A change of zoom on the way settles the rows first, then the grid
    goes on to the month: resizing and scrolling at once has SwiftUI draw new
    months off the main thread, which crashes the app. Tapping a day opens it
    in **List**.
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
  the middle) and the calendar subscription menu. ‹ **Today** › follows
  `MonthStepsPlacement`: at the trailing end of a Mac's toolbar, or beside the
  month name on iPad (`ScheduleMonthSteps`), whose bar folds it into an
  overflow menu where the tab bar leaves too little room. The mode persists in
  `AppSettings.scheduleWideModeKey` (`ScheduleWideMode`, **Month** by
  default), separate from the phone layout's mode. The month name stands as a
  fixed header above either mode.
- **Month:** Weeks scroll freely below the short weekday row, each a fifth of
  the space so about five fill it (`ScheduleWideMonthScroll`). Rows follow
  `CalendarMonthScrolling`, after each platform's Calendar: on a Mac, weeks run
  on across months with no gap, days outside the month in view are dimmed
  (the dimming follows the scroll), and scrolling settles on a whole week; on
  iPad, each month starts on rows of its own with blank places around it and
  scrolling stops wherever it is let go. The month with the most days among the
  weeks at least half in view names the header and is the model's month
  (`ScheduleModel.browse(to:)`), so the months around it load as it changes;
  scrolling keeps the selection. The week at the top stays there when the weeks
  change height, as with a resized window or a notice above the grid. The 1st
  of a month is named with its month (`Dec 1`, localized; the number alone
  where it does not fit), and today sits in a Berry capsule, the only day
  marked. Each day lists its entries from its month's `ScheduleMonthDays`: a
  timed entry as a tag-color dot, title, and JST start; an untimed one as its
  title on its tag's tint (`ScheduleWideEntryLine`). A sale's opening and
  closing calendar entries are two such lines, each on its own day with its
  sale mark (**Opens**, **Closes**) before the title; the days between show
  nothing of the sale. Where a cell leaves the title too little room beside the
  mark, the line drops the mark. A cell narrower than the time column drops the
  times, and entries past the lines that fit (measured from a sample line at
  the current text size) fold into `+n`, which never truncates.
- **Month drawing:** The weeks of the months the grid can show are built once,
  with the row holding each day (`ScheduleWideWeekRows`), when those months
  change. Each week reads the month in view itself
  (`ScheduleWideWeekHost`) and draws the grid lines and the dimming over its
  days, so a change of month redraws the weeks on screen but neither the grid,
  the screen around it, nor any day; weeks and days compare as values, so
  scrolling or loading a month redraws only the weeks whose days change.
- **Keeping the week:** The grid's lazy stack sizes weeks it has not drawn at
  heights it drew others at before, so after a change of height it can move by
  itself to weeks months away, at once or during the next scroll to a week.
  `ScheduleWideLanding` holds the week that belongs at the top: until it is
  there, the weeks in view name no month, and the grid scrolls to it again, up
  to eight times. Someone scrolling the grid ends that. The old heights can
  also leave the week up to half its height off, so the grid replaces the stack
  (`ScheduleWideStackRenewal`): at once for a change on its own, such as a
  zoomed window or a notice, and once more at the end of a run of changes, such
  as dragging a window's edge, since a new stack takes longer to draw.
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
  top (`ScheduleWideScrollRequest`), and the header names the month it brings
  into view at once, so another step goes on from there; in **List** they page
  the month.
- **Accessibility:** Each day reads its full date, today, and its entry count,
  with Previous/Next Month actions and, when it has entries, a **Show
  Entries** action that opens its popover; each entry reads its sale mark,
  title, and time. At accessibility text sizes entries fold into dots, and
  clicking a day with entries opens its popover. Switching modes
  cross-fades, and scrolling by command or control jumps without animation
  under Reduce Motion.

### Entry Links

A link to an entry (a notification or a widget) opens the entry as the service
has it. `ScheduleModel.focusEvent(id:known:)` reads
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
Links come from notifications and widgets, which name entries of the coming
days, so the walk of step 3 stays short: a link to an entry the service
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
