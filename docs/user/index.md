# User Guide

Kano Navi for iOS and macOS is an unofficial fan app for Kano Mahoro (鹿乃まほろ)
on iPhone, iPad, and Mac. It reads the public
[Kano Navi](https://kano.fans/) status board and brings her upcoming
schedule, recent posts and videos, discography, journey since 2010, and LINE
BLOG archive into one native app.

These pages describe what you see and can do in the app:

- [Now](now.md): what is live or up next, the profile card, Coming Up, On Sale,
  and freshness status.
- [Schedule](schedule.md): the day list and the month grid you pinch from
  dots to titles, entry details, and calendar subscriptions.
- [Posts](posts.md): the post timeline, account filter, month jump, and
  translations.
- [Videos](videos.md): On Air streams, recent videos, kind and platform filters,
  and month jump.
- [Journey](journey.md): milestones since 2010 and the visual archive.
- [Works](works.md): own releases, featured appearances, and uploaded songs.
- [LINE BLOG archive](lineblog.md): her 2015–2019 blog posts, photos, videos,
  and archived comments.
- [Widgets and notifications](widgets-and-notifications.md): Home Screen and
  Lock Screen widgets and on-device reminders.

## Navigation and Settings

The app has five tabs (**Now**, **Schedule**, **Posts**, **Videos**, and
**More**) in a tab bar on iPhone and on iPad. On Mac, and on iPad when you turn
the tab bar into a sidebar, the sidebar lists More's screens directly instead:
**Journey**, **Works**, and **LINE BLOG** under **Archive**, and on iPad
**Settings** and **About** under **App**. On Mac, **Settings…** (`⌘,`) and
**About Kano Navi** are in the app menu and open windows of their own.

On iPad you can open Kano Navi in more than one window. Each window keeps its
own tab and screen, and every window on screen stays up to date.

- **Languages:** The interface supports English, Japanese, and Simplified
  Chinese through your system's per-app language setting (Language & Region on
  Mac). A separate **Content Language** setting under **Settings** chooses the
  language of post text, video titles, schedule titles, and archive
  descriptions (**Same as app**, English, 日本語, or 简体中文).
- **Server:** **Settings → Server** chooses where the app reads the board:
  **Japan Server** (the default) or **Mainland China Server**. **Add Server**
  adds another Kano Navi service by name and HTTPS address, such as one you run
  yourself, including one served under a path (`example.com/kano`); the app
  checks the address before adding it, and a server that redirects to another
  address is not added. An address already in the list, with or without
  `:443`, is not added again. Links a server gives open only when they are web
  pages. Each server keeps its own saved copy, and servers you added can be
  removed. If the server does not answer when you first open the app, **Now**
  offers **Switch Server** too.
- **Appearance:** Light and dark appearances follow your system setting.
- **Japan time:** Event dates and times follow Japan Standard Time (JST).
- **Offline and cached data:** Each screen opens immediately with the copy last
  saved on your device and updates in the background. When the service cannot be
  reached, the saved copy remains visible beside a one-line notice and a **Try
  Again** button; Schedule, Posts, and Videos also update on their own once the
  service can be reached again. An image already on screen stays when a sharper
  copy of it cannot be loaded, for example after rotating or resizing the
  window, or in the image viewer.
- **About:** **About** shows the app icon, name, and version, notes that the
  app is an unofficial fan project, links the selected server's web board,
  the source code of the app and of the service behind it, and the app's
  license (GNU AGPL v3.0), and names the AI models used to build the app.

## Freshness and Official Sources

Kano Navi shows what the service last collected from X, YouTube, bilibili, and
the official shop; it is not a live feed. Schedule entries are marked
**Auto-detected** when read automatically or **Confirmed** when checked by the
board's maintainer. Every post, video, event, and archive item links to its
original public page, and official announcements always take precedence.

## Related Docs

- [How it works](../how-it-works.md)
- [Documentation index](../README.md)
