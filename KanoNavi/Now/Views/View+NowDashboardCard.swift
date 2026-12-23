import SwiftUI

extension View {
    /// A quiet card of the wide dashboard, for what stands apart from its
    /// sections: a failed refresh, a live broadcast or an item on sale. The
    /// tinted surface is the spotlight's alone (``NowHero``).
    ///
    /// - Parameter fillsHeight: Whether the card is as tall as the space it
    ///   is given, for cards in a row.
    func nowDashboardCard(fillsHeight: Bool = false) -> some View {
        padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, maxHeight: fillsHeight ? .infinity : nil, alignment: .topLeading)
            .background(.quinary, in: .rect(cornerRadius: 12))
    }
}
