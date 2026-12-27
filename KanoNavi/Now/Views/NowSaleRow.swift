import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One item of the on-sale strip. Tapping it opens the entry's details.
struct NowSaleRow: View {
    let sale: NowSale
    let open: () -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 6) {
                NowTitle(text: sale.title)
                    .font(.headline)
                EventStateBadge(state: sale.state)
                if let opens = sale.opens {
                    Text(.Now.saleFrom(moment(opens)))
                        .foregroundStyle(.secondary)
                }
                if let closes = sale.closes {
                    Text(.Now.saleUntil(moment(closes)))
                        .foregroundStyle(.secondary)
                }
            }
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func moment(_ moment: NowSale.Moment) -> String {
        guard let time = moment.time else { return JSTTimeFormat.day(moment.date, locale: locale) }
        return JSTTimeFormat.dateTime(time, locale: locale)
    }
}
