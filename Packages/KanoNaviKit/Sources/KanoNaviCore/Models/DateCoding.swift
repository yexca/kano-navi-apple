import Foundation

public enum KanoNaviDateCoding {
    /// Format styles read a date without building a formatter first, which
    /// would cost far more than the reading; a response holds many dates.
    private static let withFraction = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    private static let withoutFraction = Date.ISO8601FormatStyle()

    /// The instant an ISO 8601 timestamp names, to the millisecond, as
    /// `JSONEncoder.kanoNavi()` writes it: a date read from the service
    /// equals the same date saved and read back.
    public static func date(from string: String) -> Date? {
        guard let value = (try? withFraction.parse(string)) ?? (try? withoutFraction.parse(string)) else {
            return nil
        }
        let milliseconds = (value.timeIntervalSinceReferenceDate * 1000).rounded()
        return Date(timeIntervalSinceReferenceDate: milliseconds / 1000)
    }
}

extension JSONDecoder {
    public static func kanoNavi() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let string = try container.decode(String.self)
            guard let date = KanoNaviDateCoding.date(from: string) else {
                throw DecodingError.dataCorruptedError(
                    in: container, debugDescription: "Invalid ISO 8601 timestamp")
            }
            return date
        }
        return decoder
    }
}

extension JSONEncoder {
    /// Writes dates as ISO 8601 with milliseconds, which `JSONDecoder.kanoNavi()`
    /// reads back, so a saved date keeps its fraction of a second.
    public static func kanoNavi() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .custom { date, encoder in
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            var container = encoder.singleValueContainer()
            try container.encode(formatter.string(from: date))
        }
        return encoder
    }
}
