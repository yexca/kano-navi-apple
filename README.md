<h1 align="center">Kano Navi for iOS and macOS</h1>

<p align="center">
  <b>Kano Mahoro's next stream, schedule, posts, and journey on iPhone, iPad, and Mac.</b><br>
  An unofficial fan app for 鹿乃まほろ, powered by the Kano Navi public board.
</p>

<p align="center">
  <a href="https://github.com/yexca/kano-navi-apple/releases/latest"><b>Download</b></a> ·
  <a href="docs/user/index.md">User guide</a> ·
  <a href="https://kano.fans/">Web board</a>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/showcase-dark.jpg">
  <img alt="Kano Navi on Mac, iPad, and iPhone: Journey, Posts, and Now" src="docs/assets/readme/showcase.jpg">
</picture>

> [!NOTE]
> Kano Navi is an independent fan project with no official affiliation or
> endorsement. Original announcements always take precedence; see the
> [Disclaimer](#disclaimer).

## Download

Get the latest version from
[Releases](https://github.com/yexca/kano-navi-apple/releases/latest).

| Device          | File                                  | Requires         |
| --------------- | ------------------------------------- | ---------------- |
| iPhone and iPad | `KanoNavi-<version>-iOS-unsigned.ipa` | iOS or iPadOS 26 |
| Mac             | `KanoNavi-<version>-macOS-adhoc.zip`  | macOS 26         |

<details>
<summary><strong>Install on iPhone or iPad</strong></summary>

The IPA is unsigned, so it installs through a sideloading tool that signs it
with your own Apple Account.

1. Download the IPA from the latest release.
2. Install it with a sideloading tool such as AltStore or Sideloadly. With a
   free Apple Account the signature lasts seven days, and the tool refreshes
   it.
3. On the device, turn on **Settings → Privacy & Security → Developer Mode**
   if iOS asks for it, then open Kano Navi.

</details>

<details>
<summary><strong>Install on Mac</strong></summary>

The Mac app is signed to run locally rather than by an Apple Developer
account, so macOS asks you to approve it once.

1. Download the zip from the latest release, open it, and move `KanoNavi` to
   Applications.
2. Open the app. When macOS says it cannot verify the developer, choose
   **Done**.
3. Open **System Settings → Privacy & Security**, choose **Open Anyway** next
   to Kano Navi, and confirm.

</details>

To check a download, run `shasum -a 256 -c SHA256SUMS.txt` in the folder that
holds it and the release's `SHA256SUMS.txt`.

## Features

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/readme/features-dark.jpg">
  <img alt="Schedule's month grid, the Videos timeline, and Works on iPhone, with the Upcoming widget" src="docs/assets/readme/features-light.jpg">
</picture>

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>Now and Schedule</h3>
      <ul>
        <li>What is live or up next, with a countdown and the next two weeks.</li>
        <li>A month grid you pinch from dots to titles; on Mac and iPad, a
          Calendar-style Month and List view.</li>
        <li>Merchandise and ticket windows, and a calendar subscription.</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3>Posts and Videos</h3>
      <ul>
        <li>Posts from X and bilibili with images, quotes, and translations.</li>
        <li>On Air streams and every video, by kind and platform.</li>
        <li>Jump to any month in either timeline.</li>
      </ul>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>Archives</h3>
      <ul>
        <li>Journey: her milestones since 2010 and a gallery of artwork.</li>
        <li>Works: releases, featured works, and searchable song uploads.</li>
        <li>LINE BLOG: her 2015–2019 articles with photos and comments.</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3>Widgets and Alerts</h3>
      <ul>
        <li>Upcoming widgets for the Home Screen, Lock Screen, and Mac
          desktop.</li>
        <li>Alerts for streams, posts, videos, and schedule changes.</li>
        <li>Reminders before streams, events, and sales close.</li>
      </ul>
    </td>
  </tr>
</table>

The app speaks English, Japanese, and Simplified Chinese, with a separate
language for post and video text, in light and dark appearances. The
[User guide](docs/user/index.md) describes every screen and widget.

## Privacy and Servers

- **No account and no tracking.** The app has no sign-in, analytics, or ads,
  and its notifications are scheduled on your device without a push server.
- **One server you choose.** It reads only the Kano Navi board: the Japan
  Server, the Mainland China Server, or another Kano Navi service you run, over
  HTTPS. Links to X, YouTube, bilibili, and shops open in their own apps or
  your browser.
- **Works offline.** Each screen opens with the copy saved on your device and
  keeps it on screen when the board cannot be reached.

## Development

Kano Navi is a SwiftUI app for iOS, iPadOS, and macOS that reads the public API
of the [`kano-navi`](https://github.com/yexca/kano-navi) service. Building it
needs Xcode 27.

- [Local development](docs/development/local-dev.md) and
  [Testing](docs/development/testing.md): setup, build, and checks.
- [How it works](docs/how-it-works.md) and
  [Architecture](docs/architecture/index.md): data flow, modules, and
  boundaries.
- [Commit and release](docs/development/commit-and-release.md) and the
  [Release history](docs/history/index.md).
- [Agent guide](AGENTS.md), [Security](SECURITY.md), and the
  [Documentation index](docs/README.md).

## Disclaimer

- Kano Navi is an independent fan project. It is not affiliated with or
  endorsed by Kano Mahoro, her agency, X, YouTube, bilibili, or LINE.
- Every post, video, event, and archive record links to its original public
  page, which is always authoritative.
- Artwork, artist names, and other third-party content keep their original
  rights; the code license does not grant rights to them.

## License

Created by [yexca](https://github.com/yexca). Kano Navi for iOS and macOS is
free software licensed under the [GNU Affero General Public License v3.0](LICENSE).
