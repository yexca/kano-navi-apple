import KanoNaviCore
import SwiftUI

/// The editions of a release in its list: one edition as a section of its
/// own; several folded into one section, a row each, so they compare at a
/// glance and unfold to their record.
struct WorksEditionSections: View {
    let release: WorksRelease
    let open: (WorksImage) -> Void

    @ContentLocaleSetting private var contentLocale

    var body: some View {
        let summaries = WorksEditionSummary.summaries(of: release)
        if summaries.count > 1 {
            Section {
                ForEach(summaries) { summary in
                    DisclosureGroup {
                        WorksEditionRows(summary: summary, releaseTitle: release.title, open: open)
                    } label: {
                        WorksEditionLabel(summary: summary, releaseCover: release.covers.first)
                    }
                }
            } header: {
                Text(.Works.editions)
            }
        } else if let summary = summaries.first {
            Section {
                WorksEditionRows(summary: summary, releaseTitle: release.title, open: open)
            } header: {
                if let name = summary.edition.name?.resolved(for: contentLocale)?.text {
                    Text(.Works.editionNamed(name))
                } else {
                    Text(.Works.editionNumbered(summary.index + 1))
                }
            }
        }
    }
}
