import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The ticket at the top of the Now tab. Its cover opens the viewer.
///
/// The cover sits above the details, or beside them in a wide window's
/// column, where a cover across the column would push the time below the
/// window. A column too narrow for both keeps it above.
struct NowSpotlightTicket: View {
    let spotlight: NowSpotlight
    let now: Date
    /// Whether the cover sits beside the details, where both fit, instead of
    /// above them.
    var coverBeside = false

    /// The cover while the viewer shows it; `nil` while it is closed.
    @State private var openedCover: NowPicture?

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if coverBeside, coverURL != nil {
                ViewThatFits(in: .horizontal) {
                    // The stack shares its width equally until the cover is
                    // at its widest, so both need the details' least width.
                    HStack(alignment: .top, spacing: 16) {
                        cover
                            .frame(minWidth: 180, idealWidth: 220, maxWidth: 360)
                        details
                            .frame(minWidth: 220, idealWidth: 220, maxWidth: .infinity, alignment: .leading)
                    }
                    coverAbove
                }
            } else {
                coverAbove
            }
        }
        .padding(.vertical, 8)
        .mediaViewer(item: $openedCover, in: openedCover.map { [$0] } ?? []) { picture in
            MediaImageSource(url: picture.url)
        } label: { picture in
            Text(picture.role.name)
        } caption: { [title = spotlight.title] _ in
            NowTitle(text: title, switchable: false)
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var coverAbove: some View {
        VStack(alignment: .leading, spacing: 12) {
            cover
            details
        }
    }

    /// The cover's address; `nil` without one, and at accessibility sizes,
    /// where the cover would push the time and links off the first screen.
    private var coverURL: URL? {
        dynamicTypeSize.isAccessibilitySize ? nil : spotlight.thumbnailURL
    }

    /// The cover, which opens the viewer; nothing without ``coverURL``.
    @ViewBuilder
    private var cover: some View {
        if let url = coverURL {
            Button {
                openedCover = NowPicture(role: .cover, url: url)
            } label: {
                NowThumbnail(url: url)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(.Now.spotlightCover))
            .accessibilityAddTraits(.isImage)
            .accessibilityHint(Text(.Now.openImageHint))
        }
    }

    /// The badges and heading, the title, the time and the links.
    private var details: some View {
        VStack(alignment: .leading, spacing: 12) {
            NowFlowLayout(spacing: 8) {
                if spotlight.isLive {
                    LiveIndicator()
                }
                if let kicker {
                    Text(kicker)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                }
                if spotlight.showsMembersChip {
                    MembersChip()
                }
            }

            NowTitle(text: spotlight.title, switchable: true)
                .font(.title3.weight(.bold))

            timing

            if spotlight.links.isEmpty == false {
                NowLinkButtons(links: spotlight.links)
            }
        }
    }

    /// The ticket's heading. A live ticket's badge already says "Live", so
    /// only an unannounced broadcast adds where it is live; an entry in
    /// progress reads "Happening Now".
    private var kicker: LocalizedStringResource? {
        switch spotlight.mode {
        case .liveNow: .Now.spotlightLiveOn(String(localized: DisplayCodeLabels.platform(.bilibili)))
        case .next:
            if spotlight.isLive {
                nil
            } else if spotlight.isOngoing {
                .Now.spotlightOngoing
            } else {
                .Now.spotlightNext
            }
        case .latest: .Now.spotlightLatest
        }
    }

    @ViewBuilder
    private var timing: some View {
        if let startsAt = spotlight.startsAt {
            let time = Text(verbatim: jstTime(startsAt))
            if spotlight.isLive {
                Text(.Now.startedAt(jstTime(startsAt)))
                    .foregroundStyle(.secondary)
            } else if spotlight.mode == .next, startsAt > now {
                NowCountdown(date: startsAt, now: now)
                time.foregroundStyle(.secondary)
            } else {
                time.foregroundStyle(.secondary)
            }
        } else if let startsOn = spotlight.startsOn {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: JSTTimeFormat.day(startsOn, locale: locale))
                Text(.Now.timeTBA)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// The ticket's start as a JST date and time; an estimate reads "about".
    private func jstTime(_ date: Date) -> String {
        let value = JSTTimeFormat.dateTime(date, locale: locale)
        return spotlight.timePrecision == "approximate" ? String(localized: .Now.approximately(value)) : value
    }
}
