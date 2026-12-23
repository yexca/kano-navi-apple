import KanoNaviComponents
import KanoNaviCore
import SwiftUI

/// The words of the wide dashboard's hero: its heading and badges, the
/// title, the time left at display size over the JST start, and the links.
struct NowHeroDetails: View {
    let spotlight: NowSpotlight
    let now: Date

    @Environment(\.locale) private var locale
    /// The time left, the largest text on the page.
    @ScaledMetric(relativeTo: .largeTitle) private var countdownSize: CGFloat = 56

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            NowFlowLayout(spacing: 8) {
                if spotlight.isLive {
                    LiveIndicator()
                }
                if let kicker = spotlight.kicker {
                    Text(kicker)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.berry)
                        .textCase(.uppercase)
                }
                if spotlight.showsMembersChip {
                    MembersChip()
                }
            }

            NowTitle(text: spotlight.title, switchable: true)
                .font(.title.bold())

            timing

            if spotlight.links.isEmpty == false {
                NowLinkButtons(links: spotlight.links)
                    .controlSize(.large)
            }
        }
    }

    @ViewBuilder
    private var timing: some View {
        if let startsAt = spotlight.startsAt, let start = spotlight.startText(locale: locale) {
            if spotlight.isLive {
                Text(.Now.startedAt(start))
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    if spotlight.countsDown(at: now) {
                        NowCountdown(
                            date: startsAt, now: now, font: .system(size: countdownSize, weight: .bold),
                            labelsPhrase: false
                        )
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                    }
                    Text(verbatim: start)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
        } else if let startsOn = spotlight.startsOn {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: JSTTimeFormat.day(startsOn, locale: locale))
                    .font(.largeTitle.bold())
                Text(.Now.timeTBA)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
