import Foundation

/// How the Schedule tab shows its months, chosen from the toolbar and kept
/// under ``AppSettings/scheduleModeKey``: List, or the grid at one of the
/// levels the menu names (see ``ScheduleGridLevel``).
nonisolated enum ScheduleMode: String, CaseIterable, Identifiable {
    /// One month that pages sideways, with the selected day's entries below.
    case list
    /// The grid's level with a colored dot per entry.
    case compact
    /// The grid's level with a colored bar per entry.
    case stacked
    /// The grid's levels with each entry's title.
    case details

    /// The mode before one is chosen.
    static let defaultMode = ScheduleMode.list

    /// The modes that scroll months vertically, in Calendar's menu order.
    static let gridModes: [ScheduleMode] = [.compact, .stacked, .details]

    var id: Self { self }

    /// Whether the mode scrolls months vertically.
    var isGrid: Bool { self != .list }

    var title: LocalizedStringResource {
        switch self {
        case .list: .Schedule.modeList
        case .compact: .Schedule.modeCompact
        case .stacked: .Schedule.modeStacked
        case .details: .Schedule.modeDetails
        }
    }

    var systemImage: String {
        switch self {
        case .list: "list.bullet.below.rectangle"
        case .compact: "circle.grid.3x3"
        case .stacked: "rectangle.grid.1x3"
        case .details: "text.alignleft"
        }
    }
}
