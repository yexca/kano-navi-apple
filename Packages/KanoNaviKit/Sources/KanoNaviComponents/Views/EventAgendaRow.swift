import KanoNaviCore
import SwiftUI

/// One upcoming schedule entry as a line of an agenda, for a list under day
/// headers: its JST time, a bar in its ``ScheduleTag`` color, then its title
/// over one line of marks. It is ``EventTicketRow`` for a narrower column.
///
/// - The time reads "21:00" over "JST", "About 21:00" for an estimate, or
///   "Time TBA". A live entry shows the live mark over its end ("Until
///   23:00"), or its start when the end is not known.
/// - The day is the header's to name, so the relative phrase shows only when
///   it says more than the day: "in 3 hours", never "tomorrow". A list
///   without day headers sets `includesDay`, and the row names its date.
/// - An entry that is done is dimmed. A cancelled entry is struck through
///   and says "Cancelled".
///
/// Pass the instant to read the entry against. Safe in widgets: it has no
/// controls or navigation, so the container decides what a tap does.
public struct EventAgendaRow: View {
    private let event: ScheduleEvent
    private let entry: CalendarEntryView
    private let contentLanguage: ContentLanguage
    private let now: Date
    private let includesDay: Bool
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .body) private var timeWidth = 56.0
    @ScaledMetric(relativeTo: .body) private var barWidth = 4.0

    /// Creates a row.
    ///
    /// - Parameters:
    ///   - event: The event from the API.
    ///   - entry: The calendar entry being shown; the event's first entry
    ///     when `nil`.
    ///   - contentLanguage: The user's content-language setting.
    ///   - now: The instant the relative phrase and live state are read at.
    ///   - includesDay: Whether the row names its Japan date, for a list
    ///     without day headers.
    public init(
        event: ScheduleEvent, entry: CalendarEntryView? = nil, contentLanguage: ContentLanguage, now: Date,
        includesDay: Bool = false
    ) {
        self.event = event
        self.entry = entry ?? event.displayCalendarEntries[0]
        self.contentLanguage = contentLanguage
        self.now = now
        self.includesDay = includesDay
    }

    public var body: some View {
        let timing = EventTicketTiming(event: event, entry: entry, now: now)
        HStack(alignment: .top, spacing: 10) {
            time(timing)
                .frame(width: timeWidth, alignment: .leading)
            RoundedRectangle(cornerRadius: barWidth / 2)
                .fill(
                    ScheduleTag(event: event).color
                        .opacity(event.isFadedInSchedule ? ScheduleTag.fadedOpacity : 1)
                )
                .frame(width: barWidth)
                .accessibilityHidden(true)
            details(timing)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Time

    private func time(_ timing: EventTicketTiming) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            if case .live(let endsAt) = timing {
                LiveIndicator()
                if let detail = liveDetail(endsAt: endsAt) {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            } else if let startsAt = clockStart {
                let clock = JSTTimeFormat.clockTime(startsAt, locale: locale)
                Group {
                    if entry.timePrecision == "approximate" {
                        Text(ComponentStrings.approximateTime(clock))
                            .font(.subheadline.weight(.semibold))
                    } else {
                        Text(verbatim: clock)
                            .font(.headline)
                    }
                }
                .strikethrough(event.isCancelled)
                Text(ComponentStrings.timeZoneJST)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text(ComponentStrings.timeTBA)
                    .font(.subheadline.weight(.semibold))
                    .strikethrough(event.isCancelled)
            }
        }
        .monospacedDigit()
        .foregroundStyle(event.isFadedInSchedule ? .secondary : .primary)
    }

    /// The entry's start when it has a clock time.
    private var clockStart: Date? {
        guard JSTTimeFormat.showsTime(startsAt: entry.startsAt, timePrecision: entry.timePrecision) else {
            return nil
        }
        return entry.startsAt
    }

    private func liveDetail(endsAt: Date?) -> LocalizedStringResource? {
        if let endsAt, endsAt > now {
            return ComponentStrings.liveUntil(JSTTimeFormat.clockTime(endsAt, locale: locale))
        }
        return clockStart.map {
            ComponentStrings.liveSince(JSTTimeFormat.clockTime($0, locale: locale))
        }
    }

    // MARK: - Details

    private func details(_ timing: EventTicketTiming) -> some View {
        let title = event.resolvedTitle(preference: contentLanguage, interfaceLocale: locale)
        return VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: title.text)
                .font(.body.weight(.medium))
                .strikethrough(event.isCancelled)
                .foregroundStyle(event.isFadedInSchedule ? .secondary : .primary)
                .lineLimit(2)
            if includesDay {
                Text(verbatim: JSTTimeFormat.day(entry.startsOn, locale: locale))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if event.isCancelled {
                Text(DisplayCodeLabels.eventState(.cancelled))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.red)
            } else if case .relativeTime = timing,
                let relative = timing.relativeText(now: now, locale: locale)
            {
                Text(relative)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if title.isTranslation {
                TranslationMark(origin: title.origin)
            }
            EventMarks(event: event, entry: entry)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
