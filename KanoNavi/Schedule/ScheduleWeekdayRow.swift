import SwiftUI

/// The Monday-first row of weekday symbols above a month grid: very short
/// ones centered over the phone layout's columns, or short ones over the
/// leading edge of the wide month grid's columns, as in Calendar on a Mac.
/// VoiceOver reads each day's full date instead, so the row is hidden from it.
struct ScheduleWeekdayRow: View {
    /// Whether it heads the wide month grid.
    var isWide = false

    @Environment(\.locale) private var locale

    var body: some View {
        HStack(spacing: 0) {
            ForEach(symbols.enumerated(), id: \.offset) { _, symbol in
                Text(verbatim: symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.horizontal, isWide ? ScheduleWideCellMetrics.padding + 2 : 0)
                    .frame(maxWidth: .infinity, alignment: isWide ? .leading : .center)
            }
        }
        .accessibilityHidden(true)
    }

    /// Weekday symbols in the interface language, Monday first.
    private var symbols: [String] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        let symbols =
            isWide ? calendar.shortStandaloneWeekdaySymbols : calendar.veryShortStandaloneWeekdaySymbols
        return Array(symbols.dropFirst()) + symbols.prefix(1)
    }
}
