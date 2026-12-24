import Foundation

/// Fetches candle lighting / Havdalah / parasha from Hebcal's Shabbat REST API.
/// Docs: https://www.hebcal.com/home/197/shabbat-times-rest-api
/// Hebcal data is CC BY 4.0 — keep the attribution line shown in Settings.
enum HebcalClient {
    struct Response: Decodable {
        struct Item: Decodable {
            let title: String
            let date: String
            let category: String
            let hebrew: String?
        }
        let items: [Item]
    }

    static func url(profile: ObservanceProfile, location: UserLocation, weekOf: Date) -> URL? {
        var c = URLComponents(string: "https://www.hebcal.com/shabbat")
        let day = DateFormatter()
        day.dateFormat = "yyyy-MM-dd"
        day.timeZone = TimeZone(identifier: location.tzid)
        var q: [URLQueryItem] = [
            .init(name: "cfg", value: "json"),
            .init(name: "latitude", value: String(location.latitude)),
            .init(name: "longitude", value: String(location.longitude)),
            .init(name: "tzid", value: location.tzid),
            .init(name: "b", value: String(profile.candleMinutesBeforeSunset)),
            .init(name: "dt", value: day.string(from: weekOf)),
        ]
        switch profile.havdalah {
        case .tzeit: q.append(.init(name: "M", value: "on"))
        case .minutesAfterSunset(let m): q.append(.init(name: "m", value: String(m)))
        }
        c?.queryItems = q
        return c?.url
    }

    static func fetch(profile: ObservanceProfile, location: UserLocation, weekOf: Date) async throws -> [ZmanEvent] {
        guard let url = url(profile: profile, location: location, weekOf: weekOf) else { throw URLError(.badURL) }
        let (data, _) = try await URLSession.shared.data(from: url)
        let response = try JSONDecoder().decode(Response.self, from: data)
        return response.items.compactMap(event(from:))
    }

    private static func event(from item: Response.Item) -> ZmanEvent? {
        let kind: ZmanEvent.Kind
        switch item.category {
        case "candles": kind = .candles
        case "havdalah": kind = .havdalah
        case "parashat": kind = .parasha
        default: return nil
        }
        guard let date = parse(item.date) else { return nil }
        var title = item.title
        if kind == .parasha { title = title.replacingOccurrences(of: "Parashat ", with: "") }
        return ZmanEvent(kind: kind, date: date, title: title, hebrew: item.hebrew)
    }

    private static func parse(_ s: String) -> Date? {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        if let d = iso.date(from: s) { return d }
        // Date-only items (parasha) look like "2026-11-21".
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.date(from: s).map { $0.addingTimeInterval(12 * 3600) }
    }
}

/// Caches the next several weeks so lock-screen widgets work offline.
enum ShabbatRepository {
    static func refreshIfNeeded(force: Bool = false) async {
        guard let location = SharedStore.location else { return }
        let profile = SharedStore.profile
        let stale = SharedStore.lastFetch.map { Date().timeIntervalSince($0) > 3 * 86_400 } ?? true
        guard force || stale || SharedStore.windows().count < 2 else { return }

        var all: [ZmanEvent] = []
        for week in 0..<8 {
            guard let d = Calendar.current.date(byAdding: .weekOfYear, value: week, to: Date()) else { continue }
            if let events = try? await HebcalClient.fetch(profile: profile, location: location, weekOf: d) {
                all.append(contentsOf: events)
            }
        }
        guard !all.isEmpty else { return }          // keep old cache if offline

        // Optional: use Chabad.org's published London times instead of Hebcal's calculated ones.
        if SharedStore.timesSource == "chabad", location.name.lowercased().contains("london") {
            let chabad = await ChabadClient.fetch(locationId: 300)
            let dates = chabad.map { $0.date }
            if let first = dates.min(), let last = dates.max() {
                all.removeAll { ($0.kind == .candles || $0.kind == .havdalah) && $0.date >= first.addingTimeInterval(-86_400) && $0.date <= last.addingTimeInterval(86_400) }
                all.append(contentsOf: chabad)
            }
        }
        SharedStore.events = Array(Set(all)).sorted { $0.date < $1.date }
        SharedStore.lastFetch = Date()
    }
}
