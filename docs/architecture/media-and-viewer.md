# Media and Viewer

All service-hosted images—Now profile banners, avatars, video covers, post
images, Journey artwork, Works covers, and LINE BLOG pictures—use the shared
loader and viewer in `KanoNavi/Shared/Media/`.

## Images

`MediaImage` renders a file from a `MediaImageSource` (an absolute URL and,
when known, the original pixel dimensions). The URL is the server's media route
resolved against the selected server, or the absolute CDN address the service
sent ([API and caching](api-and-caching.md#api-contract)).

- **Shape.** A fitted image reserves the width offered and the height implied by
  its original aspect ratio before loading so lists do not jump; without known
  dimensions it holds a 3:2 box until decoded. A cropped image fills its
  container frame and aligns around a focus point (`UnitPoint(objectPosition:)`
  for Journey's CSS-style `focus`).
- **Copy selection.** `MediaImageVariant` selects the smallest server `w`
  variant from `kano-navi`'s
  [Resized Copies](https://github.com/yexca/kano-navi/blob/main/docs/architecture/media-cache.md#resized-copies)
  that covers the rendered pixel width (points × display scale; scaled width
  for cropped views) without exceeding the original's width. When original
  width is unknown or no variant qualifies, it requests the original without
  `w`. Because video covers omit pixel dimensions in the API, the video timeline
  treats them as 1920 × 1080 and requests the covering `w` variant (the server
  falls back to the original if smaller).
- **HTTPS only.** `MediaImageDownload` fetches only an `https` address, and
  follows a redirect only to another `https` address, on any host
  (`RedirectPolicy.anyHTTPS`), since a CDN may redirect again. An address that
  is not HTTPS, or a redirect to one, is never followed and shows "Image
  unavailable".
- **Loading and caching.** `MediaImageLoader` is an actor injected via the
  environment. It fetches through a dedicated `URLSession` backed by a 512 MB
  disk `URLCache` in the caches directory (archive assets are immutable and
  served from disk without revalidation once fetched), decodes off the main
  actor with ImageIO to the target size, and retains decoded images in a 128 MB
  LRU memory cache (`MediaImageMemoryCache`) that clears on memory warnings.
  Concurrent views requesting the same URL and size share one fetch and decode;
  in-flight work cancels when all waiting views disappear.
  A view already showing an image waits 150 ms before loading it at a new
  size, so a window being resized fetches and decodes only the size it stops
  at; first loads, new sources, and **Try Again** start at once.
- **First-frame rendering.** While loading, a view draws the largest copy of
  the same file in memory (such as the thumbnail a viewer page opens from)
  from its first frame, and takes that copy's shape when the source has no
  size, so neither a placeholder nor a 3:2 box shows first. When it resolves
  its size, it checks the memory cache synchronously on the main actor to draw
  a hit at that size in the same frame. With
  `\.mediaImageDecodesCachedFilesAtOnce` it also decodes a disk-cached file
  there and then, which costs the main actor up to tens of milliseconds an
  image. Now, a short board, sets it throughout, apart from its Latest Videos
  row; Posts and Videos set it for
  the images they open on, until the list first scrolls
  (`decodesFirstScreenImagesAtOnce()`). Everywhere else, and once those lists
  have scrolled, newly loaded images decode in the background and fade in over
  a sized placeholder.
- **States.** Missing server files (`404 media_not_found`) and non-image bodies
  display "Image unavailable"; failed fetches display a **Try Again** button.
  Both keep the screen's provenance link beside the image. These states appear
  only when nothing is drawn yet: when a picture is on screen (the size drawn
  before a rotation or window resize, or a smaller copy from memory) and a
  load at a new size fails, the picture stays without a status, and the new
  size is tried again the next time the image appears or changes size
  (`MediaImagePhase.afterFailedLoad`).
- **Accessibility.** Images provide an explicit label or are marked decorative
  and hidden from VoiceOver; unavailable and failed states populate the
  accessibility value.

## Image Viewer

`mediaViewer(item:in:video:source:label:caption:)` presents `MediaViewer` over
a list of images, opening at the selected item: as a full-screen cover on
iOS/iPadOS, and on macOS as a lightbox over the whole window
(`mediaViewerPresentation(item:content:)` in `Shared/Platform/`). Each Mac
window's root holds a `MediaViewerHost` (`mediaViewerHost()`) that draws the
presenting screen's viewer over the sidebar and content on a dark, blurred
backdrop, under the window toolbar, hides the content behind it from
VoiceOver, and fades in and out; closing it clears the screen's `item`
(`\.mediaViewerClose`). The toolbar stays in place, so the window's content
keeps its layout under the fading viewer.

- **Opening position.** The pages are hidden until they have been scrolled to
  the opening picture, and are scrolled to the current picture again whenever
  their width changes, since a paging scroll view keeps its offset in points:
  without this, a cover or lightbox laying out at more than one width showed
  another picture first. The viewer reads its own size during layout
  (`GeometryReader`) to decide whether the caption sits beside the picture,
  so its first frame already has its final layout.
- **Lightbox (macOS).** The picture is inset clear of the bars: the counter at
  the top left and Close in the window's top right corner, clear of the
  window's own buttons, Previous/Next buttons at the sides, and with more than one
  picture a filmstrip of thumbnails below (`MediaViewerFilmstrip`) that keeps
  the current one in view and turns to any of them. A window at least 860 pt
  wide shows the caption in a 300 pt column beside the picture
  (`MediaViewerCaptionPanel`); a narrower one keeps it at the bottom.

- **Gestures and controls.** Swiping sideways changes pages; pinch or double
  tap/click on the picture zooms, and dragging pans while zoomed without
  paging or dismissing. Close button, downward drag (iOS/iPadOS), `Esc` or a
  click around the picture (macOS), and the VoiceOver escape gesture dismiss
  the viewer. Tapping the picture, or around it on iOS/iPadOS, toggles chrome
  visibility (bars remain visible under VoiceOver). Double tap is on the
  picture alone, so a click around it closes at once. On macOS, trackpad swipes, Left/Right Arrow
  keys, Previous/Next chrome buttons, and the filmstrip turn pages.
- **Progressive loading.** Each page requests the `w` variant matching the
  viewer's screen width while displaying any smaller in-memory copy (such as the
  list thumbnail) as an immediate placeholder. That copy stays when the larger
  one fails to load.
- **Captions.** The presenting screen supplies the caption below each image
  (title, credit, provenance link). The viewer always uses a dark appearance,
  and captions exceeding two fifths of the viewport scroll independently so the
  image remains visible at accessibility text sizes.

### Video Pages

A picture for which the presenting screen supplies a `MediaVideo` is that
video's still, and its page (`MediaViewerVideoPage`) plays the file instead
of zooming:

- **Video.** The still shows with a round play button; pressing it opens the
  file and plays it with sound in place of the still, fitted to the page.
  While it plays, a pause button shows with the bars; paused or ended, the
  play button returns, and an ended video plays from its start.
- **Looping (GIF).** A looping video plays muted and over and over as soon as
  its page shows, without a button, unless the system's Play Animated Images
  setting is off; then it waits for its play button too.
- **Pages.** Turning away from the page or closing the viewer pauses the
  video. A tap still shows or hides the bars and the usual swipe, drag-down,
  and arrow-key gestures keep working, since the picture is drawn by a bare
  player layer (`VideoLayerView`) without the system's playback controls.
- **States.** A spinner shows while the file opens; a file that cannot be
  played shows "Can't play this video" over the still, and the caption keeps
  its link.

## Video Playback

`VideoPlayback` plays one file the service keeps, fetching nothing until it
is asked to play. It accepts only an `https` address, and App Transport
Security keeps the stream's redirects on HTTPS. Before playing it reads the
video track's size, rotation, and whether this device decodes it, asking the
system for supplemental VP9 decoding (available from iOS 26.2); a file it
cannot open or decode fails.

Every video reports to `VideoCoordinator.shared`
(`\.videoCoordinator`): starting one pauses the one that was playing, so
only one plays at a time. A video with sound takes the `playback` audio
category, so it sounds with the ring switch off; a muted, looping one takes
`ambient`, which leaves other apps' audio playing. When the last video stops,
the coordinator deactivates the audio session off the main actor after
0.4 s, notifying other apps so interrupted music resumes; a pause followed at
once by play keeps the session. macOS has no app audio session, so these
calls do nothing there.

## Related Docs

- [API and caching](api-and-caching.md)
- [Board and timelines](board-and-timelines.md)
- [Archives](archives.md)
