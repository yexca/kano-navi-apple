import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The spotlight in the wide dashboard: what is next, live or newest on the
/// page's one tinted surface, with the time left as its largest text. The
/// cover, when there is one, sits beside the details, or above them where
/// the hero is too narrow for both, and opens the viewer.
///
/// It fills the height it is given, so it ends with Coming Up beside it.
struct NowHero: View {
    /// `nil` when the projection names no ticket.
    let spotlight: NowSpotlight?
    let now: Date

    /// The cover while the viewer shows it; `nil` while it is closed.
    @State private var openedCover: NowPicture?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if let spotlight {
                if let url = coverURL {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .center, spacing: 24) {
                            cover(url)
                                .frame(minWidth: 240, idealWidth: 240, maxWidth: 400)
                            NowHeroDetails(spotlight: spotlight, now: now)
                                .frame(
                                    minWidth: 220, idealWidth: 220, maxWidth: .infinity, alignment: .leading)
                        }
                        VStack(alignment: .leading, spacing: 16) {
                            cover(url)
                            NowHeroDetails(spotlight: spotlight, now: now)
                        }
                    }
                    .nowCoverViewer($openedCover, title: spotlight.title)
                } else {
                    NowHeroDetails(spotlight: spotlight, now: now)
                }
            } else {
                NowEmptyTicket()
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: 240, maxHeight: .infinity, alignment: .leading)
        .background(.berry.opacity(0.1), in: .rect(cornerRadius: 18))
    }

    /// The cover's address; `nil` without one, and at accessibility sizes,
    /// where the cover would push the time and links off the first screen.
    private var coverURL: URL? {
        dynamicTypeSize.isAccessibilitySize ? nil : spotlight?.thumbnailURL
    }

    private func cover(_ url: URL) -> some View {
        NowPictureButton(role: .cover, url: url, opened: $openedCover) {
            NowThumbnail(url: url)
        }
    }
}
