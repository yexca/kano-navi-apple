import SwiftUI

/// What a fact says, selectable so a catalog number can be copied.
struct WorksFactValue: View {
    let fact: WorksFact

    @Environment(\.locale) private var locale

    var body: some View {
        ZStack {
            switch fact.value {
            case .localized(let text): WorksText(text)
            case .plain(let text): Text(verbatim: text)
            case .date(let date): Text(verbatim: WorksDateFormat.date(date, locale: locale))
            }
        }
        .textSelection(.enabled)
    }
}
