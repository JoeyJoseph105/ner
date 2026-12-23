import SwiftUI

enum Theme {
    static let gold = Color(red: 0.77, green: 0.63, blue: 0.25)
    static let navy = Color(red: 0.04, green: 0.10, blue: 0.20)
    static let cream = Color(red: 0.98, green: 0.97, blue: 0.94)
    static let card = Color.white
    static let ink = Color(red: 0.06, green: 0.09, blue: 0.17)
    static let dusk = Color(red: 0.13, green: 0.20, blue: 0.36)
    static let amber = Color(red: 0.93, green: 0.62, blue: 0.27)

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
