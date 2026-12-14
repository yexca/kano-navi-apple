import SwiftUI

/// The viewer's Close button and, with more than one picture, its counter.
/// Close is at the leading edge, or with `closesAtTrailingEdge` at the
/// trailing one, clear of a Mac window's own buttons.
struct MediaViewerTopBar: View {
    /// The picture shown, counted from 1.
    let position: Int
    let count: Int
    var closesAtTrailingEdge = false
    let close: () -> Void

    var body: some View {
        HStack(alignment: .center) {
            if closesAtTrailingEdge {
                counter
                Spacer()
                closeButton
            } else {
                closeButton
                Spacer()
                counter
            }
        }
        .padding(.horizontal)
        .padding(.top, 4)
    }

    private var closeButton: some View {
        Button(.Media.viewerClose, systemImage: "xmark", action: close)
            .keyboardShortcut(.cancelAction)
            .labelStyle(.iconOnly)
            .font(.body.weight(.semibold))
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
    }

    @ViewBuilder private var counter: some View {
        if count > 1 {
            Text(.Media.viewerPosition(position, count))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .glassEffect(in: .capsule)
                .accessibilityLabel(Text(.Media.viewerPositionSpoken(position, count)))
        }
    }
}

#Preview {
    MediaViewerTopBar(position: 3, count: 12) {}
        .frame(maxHeight: .infinity, alignment: .top)
        .background(.black)
        .environment(\.colorScheme, .dark)
}
