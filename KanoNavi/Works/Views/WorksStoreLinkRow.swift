import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One streaming or download store page; it opens in the browser. A page
/// whose address is not a web page (`OutsideURL`) has no row.
struct WorksStoreLinkRow: View {
    let link: WorksStoreLink

    var body: some View {
        if let url = OutsideURL.web(link.url) {
            row(opening: url)
        }
    }

    private func row(opening url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 8) {
                Text(WorksCodeLabels.storePlatform(link.platform))
                if link.hiRes {
                    ComponentChip(title: .Works.hiRes, tint: .orange)
                }
                Spacer(minLength: 8)
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityHint(Text(verbatim: WorksImageProvenance.displayHost(of: url)))
    }
}
