# Local HTTPS backend

This tool runs a local checkout of
[`kano-navi`](https://github.com/yexca/kano-navi) with an isolated SQLite snapshot and synthetic, time-relative records. The API
is served through a local HTTPS proxy so the iOS app can use the same transport
rules as production.

Prerequisites are Go (the version `kano-navi`'s `backend/go.mod` requires),
Python 3, OpenSSL, curl and Xcode's `xcrun simctl`; ffmpeg is optional and
gives the seeded X video and GIF their playable files. The tool finds the
`kano-navi` checkout through `KANO_CHECKOUT`, or in a `kano` folder next to
this repository, and never writes inside it. Set `GO` to use a Go binary that
is not on `PATH`.

Run these commands from the iOS repository:

```sh
Tools/local-backend/local-backend start
Tools/local-backend/local-backend restart
Tools/local-backend/local-backend status
Tools/local-backend/local-backend logs
Tools/local-backend/local-backend reseed
Tools/local-backend/local-backend stop
```

`start` builds the backend from the checkout only when none is running, so
after the checkout changes run `restart` to serve its current code.

The default HTTPS endpoint is `https://localhost:8443`. Set
`KANO_LOCAL_HTTPS_PORT` to use another HTTPS port, and
`KANO_LOCAL_BACKEND_PORT` to change the loopback HTTP port used internally.
State, the private CA and leaf certificate, logs, PIDs, the built binaries,
the isolated `.env`, database, empty static directory and cached PNGs live in
`Tools/local-backend/.state/`.

Point the app at the service by running
`Tools/local-backend/local-backend configure-app`; this writes the ignored
`Config/Local.xcconfig`, which only Debug builds read. Remove it with
`unconfigure-app`. A Release build keeps the built-in servers; add
`https://localhost:8443` under **Settings → Server** in it instead. The
generated CA is trusted only by iOS simulators, with:

```sh
Tools/local-backend/local-backend trust-simulators "iPhone 17e" "iPhone 17 Pro Max"
```

The command writes the CA into the trust store of each named simulator (name
or UDID), or of every booted iOS simulator when none is named, the same row `xcrun simctl keychain add-root-cert` writes
(that command hangs on this Xcode). It shuts a booted simulator down for the
write and boots it again. It never changes the macOS login or system keychain.
The database contains synthetic titles,
URLs, posts, events, videos, translations and PNG media. The posts include
photos beside an X video's and a GIF's stills (media `kind`) with their MP4
files when ffmpeg is on `PATH` (`videoUrl`), a post X no longer has
(`deletedOnX`) whose quote has a video still without a file, a post of six
photos, promoted related-account posts, and for the archive's kinds an own
reply to a pooled status with an image, a reply to a status the pool lacks,
an own thread of three posts that one own account reposted, and reposts of
pooled statuses, three by one account in a row (one a year old) and one by
the other; the
own X accounts and one related account have uploaded account avatars in
distinct colors, and another related account's avatar is hidden. `reseed` rebuilds
those records relative to the current Japan time while preserving the server's
schema, so old snapshots intentionally become stale unless reseeded.

The Journey, Works and LINE BLOG reads (`/api/journey`, `/api/works`,
`/api/lineblog` and the reads below them) answer with the bodies the
checkout's build embeds, which are the real archive data. Their media are
runtime files of the checkout: `start` links `data/journey/`, `data/works/`
and `data/lineblog/` of the checkout into the isolated data directory, which
the server only reads, and copies the prebuilt smaller copies from
`data/cache/variants/`. A checkout without those folders serves the reads and
answers 404 `media_not_found` for their media.

`GET /api/works/uploads` joins that real upload list with stored data, so the
seed reads the list from the checkout (`backend/internal/works/`) and keys
synthetic rows to its upload and video IDs: a 320×180 PNG cover in a distinct
color for the newest two dozen uploads and nine in ten of the rest, and a few
stored videos with lengths, one members-only, one of unknown length and
availability, and removed and private ones. Two uploads are gone entirely and
show without a cover. The rest have no stored data, as an upload the service
knows nothing about. Run `reseed` after the checkout's list changes.
