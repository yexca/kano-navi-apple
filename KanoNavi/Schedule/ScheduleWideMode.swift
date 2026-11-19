import Foundation

/// How the Schedule tab shows its months in the wide layout of a Mac window
/// or a regular-width iPad, chosen from the toolbar's segmented control and
/// kept under ``AppSettings/scheduleWideModeKey``, apart from the phone
/// layout's ``ScheduleMode``.
nonisolated enum ScheduleWideMode: String, CaseIterable, Identifiable {
    /// The month filling the window, each day listing its entries.
    case month
    /// A small month beside the month's entries, day by day.
    case list

    /// The mode before one is chosen.
    static let defaultMode = ScheduleWideMode.month

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .month: .Schedule.modeMonth
        case .list: .Schedule.modeList
        }
    }

    var systemImage: String {
        switch self {
        case .month: "calendar"
        case .list: "list.bullet"
        }
    }
}
