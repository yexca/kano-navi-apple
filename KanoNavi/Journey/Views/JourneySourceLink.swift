import SwiftUI

/// "Source · <site>" opening a provenance page outside the app; nothing
/// when the address is not a web page (`OutsideURL`).
struct JourneySourceLink: View {
    let url: URL

    var body: some View {
        if let url = OutsideURL.web(url) {
            Link(destination: url) {
                Label {
                    Text(.Journey.sourceLink(JourneyLabels.host(of: url) ?? url.absoluteString))
                } icon: {
                    Image(systemName: "arrow.up.right.square")
                }
            }
        }
    }
}
