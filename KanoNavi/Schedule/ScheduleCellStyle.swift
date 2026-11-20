/// How a day cell draws: as List's month, or as a grid's day with its
/// entries drawn as ``ScheduleGridMarks``.
nonisolated enum ScheduleCellStyle: Equatable, Sendable {
    case list
    case grid(ScheduleGridMarks)

    var isList: Bool { self == .list }
}
