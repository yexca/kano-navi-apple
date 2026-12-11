# Notifications

Local notifications and scheduled reminders run entirely on device through
`UNUserNotificationCenter` (`KanoNavi/Notifications/` and
`KanoNaviCore/Notifications/`) with no remote push server, device tokens, or App
Group, keeping unsigned and ad-hoc builds functional.

Authorization is requested only when the user enables **Allow Notifications**
in **Settings → Notifications**, never at launch.

## Baseline and Backfill Guard

`FileNotificationStateStore` persists seen post IDs, video IDs, event
snapshots, and live broadcast IDs in Application Support
(`MemoryNotificationStateStore` in tests). `NotificationPlanner` evaluates diffs
deterministically without importing UIKit or `UserNotifications`. Recording the
initial snapshot or re-enabling notifications seeds the baseline without
posting banners. Subsequent checks ignore posts and non-reservation videos
published more than 24 hours earlier so archive backfills never flood alerts.

## Merging Schedule Entries

Alerts, the baseline, and reminders use the entries of the dashboard and the
14-day calendar together. `NotificationPlanner.mergeEvents` is the one rule:
an entry in both takes the copy read from the service most recently
(`ScheduleEventRead.readAt`), since either source can be ahead of the other.
Cached data keeps the time it was saved, so a cached calendar range, or a
dashboard restored from the cache at launch, does not count as newer for being
loaded later.

## Immediate Alerts

Evaluated during background refresh runs (reading `/api/dashboard?days=7` and
the 14-day calendar range) and suppressed while a scene is active so foreground
browsing advances the baseline silently:

- **Live Now:** A scheduled entry entering `live` or an unannounced Bilibili
  `liveNow` stream.
- **Posts:** Individual toggles for Kano's own X posts, Bilibili posts, and
  other accounts' posts promoted onto the board (`promoted`, the
  `promotedPosts` setting, shown as **Agency and Reposts**). A repost is
  someone else's words, so it follows that toggle rather than the one for
  Kano's own X posts, as a related account's post does. Its banner is titled
  with the reposting accounts from `repostedBy` ("Reposted by @account"); a
  related account's post is titled as one. Either names its author below.
- **Videos:** Individual toggles for Works (`work`), Shorts (`short`), and
  Stream Archives (`archive`, off by default). Reservations (`reservation`) are
  skipped because they map to schedule entries.
- **Schedule Updates:** Newly added entries, confirmed cancellations
  (`cancelled`), and time changes, filtered by category (`stream`/`member`,
  `event`, `release`, `sale`) and an optional **Confirmed Entries Only**
  toggle.
- **Members-only:** Global toggle controlling members-only streams, videos, and
  reminders (on by default).

An entry under `cancellation_review` carries cancellation evidence awaiting
confirmation, so it raises no alert; the alert follows once the entry turns
`cancelled`.

Each thread (`live`, `posts`, `videos`, `schedule`) posts at most three banners
per evaluation; four or more updates send the two newest plus a summary banner.

## Background Refresh

The background check is queued while notifications are on and authorized and
anything needs it: an immediate alert or a timed reminder. Each run diffs the
alerts and replans the reminders from the latest schedule. Turning all of them
off, or notifications as a whole, cancels it.

- **iOS / iPadOS:** `BackgroundRefreshScheduler` registers and schedules a
  `BGAppRefreshTask` (`<bundle-id>.refresh`) at least 15 minutes ahead.
- **macOS:** `SystemBackgroundRefreshScheduler` queues an
  `NSBackgroundActivityScheduler` task running roughly every 15–22 minutes
  while the app is open (with or without a visible window). macOS always reports
  background refresh as available, so the system-setting warning appears only
  on iOS/iPadOS.

Each run queues the next task on completion.

A run whose alerts are being posted when notifications are turned off posts no
more of them.

## Timed Reminders

`UNCalendarNotificationTrigger` requests are rebuilt from the 14-day calendar
window whenever notifications are enabled and a new dashboard snapshot arrives,
on foreground entry, and on background entry (before scheduling the next
refresh). They are capped at the 48 nearest future triggers
(`NotificationPlanner.maxScheduledReminders`): the system keeps 64 pending
requests, and the cap leaves room for the at most twelve alerts of one check,
three in each of the four threads. Cached calendar pages stand in while the
fetch runs or if it fails; concurrent reads for one dashboard revision coalesce,
and results older than the latest snapshot are discarded.

Changes to the pending reminders, each a sync or a clear, run one at a time in
the order they are queued. A sync keeps the preferences it was planned with
and stops adding as soon as they change; the change queues its own sync, or a
clear when notifications are off, which runs after it and finds every request
it added. Turning notifications or a kind of reminder off while reminders are
being scheduled therefore leaves only what the new preferences ask for.

- **Streams and events:** Off, at start, 10 minutes before, or 30 minutes
  before (`startsAt` in JST, skipping past entries and those `cancelled` or
  under `cancellation_review`).
- **Merchandise sales:** Sale opening (`sale_start`) and closing (`sale_end`:
  off, 1, 6, or 24 hours before). Date-only sale occurrences fire relative to
  `09:00 JST` on that Japan date.
- Notification titles follow the interface language and item titles follow the
  content language; changing either rebuilds pending reminders.

## Server Switching

Selecting another [server](servers.md) points the controller at its client and
calendar, forgets the last server's dashboard and calendar, and drops the diff
baseline. Baseline writes run in order, so a save already running ends before
the drop, and reads of the baseline wait for both. A snapshot of the last server
that is still being evaluated is discarded. Work that started on the last server
stops at its next step: a background check, and a reminder sync that a snapshot,
a return to the foreground, or a change of notification settings or language
started. It keeps no dashboard or calendar, saves no baseline, and posts,
schedules, or removes nothing more. A background check before the new server's
first snapshot therefore builds a fresh baseline silently instead of alerting
about the difference between two services. Pending reminders stay until the new
server's first snapshot replans them.

## Debugging

`NotificationController.performBackgroundRefresh()` logs revision, immediate
alert count, and scheduled reminder count through `os.Logger` (bundle ID
subsystem, `notifications` category). Debug builds expose **Run Background Check
(Debug)** in notification settings, executing a background check roughly five
seconds after the app enters the background (or closes its window on macOS). On
iOS, a real `BGAppRefreshTask` can also be simulated from LLDB after leaving the
app:

```text
e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.yexca.kanonavi.refresh"]
```

## Deep Links

`NotificationRoute` and `AppRouter` handle `kanonavi://` URLs:

- `kanonavi://now`
- `kanonavi://posts`
- `kanonavi://videos`
- `kanonavi://event/<id>`
- `kanonavi://schedule?date=<YYYY-MM-DD>`
- `kanonavi://settings/notifications`

Each window has its own `AppRouter` (see
[Windows](targets-and-platforms.md#windows)). A link opened in a window goes to
that window's router through `onOpenURL`; a tapped notification goes to the
window that was active last. When a scene connects on iOS, `AppDelegate`
extracts its URL contexts or tapped notification `routeURL` payload during
scene configuration, and `SceneRouters` hands that route to the router of the
window the scene opens, so its first frame opens directly on the target tab and
focus. That router deduplicates the subsequent `onOpenURL` or notification
delivery once and clears that guard when its scene enters the background. How
Schedule finds a linked entry is in
[Entry links](board-and-timelines/schedule.md#entry-links).

## Related Docs

- [API and caching](api-and-caching.md)
- [Widgets](widgets.md)
- [Targets and platforms](targets-and-platforms.md)
