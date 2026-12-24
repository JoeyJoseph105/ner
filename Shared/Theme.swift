import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case classic, night, zion
    var id: String { rawValue }
    var title: String {
        switch self {
        case .classic: return "Classic"
        case .night: return "Night"
        case .zion: return "Zion"
        }
    }
    static var current: AppTheme { AppTheme(rawValue: UserDefaults.standard.string(forKey: "theme") ?? "") ?? .classic }
    var scheme: ColorScheme { self == .night ? .dark : .light }
}

enum Theme {
    private static func pick(_ classic: Color, _ night: Color, _ zion: Color) -> Color {
        switch AppTheme.current {
        case .classic: return classic
        case .night: return night
        case .zion: return zion
        }
    }
    static var gold: Color { pick(Color(red: 0.77, green: 0.63, blue: 0.25), Color(red: 0.83, green: 0.69, blue: 0.28), Color(red: 0.0, green: 0.22, blue: 0.72)) }
    /// Main text colour (dark on light themes, light on Night).
    /// Accent for use on the dark Theme.ink cards (gold is blue in the Zion theme, which vanishes on dark blue).
    static var onDark: Color { pick(Color(red: 0.83, green: 0.69, blue: 0.28), Color(red: 0.83, green: 0.69, blue: 0.28), Color(red: 0.66, green: 0.80, blue: 1.0)) }
    static var navy: Color { pick(Color(red: 0.04, green: 0.10, blue: 0.20), Color(red: 0.93, green: 0.92, blue: 0.88), Color(red: 0.02, green: 0.12, blue: 0.35)) }
    /// A fixed dark colour for text that sits on white or gold surfaces in every theme.
    static let onLight = Color(red: 0.04, green: 0.10, blue: 0.20)
    static var cream: Color { pick(Color(red: 0.98, green: 0.97, blue: 0.94), Color(red: 0.05, green: 0.07, blue: 0.13), Color(red: 0.93, green: 0.96, blue: 1.0)) }
    static var card: Color { pick(Color.white, Color(red: 0.11, green: 0.16, blue: 0.29), Color.white) }
    static var ink: Color { pick(Color(red: 0.06, green: 0.09, blue: 0.17), Color(red: 0.03, green: 0.05, blue: 0.10), Color(red: 0.02, green: 0.16, blue: 0.45)) }
    static var dusk: Color { pick(Color(red: 0.13, green: 0.20, blue: 0.36), Color(red: 0.16, green: 0.22, blue: 0.42), Color(red: 0.0, green: 0.22, blue: 0.72)) }
    static var amber: Color { pick(Color(red: 0.93, green: 0.62, blue: 0.27), Color(red: 0.93, green: 0.62, blue: 0.27), Color(red: 0.45, green: 0.65, blue: 0.95)) }

    static func serif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

extension DateFormatter {
    /// Short local time such as 3:46 PM (or 15:46 if the phone uses 24-hour time).
    static func clock(_ tzid: String? = nil) -> DateFormatter {
        let f = DateFormatter()
        f.timeStyle = .short
        f.dateStyle = .none
        if let tzid, let tz = TimeZone(identifier: tzid) { f.timeZone = tz }
        return f
    }
}

/// Short rotating verses for the lock-screen widget and wallpapers (KJV, public domain).
struct Verse: Hashable {
    let text: String
    let ref: String
}

enum VerseBank {
    static let all: [Verse] = [
        Verse(text: "The LORD is my shepherd; I shall not want.", ref: "Tehillim 23:1"),
        Verse(text: "I will lift up mine eyes unto the hills, from whence cometh my help.", ref: "Tehillim 121:1"),
        Verse(text: "The LORD is my light and my salvation; whom shall I fear?", ref: "Tehillim 27:1"),
        Verse(text: "This is the day which the LORD hath made; we will rejoice and be glad in it.", ref: "Tehillim 118:24"),
        Verse(text: "O taste and see that the LORD is good: blessed is the man that trusteth in him.", ref: "Tehillim 34:8"),
        Verse(text: "Wash me thoroughly from mine iniquity, and cleanse me from my sin.", ref: "Tehillim 51:4"),
        Verse(text: "Trust in the LORD, and do good; so shalt thou dwell in the land.", ref: "Tehillim 37:3"),
        Verse(text: "Create in me a clean heart, O God; and renew a right spirit within me.", ref: "Tehillim 51:10"),
        Verse(text: "Be still, and know that I am God.", ref: "Tehillim 46:10"),
        Verse(text: "Weeping may endure for a night, but joy cometh in the morning.", ref: "Tehillim 30:5"),
    ]

    static func verse(at date: Date, everyHours hours: Int = 1) -> Verse {
        let slot = Int(date.timeIntervalSince1970 / Double(3600 * max(hours, 1)))
        return all[slot % all.count]
    }
}
