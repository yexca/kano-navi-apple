# Servers

The app reads one Kano Navi service at a time, the selected server. Every
service runs the same [`kano-navi`](https://github.com/yexca/kano-navi) Public
API, but each is its own instance with its own records and revisions, so the
app treats a switch as reading a different data source.

## Server List

`ServerList` (`KanoNaviCore`) holds the built-in servers, then the servers the
person added in the order they were added, and the selected server's ID.

- **Built-in servers** come from the build configuration, never from code:
  `API_BASE_URL` (`japan`, the default) and `MAINLAND_API_BASE_URL`
  (`mainlandChina`), exposed as `KanoNaviAPIBaseURL` and
  `KanoNaviMainlandAPIBaseURL` in `Info.plist` and `Widgets-Info.plist` and
  read by `AppConfiguration`. An empty `MAINLAND_API_BASE_URL` ships the build
  without that server. The app localizes built-in names (`serverJapan`,
  `serverMainlandChina`) and cannot remove them.
- **Added servers** (`ServiceServer.custom`) carry the name the person typed
  (the address when left empty) and an ID of `custom-` and a UUID. An address
  already listed, in any form `ServerAddress.parse` reads as the same address,
  is refused (`ServerList.server(at:)`).
- `ServerListStore` saves the added servers (JSON under `customServers`) and
  the selection (`selectedServer`) in `UserDefaults`. An unknown saved
  selection, or removing the selected server, selects the default.
- `ServerList` reads each saved server at its address in the form
  `ServerAddress.parse` gives; a name that was the old form of the address
  follows it. A saved server whose address matches an earlier one, such as
  `example.com:443` after `example.com` or a built-in server, merges into it:
  it is dropped, and a selection of it selects the server it merged into. The
  app therefore keeps reading the same service at launch, and the notification
  baseline, which belongs to the selected service, stays valid. Responses and
  media are cached under that one address.

## Adding a Server

`ServerAddress.parse` reads a typed address: a bare host gets `https://`, the
host is lowercased, and the default port `443` and a trailing slash are
dropped, so each service has one address. Another scheme, user info, a query,
or a fragment is refused, so every server is HTTPS and the app needs no App
Transport Security exception. A path is kept, for a service behind a path
prefix: API requests and the service's root-relative media routes both resolve
under it ([API and caching](api-and-caching.md)).

Before adding the address, `ServerCheck.verify` reads `/api/dashboard?days=1`
from it without caching. The address is added and selected only when the
dashboard decodes with `projection.version` `1`; no response is reported as
unreachable and any other response as incompatible. The read follows a
redirect only on the same host, as every API request does
([API and caching](api-and-caching.md#networking-caching-and-refresh)), so an
address that redirects to another host is incompatible: the person adds the
address the service answers on.

## Switching

**Settings → Server** selects a server. When Now's first read fails because of
the server, its [failure screen](board-and-timelines/now.md#first-read) offers
the same list in a menu (`NowServerMenu`).

`AppSession` owns the server list and builds `AppServices` (the `APIClient`
and `CalendarReader`) and a `DashboardStore` with its revision stream for the
selected server. `SessionEnvironment` puts them in each scene's environment.
Selecting another server:

- stops the last dashboard store and builds new services and a new store, which
  `AppSession` starts at once while a scene is active;
- restarts each screen that reads the services (`.id` on the client's base
  URL), so Now, Schedule, Posts, Videos, Journey, Works, and LINE BLOG open on
  the new server's saved copy;
- points notifications at the new server and drops the diff baseline (see
  [Notifications](notifications.md#server-switching)).

Responses and media are cached by URL, so each server keeps its own saved copy
and switching back shows it at once. About links the selected server's origin
as the web board.

## Widgets

Widgets cannot read the app's selection without an App Group. Each Upcoming
widget has its own **Server** parameter (`WidgetServer`) offering the built-in
servers, the default first; a built-in server the build leaves out reads the
default. Servers added in the app are not offered. See [Widgets](widgets.md).
