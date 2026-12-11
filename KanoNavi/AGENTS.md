# App and Widgets Agent Guide

The root [`AGENTS.md`](../AGENTS.md) invariants apply here. This guide covers
`KanoNavi/` and `KanoNaviWidgets/`. Models, networking, and caching live in
`KanoNaviKit` ([its guide](../Packages/KanoNaviKit/AGENTS.md)); screens render
what its stores hold. Open only the page a change needs.

## Platforms

- Put a platform difference in a helper under `KanoNavi/Shared/Platform/`
  ([helper table](../docs/architecture/targets-and-platforms.md#shared-ios-ipados-and-macos-platforms)),
  not in `#if os(...)` inside a screen. `make boundary-check` counts the checks
  elsewhere against `Tools/boundary-allowlist.json`; when a change touches a
  screen listed there, move its checks into a helper and lower the count.
- Keep macOS App Sandbox entitlements limited to outbound client connections
  (`Config/KanoNavi-macOS.entitlements`, `Config/Widgets-macOS.entitlements`).

## UI Contracts

- Follow [Design and interaction](../docs/development/design.md): concise copy,
  platform links as logo and name, low-frequency notices behind an info
  control, one-line error, saved-copy, and empty states
  ([Concise UI rules](../docs/development/design.md#concise-ui-rules)).
- Keep user-facing text in String Catalogs (English base, Japanese, Simplified
  Chinese); translate API display codes in the app
  ([Language](../docs/architecture/language.md)).
- Before finishing a visual change, check the devices, appearances, languages,
  and `AX5` Dynamic Type size in
  [Interaction and responsive review](../docs/development/design.md#interaction-and-responsive-review).

## Tests

- App and widget unit tests use Swift Testing (`KanoNaviTests`,
  `KanoNaviWidgetsTests`); UI tests use XCTest (`KanoNaviUITests`). Run
  `make test-ios`, `make test-ipad`, and `make test-mac` as the change needs.
- Debug-only test hooks are described in
  [Test launches](../docs/development/testing.md#test-launches).

## Which Page To Open

| Change | Page |
| --- | --- |
| Tab bar, sidebar, More, readable width | [Tabs and layout](../docs/architecture/board-and-timelines/tabs-and-layout.md) |
| Now | [Now screen](../docs/architecture/board-and-timelines/now.md) |
| Schedule | [Schedule screen](../docs/architecture/board-and-timelines/schedule.md) |
| Posts | [Posts screen](../docs/architecture/board-and-timelines/posts.md) |
| Videos, timeline paging, Month Picker | [Videos, paging, and month picker](../docs/architecture/board-and-timelines/videos-and-paging.md) |
| Journey, Works, LINE BLOG | [Archives](../docs/architecture/archives.md) |
| Image loading, the viewer, video playback | [Media and viewer](../docs/architecture/media-and-viewer.md) |
| Notifications, background refresh, deep links | [Notifications](../docs/architecture/notifications.md) |
| Widgets | [Widgets](../docs/architecture/widgets.md) |
| Server settings | [Servers](../docs/architecture/servers.md) |
| Windows, targets, schemes, signing | [Targets and platforms](../docs/architecture/targets-and-platforms.md) |
