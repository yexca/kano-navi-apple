import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// Store listings in a wide window: each listing's item, when it is not the
/// main one, over its store pages as a grid of buttons. A page whose
/// address is not a web page (`OutsideURL`) has no button.
struct WorksStoreGrid: View {
    let listings: [WorksStoreListing]

    @ScaledMetric(relativeTo: .body) private var minimumWidth: CGFloat = 160

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(listings.enumerated(), id: \.offset) { _, listing in
                VStack(alignment: .leading, spacing: 8) {
                    if let item = listing.item, item.isEmpty == false {
                        WorksText(item)
                            .font(.subheadline.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                    }
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: minimumWidth), spacing: 8)],
                        alignment: .leading, spacing: 8
                    ) {
                        ForEach(listing.links.enumerated(), id: \.offset) { _, link in
                            if let url = OutsideURL.web(link.url) {
                                WorksStoreButton(link: link, url: url)
                            }
                        }
                    }
                }
            }
        }
    }

    /// Whether any listing has a store page to show.
    static func hasLinks(_ listings: [WorksStoreListing]) -> Bool {
        listings.contains { $0.links.isEmpty == false }
    }
}

/// One store page as a button that opens it in the browser. A name too long
/// for the button wraps, and the Hi-Res mark moves under a name it does not
/// fit beside.
private struct WorksStoreButton: View {
    let link: WorksStoreLink
    let url: URL

    @State private var isHovered = false

    var body: some View {
        Link(destination: url) {
            HStack(spacing: 6) {
                if link.hiRes {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) {
                            name
                            hiResMark
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            name
                            hiResMark
                        }
                    }
                } else {
                    name
                }
                Spacer(minLength: 4)
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isHovered ? AnyShapeStyle(.fill.secondary) : AnyShapeStyle(.fill.tertiary),
                in: .rect(cornerRadius: 9)
            )
            .contentShape(.rect(cornerRadius: 9))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityHint(Text(verbatim: WorksImageProvenance.displayHost(of: url)))
    }

    private var name: some View {
        Text(WorksCodeLabels.storePlatform(link.platform))
            .multilineTextAlignment(.leading)
    }

    private var hiResMark: some View {
        ComponentChip(title: .Works.hiRes, tint: .orange)
            .fixedSize()
    }
}
