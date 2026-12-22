import KanoNaviCore
import SwiftUI

/// A platform's logo and its name, such as YouTube or Bilibili.
///
/// YouTube and Bilibili show their monochrome ``PlatformLogo``; any other
/// platform shows a link symbol. With `showsName` set to `false` only the
/// icon is drawn, and VoiceOver still reads the name. `isCompact` sets the
/// logo close to the name (``CompactLabelStyle``), for a line of marks; a
/// menu item or a list row of its own keeps the system's spacing. Safe in
/// widgets.
public struct PlatformMark: View {
    private let platform: EventPlatform
    private let showsName: Bool
    private let isCompact: Bool

    /// Creates a mark for a platform code from the API.
    public init(platform: EventPlatform, showsName: Bool = true, isCompact: Bool = false) {
        self.platform = platform
        self.showsName = showsName
        self.isCompact = isCompact
    }

    public var body: some View {
        let label = Label {
            Text(Self.name(for: platform))
        } icon: {
            Self.image(for: platform)
        }
        if showsName == false {
            label.labelStyle(.iconOnly)
        } else if isCompact {
            label.labelStyle(.compact)
        } else {
            label.labelStyle(.titleAndIcon)
        }
    }

    /// The platform's name from the core label table. `other` is a web page
    /// outside the listed platforms, such as a shop or a post.
    static func name(for platform: EventPlatform) -> LocalizedStringResource {
        DisplayCodeLabels.platform(platform)
    }

    /// The icon drawn for a platform: its logo, or a link symbol for a
    /// platform without one.
    public static func image(for platform: EventPlatform) -> Image {
        PlatformLogo(platform)?.image ?? Image(systemName: "link")
    }
}

#Preview {
    VStack(alignment: .leading) {
        PlatformMark(platform: .youtube)
        PlatformMark(platform: .bilibili, isCompact: true)
        PlatformMark(platform: .other, showsName: false)
    }
}
