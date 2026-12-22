import Foundation
import Testing

@testable import KanoNaviCore

struct DateCodingTests {
    /// 2026-11-10T12:34:56Z in seconds since 1970.
    private let wholeSecond: TimeInterval = 1_794_314_096

    @Test(arguments: [
        ("2026-11-10T12:34:56Z", 0.0), ("2026-11-10T12:34:56.789Z", 0.789),
        ("2026-11-10T12:34:56.5Z", 0.5), ("2026-11-10T21:34:56+09:00", 0.0),
        ("2026-11-10T21:34:56.250+09:00", 0.25), ("2026-11-10T07:04:56-05:30", 0.0),
    ])
    func readsTimestampsWithAndWithoutAFractionInAnyOffset(_ string: String, _ fraction: Double) throws {
        let date = try #require(KanoNaviDateCoding.date(from: string))

        #expect(abs(date.timeIntervalSince1970 - (wholeSecond + fraction)) < 0.000_01)
    }

    @Test(arguments: [
        "", "soon", "2026-11-10", "2026-11-10T12:34:56", "2026-11-10 12:34:56Z", "2026-13-01T00:00:00Z",
    ])
    func refusesWhatIsNotAnInstant(_ string: String) {
        #expect(KanoNaviDateCoding.date(from: string) == nil)
    }

    /// The notification baseline is compared with the next read, so a date
    /// that changed by being saved would look like a rescheduled entry.
    @Test func everyMillisecondIsTheSameDateAfterItIsSavedAndReadBack() throws {
        let read = try (0..<1000).map { millisecond in
            let digits = String(millisecond + 1000).dropFirst()
            return try #require(KanoNaviDateCoding.date(from: "2026-11-10T12:34:56.\(digits)Z"))
        }

        let saved = try JSONEncoder.kanoNavi().encode(read)

        #expect(try JSONDecoder.kanoNavi().decode([Date].self, from: saved) == read)
    }

    @Test func aFinerFractionIsKeptToTheMillisecondItIsSavedWith() throws {
        let read = try #require(KanoNaviDateCoding.date(from: "2026-11-10T12:34:56.123456Z"))

        let saved = try JSONEncoder.kanoNavi().encode([read])

        #expect(read == KanoNaviDateCoding.date(from: "2026-11-10T12:34:56.123Z"))
        #expect(try JSONDecoder.kanoNavi().decode([Date].self, from: saved) == [read])
    }
}
