import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One entry in a day of the wide month grid, as in Calendar on a Mac or an
/// iPad: a timed entry as a dot in its tag color, its title and its start in
/// JST; an entry without a clock time as its title on a tint of its tag
/// color. A sale's opening or closing entry names its mark (Opens, Closes)
/// before the title; where the cell is too narrow for the mark and some of
/// the title, it leaves out its time, then its dot, then its mark. A done or cancelled
/// entry fades; a cancelled one is also struck through.
///
/// Clicking it opens its details in a popover anchored to it. The pointer
/// highlights it, a tooltip names its mark, full title and time, and its
/// context menu offers its details, links and Copy Link.
struct ScheduleWideEntryLine: View {
    let event: ScheduleEvent
    let row: ScheduleDayRowModel
    /// Whether the cell is wide enough to show the start beside the title.
    let showsTime: Bool

    @Environment(\.locale) private var locale
    @State private var showsDetail = false
    @State private var isHovered = false
    @ScaledMetric(relativeTo: .caption) private var dotSize = 7.0
    /// The least of the title a sale's mark leaves room for.
    @ScaledMetric(relativeTo: .caption) private var minimumMarkedTitleWidth = 32.0

    var body: some View {
        Button {
            showsDetail = true
        } label: {
            label
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(Text(verbatim: summary))
        .contextMenu {
            ScheduleEntryMenu(event: event) {
                showsDetail = true
            }
        }
        .popover(isPresented: $showsDetail) {
            ScheduleEventDetailView(event: event, isPopover: true)
        }
        .accessibilityLabel(Text(verbatim: summary))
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
        let start = Self.start(of: row)
        return HStack(spacing: 4) {
            if let mark = Self.saleMark(of: row) {
                // A sale's line gives up its time first, then its dot (the
                // mark carries the tag's color), then its mark, so the title
                // keeps some room beside them.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 4) {
                        dot(start)
                        markLabel(mark)
                        title(start: start)
                            .frame(idealWidth: minimumMarkedTitleWidth)
                        time(start)
                    }
                    HStack(spacing: 4) {
                        dot(start)
                        markLabel(mark)
                        title(start: start)
                            .frame(idealWidth: minimumMarkedTitleWidth)
                    }
                    HStack(spacing: 4) {
                        markLabel(mark)
                        title(start: start)
                            .frame(idealWidth: minimumMarkedTitleWidth)
                    }
                    HStack(spacing: 4) {
                        dot(start)
                        title(start: start)
                    }
                }
            } else {
                dot(start)
                title(start: start)
                time(start)
            }
        }
        .font(Self.lineFont.weight(start == nil ? .medium : .regular))
        .padding(.horizontal, 4)
        .padding(.vertical, Self.verticalPadding)
        .background(background(isTimed: start != nil), in: .rect(cornerRadius: 4))
        .opacity(row.isFaded ? ScheduleTag.fadedOpacity : 1)
        .contentShape(.rect)
    }

    private func title(start: String?) -> some View {
        Text(verbatim: row.title)
            .strikethrough(row.isCancelled)
            .lineLimit(1)
            .truncationMode(.tail)
            .foregroundStyle(start == nil ? AnyShapeStyle(row.tag.color) : AnyShapeStyle(.primary))
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// A sale's mark, such as Opens, in its tag's color.
    private func markLabel(_ mark: SaleMark) -> some View {
        Text(DisplayCodeLabels.saleMark(mark))
            .fontWeight(.semibold)
            .foregroundStyle(row.tag.color)
            .lineLimit(1)
            .fixedSize()
    }

    /// The tag's dot before a timed entry.
    @ViewBuilder
    private func dot(_ start: String?) -> some View {
        if start != nil {
            Circle()
                .fill(row.tag.color)
                .frame(width: dotSize, height: dotSize)
        }
    }

    /// The start in JST where the cell has room for times.
    @ViewBuilder
    private func time(_ start: String?) -> some View {
        if showsTime, let start {
            Text(verbatim: start)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize()
        }
    }

    /// The tag's tint behind an entry without a clock time, and the
    /// pointer's highlight.
    private func background(isTimed: Bool) -> AnyShapeStyle {
        if isTimed == false {
            AnyShapeStyle(row.tag.color.opacity(ScheduleTag.tintOpacity * (isHovered ? 2 : 1)))
        } else if isHovered {
            AnyShapeStyle(.quaternary)
        } else {
            AnyShapeStyle(.clear)
        }
    }

    /// The mark, full title and time, for the tooltip and VoiceOver.
    private var summary: String {
        Self.summary(of: row, locale: locale)
    }

    /// The mark a sale's opening or closing entry names before its title,
    /// or `nil` for any other entry.
    nonisolated static func saleMark(of row: ScheduleDayRowModel) -> SaleMark? {
        if case .sale(let mark) = row.status { mark } else { nil }
    }

    /// The start's clock time in JST, or `nil` for an entry without one.
    nonisolated static func start(of row: ScheduleDayRowModel) -> String? {
        if case .clock(let start, _) = row.time { start } else { nil }
    }

    /// An entry's mark when it is a sale's opening or closing, its full
    /// title, and its time in JST or All Day, in `locale`.
    nonisolated static func summary(of row: ScheduleDayRowModel, locale: Locale) -> String {
        let time: LocalizedStringResource
        switch row.time {
        case .allDay:
            time = .Schedule.allDay
        case .clock(let start, let end?):
            time = .Schedule.rowTimeRange(start, end)
        case .clock(let start, nil):
            time = .Schedule.rowTime(start)
        }
        var title = row.title
        if let mark = saleMark(of: row) {
            title = localized(
                .Schedule.markedEntryTitle(localized(DisplayCodeLabels.saleMark(mark), locale), title), locale
            )
        }
        return localized(.Schedule.entrySummary(title, localized(time, locale)), locale)
    }

    nonisolated private static func localized(_ resource: LocalizedStringResource, _ locale: Locale) -> String
    {
        var resource = resource
        resource.locale = locale
        return String(localized: resource)
    }
}
