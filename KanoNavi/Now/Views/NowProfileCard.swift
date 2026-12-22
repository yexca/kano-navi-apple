import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The identity card at the top of the Now tab, as on the web board: a
/// cropped banner, the avatar rising over its lower edge, the tagline, the
/// name, the catchphrase, the profile's X accounts, YouTube and Bilibili, and
/// the dashboard's counts. The banner and the avatar open the viewer.
///
/// In a compact width it is the web board's phone card, so the board below
/// comes up sooner: a shorter banner, a smaller avatar with the name beside
/// it, the catchphrase under them, and no tagline.
///
/// It fills its list row edge to edge; give the row no insets and
/// ``background`` as its background, which the avatar's ring matches.
struct NowProfileCard: View {
    let profile: NowProfile

    @Environment(\.openURL) private var openURL
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    /// The image the viewer opens on; `nil` while it is closed.
    @State private var openedPicture: NowPicture?

    /// The row's background, which the avatar's ring repeats.
    static let background = Color.groupedCellBackground

    /// Keeps the top third of the banner in view, as the web board does.
    private static let bannerAnchor = UnitPoint(x: 0.5, y: 0.3)

    /// The card's measures in a regular and a compact width, the web board's
    /// wide and phone cards.
    private struct Metrics {
        var bannerHeight: CGFloat
        /// The avatar's size, ring included.
        var avatarSize: CGFloat
        var ringWidth: CGFloat

        static let regular = Metrics(bannerHeight: 128, avatarSize: 84, ringWidth: 4)
        static let compact = Metrics(bannerHeight: 88, avatarSize: 64, ringWidth: 3)
    }

    /// Whether the card takes its compact form. A Mac window has no size
    /// class and keeps the regular one.
    private var isCompact: Bool { horizontalSizeClass == .compact }

    private var metrics: Metrics { isCompact ? .compact : .regular }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            banner
            if isCompact {
                compactBody
            } else {
                regularBody
            }
        }
        .mediaViewer(item: $openedPicture, in: NowPicture.profile(profile)) { picture in
            MediaImageSource(url: picture.url)
        } label: { picture in
            Text(picture.role.name)
        } caption: { [displayName = profile.displayName] picture in
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: displayName)
                    .font(.headline)
                Text(picture.role.name)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var regularBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            avatar
                // Half of the avatar rises over the banner.
                .padding(.top, -metrics.avatarSize / 2)
            VStack(alignment: .leading, spacing: 4) {
                // Japanese copy in every language, in the Japanese face.
                Text(.Now.profileTagline)
                    .font(.japanese(.caption))
                    .foregroundStyle(.berry)
                    // Wraps rather than truncates at accessibility sizes.
                    .fixedSize(horizontal: false, vertical: true)
                name
            }
            catchphrase
            links
            countsRow(profile.counts)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    /// The avatar on the left with the name beside it, then the catchphrase,
    /// the links and the counts across the card. At accessibility text sizes
    /// the name goes under the avatar, where it has the card's width.
    private var compactBody: some View {
        let identity =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return VStack(alignment: .leading, spacing: 10) {
            identity {
                avatar
                    // Half of the avatar rises over the banner, past the
                    // body's top padding.
                    .padding(.top, -(metrics.avatarSize / 2 + Self.compactTopPadding))
                compactName
            }
            catchphrase
            links
            countsRow(profile.counts)
        }
        .padding(.top, Self.compactTopPadding)
        .padding(.horizontal, 16)
        .padding(.bottom, 14)
    }

    private static let compactTopPadding: CGFloat = 8

    private var catchphrase: some View {
        Text(.Now.profileCatchphrase)
            .font(.japanese(.subheadline))
            .foregroundStyle(.berry)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var banner: some View {
        opener(for: .banner, url: profile.bannerURL) {
            Rectangle()
                .fill(.fill.tertiary)
                .frame(maxWidth: .infinity)
                .frame(height: metrics.bannerHeight)
                .overlay {
                    if let url = profile.bannerURL {
                        MediaImage(
                            decorative: MediaImageSource(url: url), contentMode: .fill,
                            anchor: Self.bannerAnchor)
                    }
                }
                .clipped()
                .contentShape(.rect)
        }
    }

    private var avatar: some View {
        opener(for: .avatar, url: profile.avatarURL) {
            Circle()
                .fill(.fill.secondary)
                .overlay {
                    if let url = profile.avatarURL {
                        MediaImage(decorative: MediaImageSource(url: url), contentMode: .fill)
                    }
                }
                .frame(
                    width: metrics.avatarSize - 2 * metrics.ringWidth,
                    height: metrics.avatarSize - 2 * metrics.ringWidth
                )
                .clipShape(.circle)
                .padding(metrics.ringWidth)
                .background(Self.background, in: .circle)
                .contentShape(.circle)
        }
    }

    /// The banner or the avatar as a button that opens the viewer on it; the
    /// bare fill, hidden from VoiceOver, while the profile has no such image.
    @ViewBuilder
    private func opener(
        for role: NowPicture.Role, url: URL?, @ViewBuilder label: () -> some View
    ) -> some View {
        if let url {
            Button {
                openedPicture = NowPicture(role: role, url: url)
            } label: {
                label()
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(role.name))
            .accessibilityAddTraits(.isImage)
            .accessibilityHint(Text(.Now.openImageHint))
        } else {
            label()
                .accessibilityHidden(true)
        }
    }

    private var name: some View {
        nameElement(
            VStack(alignment: .leading, spacing: 4) {
                displayName
                romanizedName
            })
    }

    /// The romanized name after the name on one line, as on the web board's
    /// phone card, or under it when the line is too narrow.
    private var compactName: some View {
        nameElement(
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    displayName
                    romanizedName
                }
                VStack(alignment: .leading, spacing: 2) {
                    displayName
                    romanizedName
                }
            })
    }

    /// The name as one heading that VoiceOver reads without the romanized
    /// name.
    private func nameElement(_ content: some View) -> some View {
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: profile.displayName))
            .accessibilityAddTraits(.isHeader)
    }

    private var displayName: some View {
        Text(verbatim: profile.displayName)
            .font(.title2.bold())
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var romanizedName: some View {
        if profile.romanizedName.isEmpty == false {
            Text(verbatim: profile.romanizedName)
                .font(.caption.weight(.semibold).monospaced())
                .textCase(.uppercase)
                .tracking(2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The links in one row: the X handles, then YouTube and Bilibili as
    /// round logo buttons. A row too wide for the card is tried with tighter
    /// spacing, then at ever smaller text sizes, so the handles always share
    /// one size. At accessibility text sizes, or when even the smallest size
    /// is too wide, the links wrap instead.
    private var links: some View {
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
    /// for this card; VoiceOver reads the platform's name.
    private func logoLink(to url: URL, title: LocalizedStringResource, logo: PlatformLogo) -> some View {
        Button {
            openURL(url)
        } label: {
            logo.image
        }
        .buttonBorderShape(.circle)
        .accessibilityLabel(Text(title))
    }

    /// The counts in one row, wrapping only at accessibility text sizes.
    @ViewBuilder
    private func countsRow(_ counts: NowProfile.Counts) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            NowFlowLayout(spacing: 20) {
                countButtons(counts)
            }
        } else {
            HStack(spacing: 20) {
                countButtons(counts)
            }
        }
    }

    /// Upcoming entries, posts and videos, each opening its tab: Schedule on
    /// today, Posts and Videos at their newest.
    private func countButtons(_ counts: NowProfile.Counts) -> some View {
        Group {
            countButton(
                counts.upcomingEvents, systemImage: "calendar",
                label: .Now.profileUpcomingCount(counts.upcomingEvents)
            ) {
                router.selectedTab = .schedule
                router.scheduleFocus = .date(JapanDate.today(at: .now))
            }
            countButton(
                counts.posts, systemImage: "bubble.left",
                label: .Now.profilePostCount(count: counts.posts, days: counts.postWindowDays)
            ) {
                router.selectedTab = .posts
            }
            countButton(
                counts.videos, systemImage: "play.rectangle",
                label: .Now.profileVideoCount(count: counts.videos, days: NowProfile.Counts.videoWindowDays)
            ) {
                router.selectedTab = .videos
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .buttonStyle(.plain)
    }

    /// A count after its symbol; VoiceOver and the pointer's tooltip read
    /// the full label, such as "12 upcoming events".
    private func countButton(
        _ count: Int, systemImage: String, label: LocalizedStringResource, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label {
                Text(count, format: .number)
                    .monospacedDigit()
            } icon: {
                Image(systemName: systemImage)
            }
            .labelStyle(.compact)
            .padding(.vertical, 4)
            .contentShape(.rect)
        }
        .accessibilityLabel(Text(label))
        .help(Text(label))
    }
}
