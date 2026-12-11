# KanoNaviKit Agent Guide

The root [`AGENTS.md`](../../AGENTS.md) invariants apply here. `KanoNaviCore`
holds models, the API client, caches, stores, time, and notification planning;
`KanoNaviComponents` holds the SwiftUI pieces the app and the widgets share.
The [package README](README.md) lists both; open only the page a change needs.

## Boundaries

- `KanoNaviCore` is Foundation-only. `KanoNaviComponents` adds SwiftUI but no
  UIKit, AppKit, navigation, or interactive controls, so widgets can render it.
  `make boundary-check` enforces the imports.
- Model responses on the `kano-navi`
  [Public API](https://github.com/yexca/kano-navi/blob/main/docs/architecture/public-api.md)
  and do not invent fields. When the app needs data the API does not offer,
  change `kano-navi` first instead of working around it here.
- Require dashboard `projection.version == 1` and record `view` objects; do not
  re-derive server decisions locally. Decode closed code sets with an
  `unknown(String)` fallback.
- Read and write JSON dates with `JSONDecoder.kanoNavi()` and
  `JSONEncoder.kanoNavi()` (`Models/DateCoding.swift`, ISO 8601 with
  milliseconds); do not configure a date strategy of your own. Japan dates and
  `Asia/Tokyo` come from `Time/JapanDate.swift`.
- A failed request keeps the last good data and reports its status
  ([Request and failure flow](../../docs/architecture/core-boundaries.md#request-and-failure-flow)).

## Tests

- Swift Testing in `Tests/KanoNaviCoreTests` and `Tests/KanoNaviComponentsTests`;
  run `make test-package`.
- Stub the network with an `APITransport`: `ClosureTransport`, or a transport
  in `Tests/KanoNaviCoreTests/Support` (fixtures, sequences, gates). Never call
  the live API. A test that waits on another task uses `Eventually.wait` from
  the same folder, not a count of yields.
- Layers and fixtures: [Testing](../../docs/development/testing.md#test-scope-and-layers).

## Which Page To Open

| Change | Page |
| --- | --- |
| Models, decoding, API fields | [API contract](../../docs/architecture/api-and-caching.md#api-contract) and the Public API above |
| `APIClient`, ETag cache, SSE and polling, `DocumentModel` | [Networking, caching, and refresh](../../docs/architecture/api-and-caching.md#networking-caching-and-refresh) |
| Stale or cached data notices | [Cached and stale data](../../docs/architecture/api-and-caching.md#cached-and-stale-data-on-screen) |
| Server list, address checks, switching | [Servers](../../docs/architecture/servers.md) |
| Notification planning and diffing | [Notifications](../../docs/architecture/notifications.md) |
| Content language, display codes | [Language](../../docs/architecture/language.md) |
| Shared components the widgets use | [Widget visual style](../../docs/architecture/widgets.md#visual-style-and-shared-views) |
| A new data contract or network read | [Core boundaries](../../docs/architecture/core-boundaries.md) |
