import SwiftUI

extension View {
    /// Sets this content on a quiet rounded tile, as a card of a wide
    /// window's grid that is not a cover.
    func worksTile() -> some View {
        padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(.fill.quinary, in: .rect(cornerRadius: 12))
    }
}
