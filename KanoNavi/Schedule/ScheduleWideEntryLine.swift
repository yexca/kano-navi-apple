import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One entry in a day of the wide month grid, as in Calendar on a Mac or an
/// iPad: a timed entry as a dot in its tag color, its title and its start in
/// JST; an entry without a clock time as its title on a tint of its tag
/// color. A done or cancelled entry fades; a cancelled one is also struck
/// through.
///
/// Clicking it opens its details in a popover anchored to it. The pointer
/// highlights it, a tooltip names its full title and time, and its context
/// menu offers its details, links and Copy Link.
struct ScheduleWideEntryLine: View {
    let event: ScheduleEvent
    let row: ScheduleDayRowModel
    /// Whether the cell is wide enough to show the start beside the title.
    let showsTime: Bool

    @State private var showsDetail = false
    @State private var isHovered = false
    @ScaledMetric(relativeTo: .caption) private var dotSize = 7.0

    var body: some View {
        Button {
            showsDetail = true
        } label: {
            label
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(summary)
        .contextMenu {
            ScheduleEntryMenu(event: event) {
                showsDetail = true
            }
        }
        .popover(isPresented: $showsDetail) {
            ScheduleEventDetailView(event: event, isPopover: true)
        }
        .accessibilityLabel(summary)
    }

    /// A line as tall as any entry's, for measuring how many fit in a cell.
    static var heightSample: some View {
        Text(verbatim: "0")
            .font(lineFont.weight(.medium))
            .lineLimit(1)
            .padding(.vertical, verticalPadding)
    }

    private static let lineFont = Font.caption
    private static let verticalPadding: CGFloat = 1

    private var label: some View {
        HStack(spacing: 4) {
            if start != nil {
                Circle()
                    .fill(row.tag.color)
                    .frame(width: dotSize, height: dotSize)
            }
            Text(verbatim: row.title)
                .strikethrough(row.isCancelled)
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(start == nil ? AnyShapeStyle(row.tag.color) : AnyShapeStyle(.primary))
                .frame(maxWidth: .infinity, alignment: .leading)
            if showsTime, let start {
                Text(verbatim: start)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .font(Self.lineFont.weight(start == nil ? .medium : .regular))
        .padding(.horizontal, 4)
        .padding(.vertical, Self.verticalPadding)
        .background(background, in: .rect(cornerRadius: 4))
        .opacity(row.isFaded ? ScheduleTag.fadedOpacity : 1)
        .contentShape(.rect)
    }

    /// The tag's tint behind an entry without a clock time, and the
    /// pointer's highlight.
    private var background: AnyShapeStyle {
        if start == nil {
            AnyShapeStyle(row.tag.color.opacity(ScheduleTag.tintOpacity * (isHovered ? 2 : 1)))
        } else if isHovered {
            AnyShapeStyle(.quaternary)
        } else {
            AnyShapeStyle(.clear)
        }
    }

    /// The start's clock time in JST, or `nil` for an entry without one.
    private var start: String? {
        if case .clock(let start, _) = row.time { start } else { nil }
    }

    /// The full title and time, for the tooltip and VoiceOver.
    private var summary: Text {
        Self.summary(of: row)
    }

    /// An entry's full title and its time in JST, or All Day.
    static func summary(of row: ScheduleDayRowModel) -> Text {
        let time: String
        switch row.time {
        case .allDay:
            time = String(localized: .Schedule.allDay)
        case .clock(let start, let end?):
            time = String(localized: .Schedule.rowTimeRange(start, end))
        case .clock(let start, nil):
            time = String(localized: .Schedule.rowTime(start))
        }
        return Text(.Schedule.entrySummary(row.title, time))
    }
}
