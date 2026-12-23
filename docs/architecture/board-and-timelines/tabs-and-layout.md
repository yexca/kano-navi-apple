# Tabs and Layout

How the tab bar and sidebar list the screens, how a window routes between
them, and how wide windows lay content out.

The app uses a sidebar-adaptable `TabView` in two presentations:

- **Tab bar** (iPhone, iPad's bar at the top, compact iPad windows): **Now**,
  **Schedule**, **Posts**, **Videos**, and **More**.
- **Sidebar** (macOS, and iPad when the bar at the top turns into one): the
  first four tabs, then More's screens as tabs of their own in two sections,
  **Archive** (**Journey**, **Works**, **LINE BLOG**) and **App**
  (**Settings**, **About**). More is not listed. On macOS the sidebar has only
  **Archive**: Settings and About open in windows of their own (see
  [Targets and platforms](../targets-and-platforms.md)).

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

On wide iPad and Mac windows, reading-focused views (`Posts`, entry details,
`Journey` timeline/milestones, `LINE BLOG` reader/comments, `Settings`,
`Notifications`, and `About`) center their content using
`readableContentWidth()` (672 pt base width, scaling with text size). `Posts`
adds an inspector of its controls beside its column
([Posts screen](posts.md#posts)). `Now` lays its board out as a dashboard
across the window when there is room for it and in the readable column otherwise
(see [Now](now.md#layout)). List indexes (`More`, `LINE BLOG` index), grids
(including the `Videos` grid), `Schedule` months, `Works`, and `MediaViewer`
span the full width and adapt to free resizing and orientation changes; `Works`
switches to shelves, grids, and side-by-side details there
([Archives](../archives.md#wide-works-layout)). The `Videos` feed of compact
windows keeps the readable column ([Videos](videos-and-paging.md#videos)).

## More and Sidebar Tabs

In the tab bar, **More** lists **Journey**, **Works**, and **LINE BLOG**, then
**Settings** and **About**, and pushes each onto its `NavigationStack`. In the
sidebar each of these screens is a tab whose own `NavigationStack` shows it at
the root. Both presentations draw the same screens (`MoreDestinationScreen`),
so a Journey milestone's **View in Works** pushes the release onto the stack it
is in.

- **Settings:** Notifications status, the selected server's name linking the
  server list ([Servers](../servers.md)), Content Language menu, the system App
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
