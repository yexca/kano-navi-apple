import KanoNaviCore
import SwiftUI

/// An edition's name, or its number when the record gives none.
struct WorksEditionName: View {
    let summary: WorksEditionSummary

    @ContentLocaleSetting private var contentLocale

    var body: some View {
        if let name = summary.edition.name?.resolved(for: contentLocale)?.text {
            Text(verbatim: name)
        } else {
            Text(.Works.editionNumbered(summary.index + 1))
        }
    }
}
