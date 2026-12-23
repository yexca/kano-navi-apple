import KanoNaviComponents
import SwiftUI

/// The profile's links in one row: the X handles, then YouTube and Bilibili
/// as round logo buttons. A row too wide for its space is tried with tighter
/// spacing, then at ever smaller text sizes, so the handles always share one
/// size. At accessibility text sizes, or when even the smallest size is too
/// wide, the links wrap instead.
struct NowProfileLinks: View {
    let profile: NowProfile

    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                handleLinks
                logoLinks
            }
            .fixedSize()
            tightLinkRow
            if dynamicTypeSize.isAccessibilitySize == false {
                ForEach(Self.linkTextSizes, id: \.self) { size in
                    tightLinkRow
                        .dynamicTypeSize(...size)
                }
            }
            NowFlowLayout(spacing: 8) {
                handleLinks
                logoLinks
            }
        }
        .buttonStyle(.bordered)
        .controlSize(dynamicTypeSize.isAccessibilitySize ? .regular : .small)
    }

    /// The text sizes the links' row is tried at, largest first, when it does
    /// not fit at the user's own.
    private static let linkTextSizes: [DynamicTypeSize] = [.xLarge, .large, .medium, .small, .xSmall]

    /// The links in one row with the least space between them. A round
    /// button's frame is wider than its circle, so the logos need no gap.
    private var tightLinkRow: some View {
        HStack(spacing: 4) {
            handleLinks
            HStack(spacing: 0) {
                logoLinks
            }
        }
        .fixedSize()
    }

    private var handleLinks: some View {
        ForEach(profile.xAccounts) { account in
            Button {
                openURL(account.url)
            } label: {
                Label {
                    // A handle has no word breaks, so it stays whole on one
                    // line.
                    Text(verbatim: "@" + account.handle)
                        .lineLimit(1)
                } icon: {
                    PlatformLogo.x.image
                }
                .labelStyle(.compact)
            }
            .accessibilityLabel(Text(.Now.profileXAccount(account.handle)))
        }
    }

    @ViewBuilder
    private var logoLinks: some View {
        if let url = profile.youtubeURL {
            logoLink(to: url, title: .Now.sourceYouTube, logo: .youtube)
        }
        if let url = profile.bilibiliURL {
            logoLink(to: url, title: .Now.sourceBilibili, logo: .bilibili)
        }
    }

    /// A round button showing only the platform's logo, by the user's choice
    /// for the profile; VoiceOver reads the platform's name.
    private func logoLink(to url: URL, title: LocalizedStringResource, logo: PlatformLogo) -> some View {
        Button {
            openURL(url)
        } label: {
            logo.image
        }
        .buttonBorderShape(.circle)
        .accessibilityLabel(Text(title))
    }
}
