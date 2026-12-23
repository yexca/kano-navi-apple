import SwiftUI

/// The top of the wide dashboard: the banner across the window, running on
/// under the sidebar, and one row below it with the avatar rising over the
/// banner's edge, the name with the unofficial mark, the catchphrase and the
/// profile's links. The banner and the avatar open the viewer.
struct NowMasthead: View {
    let profile: NowProfile
    /// The banner's height, the bar over it included.
    let bannerHeight: CGFloat
    /// The space at the identity row's sides, the page's own.
    let margin: CGFloat

    /// The image the viewer opens on; `nil` while it is closed.
    @State private var openedPicture: NowPicture?

    /// The avatar's size, ring included, and how much of it is over the
    /// banner.
    private static let avatarSize: CGFloat = 92
    private static let avatarOverlap: CGFloat = 40
    private static let ringWidth: CGFloat = 4

    /// Keeps the top third of the banner in view, as the web board does.
    private static let bannerAnchor = UnitPoint(x: 0.5, y: 0.3)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            banner
            HStack(alignment: .top, spacing: 16) {
                avatar
                    .padding(.top, -Self.avatarOverlap)
                identity
                    .padding(.top, 8)
            }
            .padding(.horizontal, margin)
        }
        .nowProfileViewer($openedPicture, profile: profile)
    }

    private var banner: some View {
        NowPictureButton(role: .banner, url: profile.bannerURL, opened: $openedPicture) {
            Rectangle()
                .fill(.fill.tertiary)
                .frame(maxWidth: .infinity)
                .frame(height: bannerHeight)
                .overlay {
                    if let url = profile.bannerURL {
                        MediaImage(
                            decorative: MediaImageSource(url: url), contentMode: .fill,
                            anchor: Self.bannerAnchor)
                    }
                }
                .clipped()
                .contentShape(.rect)
                .backgroundExtensionEffect()
        }
    }

    private var avatar: some View {
        NowPictureButton(role: .avatar, url: profile.avatarURL, opened: $openedPicture) {
            Circle()
                .fill(.fill.secondary)
                .overlay {
                    if let url = profile.avatarURL {
                        MediaImage(decorative: MediaImageSource(url: url), contentMode: .fill)
                    }
                }
                .frame(
                    width: Self.avatarSize - 2 * Self.ringWidth,
                    height: Self.avatarSize - 2 * Self.ringWidth
                )
                .clipShape(.circle)
                .padding(Self.ringWidth)
                .background(.background, in: .circle)
                .contentShape(.circle)
        }
    }

    /// The name and catchphrase, with the links at the row's end, or under
    /// them where the row is too narrow for both.
    private var identity: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 16) {
                nameAndCatchphrase
                    .fixedSize()
                Spacer(minLength: 0)
                NowProfileLinks(profile: profile)
                    .fixedSize()
            }
            VStack(alignment: .leading, spacing: 10) {
                nameAndCatchphrase
                NowProfileLinks(profile: profile)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var nameAndCatchphrase: some View {
        VStack(alignment: .leading, spacing: 4) {
            NowFlowLayout(spacing: 8) {
                Text(verbatim: profile.displayName)
                    .font(.title.bold())
                    .accessibilityAddTraits(.isHeader)
                if profile.romanizedName.isEmpty == false {
                    Text(verbatim: profile.romanizedName)
                        .font(.caption.weight(.semibold).monospaced())
                        .textCase(.uppercase)
                        .tracking(2)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                NowUnofficialMark()
            }
            // Japanese copy in every language, in the Japanese face.
            Text(.Now.profileCatchphrase)
                .font(.japanese(.subheadline))
                .foregroundStyle(.berry)
        }
    }
}
