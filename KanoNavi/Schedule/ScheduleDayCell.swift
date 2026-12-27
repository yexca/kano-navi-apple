import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// One day of a month in List and in the grid, as in Calendar: a hairline
/// above, its number (gray on weekends) and its entries.
///
/// - List: a larger number (in the tint for today), a filled circle when
///   selected (the tint for today, else the primary color), and a capsule
///   split into the tag colors of its entries.
/// - Grid: a smaller number filling the row's height, in a filled circle of
///   the tint for today, and its entries as dots, bars or one-line titles
///   (see ``ScheduleGridMarks``), with "+n" past what fits.
///
/// The same cell serves List and every grid level, so switching modes
/// resizes its number in place while its marks cross-fade. Its height comes
/// from its week row (see ``ScheduleWeekHeight``), so a pinch never redraws
/// it. It takes plain values and compares equal without its actions, so it
/// is redrawn only when what it shows changes.
struct ScheduleDayCell: View, Equatable {
    let date: JapanDate
    let isToday: Bool
    let isSelected: Bool
    let marks: [ScheduleDayMark]
    let style: ScheduleCellStyle
    /// Content width of the cell when it draws dots, used to drop dots
    /// before "+n" truncates; `nil` otherwise so width changes do not
    /// redraw it.
    var dotWidth: CGFloat? = nil
    let action: () -> Void
    /// Zooms the grid in (`1`) or out (`-1`) a level, for VoiceOver; `nil`
    /// in List, so it changes only with the style.
    var zoom: ((Int) -> Void)? = nil

    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .body) private var listCircleSize = 30.0
    @ScaledMetric(relativeTo: .subheadline) private var gridCircleSize = 28.0
    @ScaledMetric(relativeTo: .caption2) private var barHeight = 6.0

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.date == rhs.date && lhs.isToday == rhs.isToday && lhs.isSelected == rhs.isSelected
            && lhs.marks == rhs.marks && lhs.style == rhs.style && lhs.dotWidth == rhs.dotWidth
    }

    /// The grids' number size against List's: subheadline to title 3.
    private static let gridNumberScale = 0.75

    private var isList: Bool { style.isList }
    private var showsSelection: Bool { isList && isSelected }
    /// The grid has no selected day, so there the circle marks today.
    private var showsCircle: Bool { isList ? isSelected : isToday }

    var body: some View {
        let circle = isList ? listCircleSize : gridCircleSize
        Button(action: action) {
            VStack(spacing: isList ? 3 : 4) {
                // One font in every mode, scaled down in the grids, so the
                // number shrinks or grows in place as modes switch.
                Text(date.day, format: .number)
                    .font(.title3.weight(isList || isToday ? .semibold : .regular))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(numberStyle)
                    .scaleEffect(isList ? 1 : Self.gridNumberScale)
                    .frame(width: circle, height: circle)
                    .background {
                        Circle()
                            .fill(isToday ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                            .opacity(showsCircle ? 1 : 0)
                    }
                marksView
            }
            .frame(maxWidth: .infinity, maxHeight: isList ? nil : .infinity, alignment: .top)
            .padding(.horizontal, 3)
            .padding(.top, 4)
            .padding(.bottom, isList ? 3 : 4)
            .overlay(alignment: .top) {
                ScheduleHairline()
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(marks.isEmpty ? Text(verbatim: "") : Text(.Schedule.dayEntryCount(marks.count)))
        .accessibilityAddTraits(showsSelection ? .isSelected : [])
        // Every level a pinch reaches, for VoiceOver; built inside the
        // actions so List and the grid keep one cell.
        .accessibilityActions {
            if let zoom {
                Button(.Schedule.zoomIn) { zoom(1) }
                Button(.Schedule.zoomOut) { zoom(-1) }
            }
        }
    }

    private var numberStyle: AnyShapeStyle {
        if showsCircle {
            isToday ? AnyShapeStyle(.white) : AnyShapeStyle(.background)
        } else if isToday {
            AnyShapeStyle(.tint)
        } else if date.isWeekend {
            AnyShapeStyle(.secondary)
        } else {
            AnyShapeStyle(.primary)
        }
    }

    /// Draws only the current style's marks, cross-fading when it changes,
    /// instead of keeping every style's view tree alive in every cell.
    @ViewBuilder
    private var marksView: some View {
        ZStack(alignment: .top) {
            switch style {
            case .list:
                ScheduleDayCapsule(segments: marks.isEmpty ? [] : ScheduleDaySegments.segments(of: marks))
                    .transition(.opacity)
            case .grid(.dots):
                if marks.isEmpty == false {
                    ScheduleDayDots(
                        marks: marks, capacity: ScheduleGridMarks.markCapacity, availableWidth: dotWidth
                    )
                    .transition(.opacity)
                }
            case .grid(.bars):
                if marks.isEmpty == false {
                    let shape = ScheduleGridMarks.bars.marks(forEntryCount: marks.count)
                    VStack(spacing: 3) {
                        ForEach(marks.prefix(shape.shown)) { mark in
                            Capsule()
                                .fill(mark.tag.color.opacity(mark.isFaded ? ScheduleTag.fadedOpacity : 1))
                                .frame(height: barHeight)
                        }
                        more(shape.more)
                    }
                    .transition(.opacity)
                }
            case .grid(let titles):
                if marks.isEmpty == false {
                    let shape = titles.marks(forEntryCount: marks.count)
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(marks.prefix(shape.shown)) { mark in
                            ScheduleGridEntryTitle(mark: mark)
                        }
                        more(shape.more)
                    }
                    .transition(.opacity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: isList ? nil : .infinity, alignment: .top)
        .clipped()
    }

    @ViewBuilder
    private func more(_ count: Int) -> some View {
        if count > 0 {
            Text(.Schedule.moreEntries(count))
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var accessibilityLabel: Text {
        let title = date.accessibilityTitle(locale: locale)
        return isToday ? Text(.Schedule.todayAccessibility(title)) : Text(verbatim: title)
    }
}
