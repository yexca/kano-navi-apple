# Unreleased

<details>
<summary><strong>Now and Schedule</strong></summary>

- The Now profile card shows Kano's tagline and catchphrase in the board's
  Berry, and a row of counts (upcoming entries, recent posts, recent videos)
  that open Schedule, Posts, and Videos. On iPhone it is a compact card with
  a shorter banner, the name beside the avatar, and no tagline.
- The Now tab carries an Unofficial mark at the top of its bar, and its
  title is Kano's greeting, こんまほ〜.
- The Now tab names the last data update in its navigation subtitle; the
  freshness footer shows only the data's status.
- Tapping the Now profile banner, avatar, or spotlight cover opens it in the
  image viewer.
- Schedule's List mode names a labelled stream by its activity, such as
  Gameplay, in the stream color, instead of an unknown type.
- On Mac and on iPad in a full-width window, Schedule looks like Calendar
  there: a Month view whose weeks scroll freely with each day's entries and
  Japan times, a sale's opening and closing marked on their days, and a
  day's entries past what fits in a popover from its +n; a List view with a small
  month beside the month's entries; a Month/List switch and ‹ Today › in the
  toolbar; entry details in a popover with a tooltip and context menu; and
  View menu commands (⌘1, ⌘2, ⌘T, ⌘←, ⌘→). iPhone and Split View iPad keep
  the iPhone layout.
- On iPhone, Schedule's Compact, Stacked, and Details views are one month
  grid: pinching vertically stretches the weeks with your fingers and settles
  on the nearest of six sizes, from dots through bars and titles to taller
  weeks, keeping the week between your fingers in place. The view menu still
  offers Compact, Stacked, and Details and checks the one you land on, and
  VoiceOver offers Zoom In and Zoom Out on each day.
- On Mac, scrolling Schedule's Month view stays smooth as it moves into
  another month.
- An entry under way without a broadcast, such as an offline event, reads
  In progress in Schedule and Coming Up, stays in Coming Up until it ends,
  and heads the Now spotlight as Happening Now without a countdown.
- Without a connection, Coming Up keeps listing the saved entries after
  midnight in Japan instead of going blank.
- Opening an entry from Now, a notification, or a widget shows it with its
  current time, including entries just added, rescheduled, or months ahead,
  and sales that opened months ago; when the service cannot be read, the
  copy received last opens.
- Schedule's List mode keeps the VoiceOver Previous Month and Next Month
  actions on the month a swipe brings on screen.
- Coming Up keeps a stream that is still live after midnight in Japan,
  listed once, until the service ends it.
- An entry, post, or video with an empty or broken link loads without that
  link instead of keeping the whole board from loading.
- Schedule and Coming Up stop reading a calendar listing that never ends
  and keep the saved copy instead of loading forever.
- Live and upcoming entries change state on time when an update brings the
  next change closer.
- Opening a link to an entry that no longer exists reads a few months of the
  schedule at most instead of up to two years.
- Schedule reads a month again on its own once the app reaches the service
  after a failed update or while showing a saved copy.

</details>

<details>
<summary><strong>Posts and Videos</strong></summary>

- Pulling a picture down to close the viewer follows the finger from the
  first frame and springs back with the viewer's own motion when let go.
- The Posts and Videos timelines stay smooth to scroll after many pages are
  loaded.
- Post and quote photos open in the image viewer, with a link to the post
  under each.
- Videos and GIFs in posts show a play mark or a GIF tag and open the post on
  X, where they play.
- The month picker in Posts and Videos opens and closes without a stutter;
  a chosen month replaces the timeline once the picker has closed.
- The Posts account filter lists the accounts the service archives, including
  X accounts whose posts appear only in the archive.
- Videos follows the board's updates: a stream that has ended leaves On Air
  while the list keeps your place, and a failed update keeps the videos with
  a notice.
- Loading more at the end of Posts and Videos carries on after a page that
  adds nothing new.
- A post Kano reposted shows its own author and opens with Reposted by and
  the account of Kano's that reposted it, instead of an Agency Post chip.
- Posts reads the timeline again when a read that began before new data
  arrived, or a saved copy shown offline, left it behind.
- Posts and Videos read again on their own once the app reaches the service
  after a failed update or next page, or while showing a saved copy.

</details>

<details>
<summary><strong>Widgets and Notifications</strong></summary>

- Each Upcoming widget has a Server setting to read the Japan Server or the
  Mainland China Server.
- Switching servers in the app starts notifications over from the new
  server's data instead of alerting about the difference between servers.
- The Upcoming widgets keep an entry under way, such as an offline event,
  until it ends, marked In progress with its end time.
- Without a connection, the Upcoming widgets keep listing the saved entries
  after midnight in Japan instead of going blank.
- A reminder for a rescheduled entry fires at its new time.
- A suspected cancellation raises no alert; the Schedule Updates alert
  follows once the cancellation is confirmed.
- Timed reminders stay current from the background check even with every
  immediate alert off.
- An Upcoming widget keeps an entry whose start passes before it next hears
  from the service, marked Started, until the entry ends or for three hours;
  it shows Live once the service confirms the broadcast.
- An alert for a post Kano reposted is titled Reposted by and that account,
  and the Agency and Reposts setting turns it on.
- Turning notifications or a kind of reminder off while reminders are being
  scheduled leaves only the reminders the new settings ask for, and a
  background check stops posting alerts once notifications are off.
- An Upcoming widget keeps a stream that is still live after midnight in
  Japan, listed once, until it ends.
- Switching servers while a change of notification settings or language
  rebuilds reminders leaves none of the previous server's reminders.
- Timed reminders cover the 48 nearest upcoming times, leaving room for the
  alerts of a check.
- The Upcoming widgets keep an entry under way that began earlier in the
  week, such as an exhibition, until it ends.

</details>

<details>
<summary><strong>Platform and Build</strong></summary>

- The app reads the Kano Navi service at its new address, kano.fans, and
  About links the web board there.
- Settings has a Server screen (a pane on Mac) to read the board from the
  Japan Server or the Mainland China Server, or from another Kano Navi service
  added by name and HTTPS address. The app checks an address before adding it,
  each server keeps its own saved copy, and About links the selected server's
  web board.
- Resizing a window on Mac or iPad keeps showing each picture while it moves
  and decodes it once at the size the window stops at, instead of at every
  size on the way.
- The sidebar on Mac and iPad lists Journey, Works, LINE BLOG, Settings, and
  About directly, under Archive and App, in place of More; on Mac it lists the
  archives only. Switching an iPad between the sidebar and the tab bar keeps
  the open screen.
- On Mac, Settings… (⌘,) opens a Settings window with General and
  Notifications panes, and About Kano Navi in the app menu opens an About
  window.
- Settings, Notifications, and About show rounded groups in a centered column
  on wide iPad and Mac windows. About opens with the app icon, name, and
  version, and names the models it was built with in one line.
- About links the app's source code and its license (AGPL-3.0) next to the
  service's source code.
- The Journey toolbar shows its Timeline and Gallery switch as one control,
  without a second capsule behind it.
- Release builds always read the built-in servers; a machine's local server
  override applies to Debug builds only.
- Each release is built from its tag on GitHub and lists the SHA-256
  checksums of its IPA and macOS zip.
- On iPad, each Kano Navi window keeps its own tab and screen, and every
  window on screen keeps updating while another goes to Slide Over or the
  background.
- A server added with a path, such as example.com/kano, shows its images
  and videos.
- An image already on screen stays when a sharper copy of it cannot be
  loaded, such as after rotating or resizing a window or in the image
  viewer, instead of turning into Try Again.
- After an update, saved data the app can no longer read is fetched again
  instead of failing the refresh.
- Links a server sends open only when they are web pages: any other kind of
  address, such as another app's, shows no link or button.
- Images and LINE BLOG videos load over HTTPS only, every redirect
  included; images may still come from the server's CDN.
- Adding a server whose address redirects to another host fails the check:
  add the address the service answers on.
- A board update that fails after the service reports a change, whether a
  check found it or the live connection pushed it, is tried again within 30
  seconds instead of a minute later.
- A brief gateway error, such as a proxy's 502, retries live updates within
  seconds instead of pausing them for five minutes.
- A server address written with :443 is the same server as without it:
  adding it again is refused, and a saved list holding both forms, or a :443
  copy of a built-in server, shows one entry and keeps it selected.

</details>
