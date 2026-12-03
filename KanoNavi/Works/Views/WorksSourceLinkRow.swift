import SwiftUI

/// The page a record follows; it opens in the browser. The caller passes
/// only a web address (`OutsideURL`).
struct WorksSourceLinkRow: View {
    let url: URL

    var body: some View {
        Link(destination: url) {
            Label {
                Text(.Works.recordSource(WorksImageProvenance.displayHost(of: url)))
            } icon: {
                Image(systemName: "arrow.up.right.square")
            }
        }
    }
}
