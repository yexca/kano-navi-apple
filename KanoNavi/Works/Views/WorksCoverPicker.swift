import KanoNaviCore
import SwiftUI

/// The covers of the picked edition as small squares under the large one;
/// picking one shows it large.
struct WorksCoverPicker: View {
    let covers: [WorksImage]
    /// The file of the cover shown large.
    let shown: URL?
    /// Read for a cover without a caption.
    let fallbackTitle: String
    let pick: (WorksImage) -> Void

    @ContentLocaleSetting private var contentLocale

    var body: some View {
        WorksTileGrid(minimumTileWidth: 52, spacing: 8) {
            ForEach(covers, id: \.url) { cover in
                let isShown = cover.url == shown
                Button {
                    pick(cover)
                } label: {
                    WorksCoverArt(image: cover, cornerRadius: 8)
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(
                                    isShown ? AnyShapeStyle(.tint) : AnyShapeStyle(.separator),
                                    lineWidth: isShown ? 2 : 1)
                        }
                        .contentShape(.rect(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    Text(verbatim: WorksImageCaption.title(of: cover, in: contentLocale) ?? fallbackTitle)
                )
                .accessibilityAddTraits(isShown ? .isSelected : [])
            }
        }
    }
}
