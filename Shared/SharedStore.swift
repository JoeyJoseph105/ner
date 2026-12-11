import Foundation

/// UserDefaults in the App Group so the app and widgets see the same data.
enum SharedStore {
    private static let defaults = UserDefaults(suiteName: AppGroup.id) ?? .standard

    private static func load<T: Decodable>(_ key: String, as type: T.Type) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
    private static func save<T: Encodable>(_ value: T?, key: String) {
        defaults.set(value.flatMap { try? JSONEncoder().encode($0) }, forKey: key)
    }

    static var location: UserLocation? {
        get { load("location", as: UserLocation.self) }
        set { save(newValue, key: "location") }
    }
    static var profile: ObservanceProfile {
        get { load("profile", as: ObservanceProfile.self) ?? .ashkenazi }
        set { save(newValue, key: "profile") }
    }
    static var events: [ZmanEvent] {
        get { load("events", as: [ZmanEvent].self) ?? [] }
        set { save(newValue, key: "events") }
    }
    static var lastFetch: Date? {
        get { defaults.object(forKey: "lastFetch") as? Date }
        set { defaults.set(newValue, forKey: "lastFetch") }
    }
    /// Days (yyyy-MM-dd) on which the morning session was completed.
    static var completedDays: [String] {
        get { load("completedDays", as: [String].self) ?? [] }
        set { save(newValue, key: "completedDays") }
    }

    static func windows() -> [ObservanceWindow] { WindowBuilder.windows(from: events) }

    /// The window that is active at `date`, or the next one to start.
    static func relevantWindow(at date: Date = Date()) -> ObservanceWindow? {
        windows().first { $0.end > date }
    }
}

enum Streak {
    private static let fmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX"); return f
    }()

    static func markToday() {
        let today = fmt.string(from: Date())
        var days = SharedStore.completedDays
        if !days.contains(today) { days.append(today); SharedStore.completedDays = days }
    }

    static var isTodayDone: Bool { SharedStore.completedDays.contains(fmt.string(from: Date())) }

    static var current: Int {
        let days = Set(SharedStore.completedDays)
        var count = 0
        var d = Date()
        if !days.contains(fmt.string(from: d)) { d = d.addingTimeInterval(-86_400) }   // today not done yet is fine
        while days.contains(fmt.string(from: d)) {
            count += 1
            d = d.addingTimeInterval(-86_400)
        }
        return count
    }
}
