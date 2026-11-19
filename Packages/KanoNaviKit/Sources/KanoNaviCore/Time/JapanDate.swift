import Foundation

/// A calendar date in Japan, independent of an instant at midnight.
public struct JapanDate: Codable, Equatable, Hashable, Comparable, Sendable, CustomStringConvertible {
    public let rawValue: String
    public var description: String { rawValue }

    public init?(rawValue: String) {
        // A canonical "yyyy-MM-dd" Gregorian date, checked by arithmetic so
        // making a date never needs a formatter; calendar cells make many.
        let bytes = Array(rawValue.utf8)
        guard bytes.count == 10, bytes[4] == UInt8(ascii: "-"), bytes[7] == UInt8(ascii: "-"),
            let year = Self.number(bytes[0..<4]), let month = Self.number(bytes[5..<7]),
            let day = Self.number(bytes[8..<10]), year >= 1, (1...12).contains(month),
            (1...Self.daysInMonth(year: year, month: month)).contains(day)
        else { return nil }
        self.rawValue = rawValue
    }

    public init(year: Int, month: Int, day: Int) {
        guard (1...9999).contains(year), (1...12).contains(month),
            (1...Self.daysInMonth(year: year, month: month)).contains(day)
        else { preconditionFailure("Invalid Japan date") }
        rawValue =
            Self.digits(year, count: 4) + "-" + Self.digits(month, count: 2) + "-"
            + Self.digits(day, count: 2)
    }

    /// The days in a month of the proleptic Gregorian calendar.
    static func daysInMonth(year: Int, month: Int) -> Int {
        switch month {
        case 2:
            let isLeap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
            return isLeap ? 29 : 28
        case 4, 6, 9, 11:
            return 30
        default:
            return 31
        }
    }

    /// The value of ASCII decimal digits, or `nil` when any is not one.
    private static func number(_ bytes: ArraySlice<UInt8>) -> Int? {
        var value = 0
        for byte in bytes {
            guard byte >= UInt8(ascii: "0"), byte <= UInt8(ascii: "9") else { return nil }
            value = value * 10 + Int(byte - UInt8(ascii: "0"))
        }
        return value
    }

    /// `value` in decimal, padded with leading zeros to `count` digits.
    private static func digits(_ value: Int, count: Int) -> String {
        let text = String(value)
        return text.count >= count ? text : String(repeating: "0", count: count - text.count) + text
    }

    public init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        guard let date = JapanDate(rawValue: value) else {
            throw DecodingError.dataCorruptedError(
                in: try decoder.singleValueContainer(), debugDescription: "Invalid Japan date")
        }
        self = date
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(rawValue)
    }

    public static let timeZone =
        TimeZone(identifier: "Asia/Tokyo") ?? TimeZone(secondsFromGMT: 9 * 60 * 60) ?? .gmt
    public static var today: JapanDate { date(from: Date()) }
    public static func today(at instant: Date) -> JapanDate { date(from: instant) }

    public static func date(from instant: Date) -> JapanDate {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.locale = Locale(identifier: "en_US_POSIX")
        let components = calendar.dateComponents([.year, .month, .day], from: instant)
        return JapanDate(
            year: components.year ?? 1970, month: components.month ?? 1, day: components.day ?? 1)
    }

    public func addingDays(_ days: Int) -> JapanDate {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Self.timeZone
        let instant =
            calendar.date(from: DateComponents(year: year, month: month, day: day))
            ?? Date(timeIntervalSince1970: 0)
        let moved = calendar.date(byAdding: .day, value: days, to: instant) ?? instant
        return Self.date(from: moved)
    }

    public func adding(_ days: Int) -> JapanDate { addingDays(days) }

    public var year: Int { field(0..<4) }
    public var month: Int { field(5..<7) }
    public var day: Int { field(8..<10) }

    /// The number in `range` of the raw value's UTF-8 bytes.
    private func field(_ range: Range<Int>) -> Int {
        var value = 0
        var index = rawValue.utf8.index(rawValue.utf8.startIndex, offsetBy: range.lowerBound)
        for _ in range {
            value = value * 10 + Int(rawValue.utf8[index] &- UInt8(ascii: "0"))
            index = rawValue.utf8.index(after: index)
        }
        return value
    }

    /// The Monday beginning the week containing this date.
    public var weekStartMonday: JapanDate {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Self.timeZone
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 1
        let instant =
            calendar.date(from: DateComponents(year: year, month: month, day: day))
            ?? Date(timeIntervalSince1970: 0)
        let weekday = calendar.component(.weekday, from: instant)
        let offset = (weekday + 5) % 7
        return addingDays(-offset)
    }

    /// The 42 dates in a Monday-first month grid.
    public var monthGrid: [JapanDate] {
        let first = JapanDate(year: year, month: month, day: 1).weekStartMonday
        return (0..<42).map { first.addingDays($0) }
    }

    public static func < (lhs: JapanDate, rhs: JapanDate) -> Bool { lhs.rawValue < rhs.rawValue }
}
