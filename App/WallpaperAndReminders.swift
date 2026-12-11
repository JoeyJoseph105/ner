import SwiftUI
import UserNotifications

// MARK: - Wallpaper
// iOS apps can't set the wallpaper directly. We render an image and save it to Photos;
// you then use Photos → Share → Use as Wallpaper (or a Shortcuts automation).

enum WallpaperGenerator {
    @MainActor
    static func render(window: ObservanceWindow, tzid: String?) -> UIImage? {
        let view = WallpaperView(window: window, tzid: tzid)
            .frame(width: 430, height: 932)                     // iPhone Pro Max points
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        return renderer.uiImage
    }
}

struct WallpaperView: View {
    let window: ObservanceWindow
    let tzid: String?

    var body: some View {
        let f = DateFormatter.clock(tzid)
        let verse = VerseBank.verse(at: window.start, everyHours: 24)
        ZStack {
            LinearGradient(colors: [Theme.navy, Color(red: 0.12, green: 0.18, blue: 0.32), Theme.gold.opacity(0.55)],
                           startPoint: .top, endPoint: .bottom)
            VStack(spacing: 18) {
                Spacer().frame(height: 250)               // keep the lock-screen clock area clear
                Text(window.parashaHebrew ?? "שבת שלום").font(.system(size: 44, weight: .bold, design: .serif))
                Text(window.parasha.map { "Shabbat \($0)" } ?? "Shabbat Shalom").font(.title3)
                HStack(spacing: 30) {
                    Label(f.string(from: window.start), systemImage: "flame.fill")
                    Label(f.string(from: window.end), systemImage: "moon.stars.fill")
                }.font(.title2)
                Spacer()
                Text("“\(verse.text)”").font(.system(size: 20, design: .serif)).multilineTextAlignment(.center).padding(.horizontal, 36)
                Text(verse.ref).font(.caption).opacity(0.7)
                Spacer().frame(height: 120)
            }
            .foregroundStyle(.white)
        }
    }
}

// MARK: - Reminders

enum Reminders {
    /// Schedules a "candle lighting in 45 minutes" notification for the next few windows.
    static func schedule(for windows: [ObservanceWindow], first: ObservanceWindow) async {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
        center.removeAllPendingNotificationRequests()
        for w in windows.prefix(6) {
            let fire = w.start.addingTimeInterval(-45 * 60)
            guard fire > Date() else { continue }
            let content = UNMutableNotificationContent()
            content.title = w.parasha.map { "Shabbat \($0)" } ?? "Shabbat"
            content.body = "Candle lighting in 45 minutes."
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: "shabbat-\(w.start.timeIntervalSince1970)",
                                                        content: content, trigger: trigger))
        }
    }
}
