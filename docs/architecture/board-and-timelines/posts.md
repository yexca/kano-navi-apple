# Posts Screen

The Posts tab: its timeline, filters, and post cards.

## Posts

Reverse-chronological timeline from `/api/posts` (`until` cursor, 50 items
per page) of one `kind`: posts (the default, sent without `kind`), own
replies to other accounts, own accounts' reposts, or all of them, where a
repost takes its place at the repost. Items show in blocks, grouped by Japan
month with a dynamic navigation subtitle naming the topmost visible month.
Blocks follow the web board (`PostTimelineBlock`): a post joins the block
after it when that block's first post answers it (`replyToStatusId`) from the
same account, neither promoted, so an own thread reads oldest first, keyed by
its newest post and placed at its first post's time; a repost joins the block
after it when the same account reposted on the same Japan day.

- **Cards:** Grouped inset style (26 pt corners; in the wide `ScreenLayout`
  of Mac windows and regular-width iPads, 12 pt corners and tighter spacing)
  with account avatar (resolved from
  `accountAvatars` then dashboard entries, falling back to profile avatar for
  own posts or handle initial / person symbol for promoted posts), `@handle` or
  `Bilibili` (never mid), JST time, top-right X logo or Bilibili logo/name
  link, content-language text with **Show Original** and its web addresses as
  links (`WebAddressLinks`), up to four ready images
  with `+N`, and nested quoted posts (including deleted/withheld placeholders
  with links). A post with `repostedBy` opens with a muted repost line,
  "Reposted by @account", naming those accounts as one locale list, as the
  web board does; any other promoted post, a related account's, carries the
  **Agency Post** chip (`PostMark`). A post with `deletedOnX: true` shows a
  gray **Deleted** chip (VoiceOver and pointer help: "Deleted from X") in
  place of its X button and links nowhere on X; its quote keeps its own
  link. A quote with `deletedOnX: true` carries the same chip after its
  time and offers no **Open Quoted Post** button.
- **Links and menu:** `WebAddressLinks` links only addresses written out with
  `http://` or `https://`, ending each at the first character an address
  cannot hold, and each passes `OutsideURL`; @handles and hashtags stay text.
  A post, its quote, the status a reply answers, and a reposted status each
  have a context menu (`PostMenu`): **Open Post**, **Copy Text** (the wording
  on screen), **Copy Link**, and **Share**. One without a link offers only
  **Copy Text**.
- **Replies and threads:** A reply (`kind: "reply"`) opens with its
  `replyTo` status above it, joined to the reply's avatar by a connector: a
  24 pt avatar, name, `@handle`, time, two lines of content-language text
  and up to four 52 pt thumbnails, with its own X button or **Deleted**
  chip. An unavailable `replyTo` is one **Replying to @handle** link to where
  it was. A reply's text and translations drop the @handles they open with
  (`PostMentions`, handles of 1–15 characters); an own thread's post drops
  only its own account's. A thread's later posts show a dot and their time
  (with the date once the thread runs past its first Japan day), set in on
  the connector. `ownReposts` are muted lines under the post: the repeat
  mark, "@account reposted", the time and a **Deleted** chip for a repost X
  no longer has.
- **Reposts:** A run of reposts opens with "@account reposted", or "@account
  reposted N posts" and the Japan date with the span of times. Each reposted
  `status` is a compact row: a 32 pt avatar (its `authorAvatarUrl`, else the
  handle's initial), name, `@handle`, original time, two lines of text, the
  X button, and the first image at the trailing edge (stacked under the
  avatar and image at accessibility sizes). The first two rows show; **Show
  N More** reveals the rest. A reposted status's `quote` is not shown. A
  status X deleted carries the **Deleted** chip and links nowhere; a repost
  X deleted carries the chip ("Repost deleted from X"). A shown status's
  time names its year when it is not its post's or repost's.
- **Images:** In the compact layout one image keeps its shape across the
  card and several fill a two-column grid of squares. In the wide layout one
  image keeps its shape at most 300 pt tall (180 pt in a quote), from the
  leading edge, and two to four share one 240 pt block (`PostImageMosaic`;
  144 pt in a quote): side by side, the first beside the other two stacked,
  or two by two. A tile opens the image viewer over its post's ready images, or
  its quote's, captioned with its `alt` and an **Open Post** link (platform
  logo). A media item of `kind` `video` or `gif` is a still and carries a
  round play mark or a GIF tag. With a `videoUrl`, the viewer's page for it
  plays that file ([Video pages](../media-and-viewer.md#video-pages)), a GIF
  looping muted. Without one, the tile opens the post (or the quoted post)
  through `openURL`, where it plays, and in the viewer its caption offers
  **Play Video on X** or **Play GIF on X**; a deleted post's or quote's
  still has no page and opens the viewer. The `+N` tile always opens the viewer, which
  reaches the images it hides. An unknown `kind` shows as a photo. VoiceOver
  reads `alt` (after "Video" or "GIF" for a still) or the kind, with a hint
  saying what the tile does.
- **Controls:** Leading **Type** menu (**Posts**, **Replies**, **Reposts**,
  **All**; its icon is the chosen kind's) and **Filter** menu (**All**, then
  the month index's `accounts.x` and `accounts.bilibili`, which include
  archive-only X accounts and are the same for every kind, with the kind's
  `accountCounts` totals; only **All** until an index loads; unknown/unfollowed
  accounts fall back to **All**), and trailing **Month** picker over the
  kind's `/api/posts/months`. Each kind, start month and account is a
  timeline of its own, and each kind has its own month index. The kind starts
  at **Posts** on launch. An empty timeline names its kind. In the wide
  layout an inspector beside the timeline (`PostTimelineInspector`) holds
  the same choices, the kind and the account as inline pickers and the
  month as **Newest** over the month grid
  [a year at a time](videos-and-paging.md#month-picker), applied at once; it
  shows at first, and the trailing **Hide Filters** / **Show Filters** button
  toggles it per window. While it shows, the toolbar has no Type, Filter or Month
  control; while it is hidden, they return. The compact layout has no
  inspector, not even a hidden one (`wideInspector`): it would sit between
  the navigation bar and the list, and a fast scroll to the top could then
  lay the large title and the list out against each other without end.
- **Consistency:** Appending pages deduplicates offset shifts; revision changes
  or mismatched page revisions reload loaded pages atomically while anchoring
  the topmost visible post (or inserting above at the very top). Reads of the
  loaded pages are numbered as they start (`PostTimelineModel`): a read that
  started before the service changed, or one served from the cache, leaves
  the timeline out of date, so a new revision reads it again at once and
  showing it again reads it too.
