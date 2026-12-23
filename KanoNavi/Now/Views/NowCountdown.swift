import SwiftUI

/// The time left until `date`: a running timer within a day, else a phrase
/// such as "in 3 days".
struct NowCountdown: View {
    let date: Date
    let now: Date
    var font = Font.title2.weight(.semibold)
    /// Whether a phrase such as "in 3 days", which says it is a start on its
    /// own, comes under "Starts in" as the timer does.
    var labelsPhrase = true

    var body: some View {
        let usesTimer = NowTimeFormat.usesTimer(until: date, now: now)
        VStack(alignment: .leading, spacing: 2) {
            if usesTimer || labelsPhrase {
                Text(.Now.startsIn)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Group {
                if usesTimer {
                    Text(timerInterval: now...date, countsDown: true)
                } else {
                    Text(date, format: .relative(presentation: .named))
                }
            }
            .font(font)
            .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}
