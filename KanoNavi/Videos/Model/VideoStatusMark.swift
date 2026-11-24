import KanoNaviCore

/// What a video is now, when it is not simply published: on air, reserved,
/// past its start without a confirmed broadcast, or cancelled.
enum VideoStatusMark: Equatable {
    case live
    case upcoming
    case started
    case cancelled

    /// The mark for a video's `view.phase`; a past or unknown phase has none.
    init?(video: Video) {
        switch video.view.phase {
        case .live: self = .live
        case .upcoming: self = .upcoming
        case .started: self = .started
        case .cancelled: self = .cancelled
        case .past, .unknown: return nil
        }
    }
}

extension VideoStatusMark {
    /// The API's phase this mark stands for.
    var phase: VideoPhase {
        switch self {
        case .live: .live
        case .upcoming: .upcoming
        case .started: .started
        case .cancelled: .cancelled
        }
    }
}
