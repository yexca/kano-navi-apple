import SwiftUI

/// The lightbox's row of small pictures under the page: the current one
/// lit and kept in view, any of them a click away.
struct MediaViewerFilmstrip<Item: Identifiable>: View {
    let items: [Item]
    let currentID: Item.ID?
    let source: (Item) -> MediaImageSource
    let label: (Item) -> Text
    let select: (Item.ID) -> Void

    private static var side: CGFloat { 52 }

    @State private var width: CGFloat = 0

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                LazyHStack(spacing: 8) {
                    ForEach(items) { item in
                        thumbnail(item, isCurrent: item.id == currentID)
                            .id(item.id)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                // Centered while the row is shorter than the strip.
                .frame(minWidth: width)
            }
            .scrollIndicators(.hidden)
            .onGeometryChange(for: CGFloat.self) { geometry in
                geometry.size.width
            } action: { newWidth in
                width = newWidth
            }
            .fixedSize(horizontal: false, vertical: true)
            .onChange(of: currentID, initial: true) { _, id in
                guard let id else { return }
                withAnimation(.snappy(duration: 0.3)) {
                    proxy.scrollTo(id, anchor: .center)
                }
            }
        }
    }

    private func thumbnail(_ item: Item, isCurrent: Bool) -> some View {
        Button {
            select(item.id)
        } label: {
            MediaImage(decorative: source(item), contentMode: .fill)
                .frame(width: Self.side, height: Self.side)
                .clipShape(.rect(cornerRadius: 6))
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(.white, lineWidth: isCurrent ? 2 : 0)
                }
                .opacity(isCurrent ? 1 : 0.55)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label(item))
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}
