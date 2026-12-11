import Foundation

/// Single place to change the App Group id (must match project.yml).
enum AppGroup {
    static let id = "group.com.yourname.ner"
}

/// How candle lighting / Havdalah are calculated. Maps onto Hebcal's query parameters.
struct ObservanceProfile: Codable, Equatable {
    enum HavdalahRule: Codable, Equatable {
        case tzeit                      // Hebcal default (sun 8.5° below horizon)
        case minutesAfterSunset(Int)
    }

    var name: String
    var candleMinutesBeforeSunset: Int
    var havdalah: HavdalahRule

    /// London communities generally light 18 minutes before sunset.
    static let ashkenazi = ObservanceProfile(name: "Ashkenazi (standard)", candleMinutesBeforeSunset: 18, havdalah: .tzeit)
    /// TODO: verify the Havdalah minutes against your local Chabad luach before relying on it.
    static let chabad = ObservanceProfile(name: "Chabad", candleMinutesBeforeSunset: 18, havdalah: .minutesAfterSunset(50))
    static let presets = [ashkenazi, chabad]
}

struct UserLocation: Codable, Equatable {
    var name: String
    var latitude: Double
    var longitude: Double
    var tzid: String

    static let london = UserLocation(name: "London", latitude: 51.5072, longitude: -0.1276, tzid: "Europe/London")
}

/// One thing Hebcal told us about: candle lighting, Havdalah, or the weekly parasha.
struct ZmanEvent: Codable, Hashable {
    enum Kind: String, Codable { case candles, havdalah, parasha }
    var kind: Kind
    var date: Date
    var title: String
    var hebrew: String?
}

/// From candle lighting until the following Havdalah (Shabbat or Yom Tov).
struct ObservanceWindow: Equatable {
    var start: Date
    var end: Date
    var parasha: String?
    var parashaHebrew: String?

    func isActive(at date: Date) -> Bool { date >= start && date < end }
}

extension ObservanceWindow {
    static var sample: ObservanceWindow {
        let cal = Calendar.current
        var comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())
        comps.weekday = 6
        let friday = cal.date(from: comps) ?? Date()
        let start = cal.date(bySettingHour: 15, minute: 46, second: 0, of: friday) ?? friday
        let end = cal.date(byAdding: .hour, value: 25, to: start) ?? start
        return ObservanceWindow(start: start, end: end, parasha: "Vayeshev", parashaHebrew: "וַיֵּשֶׁב")
    }
}

/// Builds windows from a flat list of events.
enum WindowBuilder {
    static func windows(from events: [ZmanEvent]) -> [ObservanceWindow] {
        let sorted = events.sorted { $0.date < $1.date }
        var result: [ObservanceWindow] = []
        var open: Date?
        for e in sorted {
            switch e.kind {
            case .candles:
                if open == nil { open = e.date }          // second-day Yom Tov candles keep the window open
            case .havdalah:
                if let start = open {
                    let parasha = sorted.first {
                        $0.kind == .parasha && $0.date >= start.addingTimeInterval(-86_400) && $0.date <= e.date
                    }
                    result.append(ObservanceWindow(start: start, end: e.date,
                                                   parasha: parasha?.title, parashaHebrew: parasha?.hebrew))
                    open = nil
                }
            case .parasha:
                break
            }
        }
        return result
    }
}
