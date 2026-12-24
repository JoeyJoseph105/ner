import Foundation

/// Candle lighting and "Shabbat ends" times published by Chabad.org as an iCal feed (London = location 300).
/// Parsing is defensive: if the feed is unreachable or not understood we return nothing and the app keeps Hebcal's times.
enum ChabadClient {
    static func fetch(locationId: Int) async -> [ZmanEvent] {
        guard let url = URL(string: "https://www.chabad.org/calendar/candlelighting/candlelighting.ics.asp?locationId=\(locationId)&locationType=1"),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let text = String(data: data, encoding: .utf8) else { return [] }
        return parse(text)
    }

    static func parse(_ text: String) -> [ZmanEvent] {
        // Unfold continuation lines, then walk the VEVENT blocks.
        let lines = text.replacingOccurrences(of: "\r\n ", with: "").replacingOccurrences(of: "\n ", with: "")
            .components(separatedBy: .newlines)
        var events: [ZmanEvent] = []
        var summary: String?
        var start: Date?
        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line == "BEGIN:VEVENT" { summary = nil; start = nil }
            else if line.hasPrefix("SUMMARY") { summary = line.split(separator: ":", maxSplits: 1).last.map(String.init) }
            else if line.hasPrefix("DTSTART") { start = date(from: line) }
            else if line == "END:VEVENT", let summary, let start {
                let t = summary.lowercased()
                if t.contains("candle") {
                    events.append(ZmanEvent(kind: .candles, date: start, title: summary, hebrew: nil))
                } else if t.contains("ends") || t.contains("havdalah") || t.contains("motzei") {
                    events.append(ZmanEvent(kind: .havdalah, date: start, title: summary, hebrew: nil))
                }
            }
        }
        return events
    }

    private static func date(from line: String) -> Date? {
        guard let colon = line.firstIndex(of: ":") else { return nil }
        let head = String(line[..<colon])
        let value = String(line[line.index(after: colon)...])
        guard value.contains("T") else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        if value.hasSuffix("Z") {
            f.timeZone = TimeZone(identifier: "UTC")
            f.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        } else {
            var tz = TimeZone(identifier: "Europe/London")
            if let r = head.range(of: "TZID=") { tz = TimeZone(identifier: String(head[r.upperBound...])) ?? tz }
            f.timeZone = tz
            f.dateFormat = "yyyyMMdd'T'HHmmss"
        }
        return f.date(from: value)
    }
}

extension SharedStore {
    /// "hebcal" (default) or "chabad" (Chabad.org's London times).
    static var timesSource: String {
        get { (UserDefaults(suiteName: AppGroup.id) ?? .standard).string(forKey: "timesSource") ?? "hebcal" }
        set { (UserDefaults(suiteName: AppGroup.id) ?? .standard).set(newValue, forKey: "timesSource") }
    }
}
