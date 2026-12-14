import KanoNaviCore
import SwiftUI

/// The works Kano took part in, by year: a list, or a grid of covers in a
/// wide window.
struct WorksParticipationScreen: View {
    let model: DocumentModel<WorksRequest>

    @Environment(\.worksLayout) private var layout
    @State private var order = WorksOrder.newestFirst

    var body: some View {
        DocumentView(model: model) { works in
            let groups = WorksYearGroup.groups(of: works.participation, order: order, date: \.date)
            switch layout {
            case .list:
                WorksParticipationList(groups: groups, notice: model.notice, reload: model.reload)
            case .shelves:
                WorksParticipationGrid(groups: groups, notice: model.notice, reload: model.reload)
            }
        }
        .navigationTitle(.Works.areaParticipation)
        .inlineNavigationTitle()
        .toolbar {
            ToolbarItem(placement: .barTrailing) {
                WorksOrderMenu(order: $order)
            }
        }
    }
}
