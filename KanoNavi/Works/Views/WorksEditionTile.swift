import KanoNaviCore
import SwiftUI

/// One edition to pick: outlined and checked when it is the one shown.
struct WorksEditionTile: View {
    let summary: WorksEditionSummary
    let releaseCover: WorksImage?
    let isPicked: Bool
    let pick: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: pick) {
            WorksEditionLabel(
                summary: summary, releaseCover: releaseCover, isCompact: true, isPicked: isPicked
            )
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(.background.opacity(isHovered ? 0.8 : 0.5), in: .rect(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(
                        isPicked ? AnyShapeStyle(.tint) : AnyShapeStyle(.separator.opacity(0.6)),
                        lineWidth: isPicked ? 2 : 1)
            }
            .contentShape(.rect(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }
}
