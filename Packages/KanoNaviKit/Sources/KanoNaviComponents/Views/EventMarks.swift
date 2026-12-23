import KanoNaviCore
import SwiftUI

/// The line of marks under an entry's title in ``EventTicketRow`` and
/// ``EventAgendaRow``: its platforms, its type and tag, an entry in
/// progress, a pending or suspected cancellation, and the members and sale
/// chips. It wraps when the line is full.
struct EventMarks: View {
    let event: ScheduleEvent
    let entry: CalendarEntryView

    @Environment(\.locale) private var locale

    var body: some View {
        FlowLayout(spacing: 6) {
            if let platform = platforms.first {
                PlatformMark(platform: platform, isCompact: true)
            }
            ForEach(platforms.dropFirst(), id: \.rawValue) { platform in
                PlatformMark(platform: platform, showsName: false)
            }
            if let kind {
                Text(kind)
            }
            if [.ongoing, .pending, .cancellationReview].contains(event.displayState) {
                EventStateBadge(state: event.displayState)
            }
            if event.isMembersOnly {
                MembersChip()
            }
            if let saleMark = entry.saleMark {
                SaleChip(mark: saleMark)
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    private var platforms: [EventPlatform] {
        event.platforms ?? event.platform.map { [$0] } ?? []
    }

    /// The entry's type and tag, such as "Stream · Gameplay". The type is
    /// left out when a chip already says it (members, a sale's mark) and a
    /// tag that reads the same as the type is shown once.
    private var kind: String? {
        var labels: [String] = []
        if event.isMembersOnly == false, entry.saleMark == nil, let typeCode = event.view.typeCode {
            labels.append(string(DisplayCodeLabels.eventType(typeCode)))
        }
        if let activityCode = event.view.activityCode {
            let tag = string(DisplayCodeLabels.tag(activityCode))
            if labels.contains(tag) == false {
                labels.append(tag)
            }
        }
        switch labels.count {
        case 0: return nil
        case 1: return labels[0]
        default: return string(ComponentStrings.joined(labels[0], labels[1]))
        }
    }

    private func string(_ resource: LocalizedStringResource) -> String {
        var resource = resource
        resource.locale = locale
        return String(localized: resource)
    }
}
