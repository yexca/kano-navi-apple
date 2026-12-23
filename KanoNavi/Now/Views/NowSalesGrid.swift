import SwiftUI

/// On Sale in the wide dashboard: the items as cards side by side.
struct NowSalesGrid: View {
    let sales: [NowSale]

    @ScaledMetric(relativeTo: .body) private var tileWidth: CGFloat = 280

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            NowSectionHeader(title: .Now.salesHeader)
            WorksTileGrid(minimumTileWidth: tileWidth, spreadsEvenly: true) {
                ForEach(sales) { sale in
                    NowSaleRow(sale: sale)
                        .nowDashboardCard(fillsHeight: true)
                }
            }
        }
    }
}
