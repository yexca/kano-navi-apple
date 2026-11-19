import Foundation
import Testing

@testable import KanoNavi

struct ScheduleStringsTests {
    @Test func scheduleTableResolvesInEachLanguage() {
        #expect(resolved(.Schedule.today, "en") == "Today")
        #expect(resolved(.Schedule.today, "ja") == "今日")
        #expect(resolved(.Schedule.today, "zh-Hans") == "今天")
    }

    @Test func entryCountIsPluralized() {
        #expect(resolved(.Schedule.dayEntryCount(1), "en") == "1 entry")
        #expect(resolved(.Schedule.dayEntryCount(3), "en") == "3 entries")
        #expect(resolved(.Schedule.dayEntryCount(3), "ja") == "3件の予定")
    }

    @Test func savedNoticeNamesWhenTheCopyWasRead() {
        let time = "Tue, Nov 10 11:20 JST"
        #expect(
            resolved(.Schedule.staleNoticeSaved(time), "en")
                == "Couldn't update the schedule. Showing the copy from \(time).")
        #expect(resolved(.Schedule.staleNoticeSaved(time), "ja").contains("\(time) 時点"))
    }

    @Test func wideLayoutStringsResolveInEachLanguage() {
        #expect(resolved(.Schedule.modeMonth, "en") == "Month")
        #expect(resolved(.Schedule.goToToday, "ja") == "今日に移動")
        #expect(resolved(.Schedule.copyLink, "zh-Hans") == "复制链接")
        #expect(resolved(.Schedule.entrySummary("Karaoke", "20:00 JST"), "en") == "Karaoke, 20:00 JST")
        #expect(resolved(.Schedule.entrySummary("歌枠", "20:00 JST"), "ja") == "歌枠、20:00 JST")
    }

    private func resolved(_ resource: LocalizedStringResource, _ identifier: String) -> String {
        var resource = resource
        resource.locale = Locale(identifier: identifier)
        return String(localized: resource)
    }
}
