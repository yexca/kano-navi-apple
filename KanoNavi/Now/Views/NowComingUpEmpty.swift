import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// What Coming Up says when nothing is scheduled in two weeks, with the
/// calendar subscription when the service has a feed.
struct NowComingUpEmpty: View {
    let feedURL: URL?

    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(.Now.comingUpEmpty)
                .foregroundStyle(.secondary)
            if let feedURL,
                let webcal = CalendarSubscription.webcalURL(from: feedURL, interfaceLocale: locale)
            {
                Button {
                    openURL(webcal)
                } label: {
                    // Beside the symbol, the title breaks inside a word at
                    // accessibility sizes.
                    if dynamicTypeSize.isAccessibilitySize {
                        Text(.Now.subscribeToCalendar)
                            .multilineTextAlignment(.leading)
                    } else {
                        Label(.Now.subscribeToCalendar, systemImage: "calendar.badge.plus")
                            .labelStyle(.compactButton)
                    }
                }
                .buttonStyle(.borderless)
            }
        }
    }
}
