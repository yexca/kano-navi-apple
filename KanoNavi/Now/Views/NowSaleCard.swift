import SwiftUI

/// An item of the wide dashboard's On Sale, as a card. Clicking it opens the
/// entry's details in a popover anchored to it.
struct NowSaleCard: View {
    let sale: NowSale

    @State private var showsDetail = false

    var body: some View {
        NowSaleRow(sale: sale) {
            showsDetail = true
        }
        .nowDashboardCard(fillsHeight: true)
        .nowEntryPopover(isPresented: $showsDetail, event: sale.event)
    }
}
