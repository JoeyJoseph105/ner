import WidgetKit
import SwiftUI

@main
struct NerWidgetBundle: WidgetBundle {
    var body: some Widget {
        ShabbatTimesWidget()
        VerseWidget()
        ShabbatVerseWidget()
        HebrewVerseWidget()
    }
}

// MARK: - Shabbat times

struct ShabbatEntry: TimelineEntry {
    let date: Date
    let window: ObservanceWindow?
    let locationName: String
}

struct ShabbatProvider: TimelineProvider {
    func placeholder(in context: Context) -> ShabbatEntry {
        ShabbatEntry(date: Date(), window: .sample, locationName: "London")
    }

    func getSnapshot(in context: Context, completion: @escaping (ShabbatEntry) -> Void) {
        completion(ShabbatEntry(date: Date(), window: SharedStore.relevantWindow() ?? .sample,
                                locationName: SharedStore.location?.name ?? "London"))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ShabbatEntry>) -> Void) {
        Task {
            if SharedStore.location == nil { SharedStore.location = .london }
            await ShabbatRepository.refreshIfNeeded()
            let now = Date()
            let windows = SharedStore.windows()
            // Re-render at "now" and at every boundary so the widget flips to Havdalah / next week on time.
            var moments: Set<Date> = [now]
            for w in windows { moments.insert(w.start); moments.insert(w.end) }
            let name = SharedStore.location?.name ?? ""
            let entries = moments.filter { $0 >= now }.sorted().map {
                ShabbatEntry(date: $0, window: SharedStore.relevantWindow(at: $0), locationName: name)
            }
            let next = Calendar.current.date(byAdding: .hour, value: 12, to: now) ?? now
            completion(Timeline(entries: entries, policy: .after(next)))
        }
    }
}

struct ShabbatTimesView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ShabbatEntry

    private var tz: String? { SharedStore.location?.tzid }

    var body: some View {
        guard let w = entry.window else { return AnyView(Text("פתחו את נר להגדרת מיקום").font(.caption)) }
        let clock = DateFormatter.clock(tz)
        let active = w.isActive(at: entry.date)

        switch family {
        case .accessoryInline:
            return AnyView(Text(active ? "הבדלה \(clock.string(from: w.end))" : "הדלקת נרות \(clock.string(from: w.start))"))
        case .accessoryRectangular:
            return AnyView(
                VStack(alignment: .trailing, spacing: 1) {
                    Text(w.parashaHebrew ?? "שבת")
                        .font(.system(size: 15, weight: .bold, design: .serif))
                        .lineLimit(1).minimumScaleFactor(0.7)
                    HStack(spacing: 4) {
                        Text(clock.string(from: w.start)).font(.system(.callout, design: .rounded).weight(.semibold))
                        Text("הדלקת נרות").font(.system(size: 11))
                        Image(systemName: "flame.fill").font(.caption2)
                    }
                    HStack(spacing: 4) {
                        Text(clock.string(from: w.end)).font(.system(.callout, design: .rounded).weight(.semibold))
                        Text("הבדלה").font(.system(size: 11))
                        Image(systemName: "moon.stars.fill").font(.caption2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .widgetAccentable()
            )
        default:
            return AnyView(
                VStack(alignment: .leading, spacing: 6) {
                    Text(w.parashaHebrew ?? "שבת").font(.system(size: 22, weight: .bold, design: .serif))
                    Text(w.parasha ?? "Shabbat").font(.caption).foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                    HStack { Image(systemName: "flame.fill").foregroundStyle(Theme.gold); Text(clock.string(from: w.start)) }
                    HStack { Image(systemName: "moon.stars.fill").foregroundStyle(Theme.gold); Text(clock.string(from: w.end)) }
                    Text(entry.locationName).font(.caption2).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            )
        }
    }
}

struct ShabbatTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ShabbatTimes", provider: ShabbatProvider()) { entry in
            ShabbatTimesView(entry: entry)
                .containerBackground(Theme.cream, for: .widget)
        }
        .configurationDisplayName("זמני שבת · Shabbat times")
        .description("הדלקת נרות והבדלה לפי המיקום שלך.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .systemSmall])
    }
}

// MARK: - Verse

struct VerseEntry: TimelineEntry {
    let date: Date
    let verse: HebrewVerse
}

struct VerseProvider: TimelineProvider {
    func placeholder(in context: Context) -> VerseEntry { VerseEntry(date: Date(), verse: HebrewVerseBank.all[0]) }
    func getSnapshot(in context: Context, completion: @escaping (VerseEntry) -> Void) {
        completion(placeholder(in: context))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<VerseEntry>) -> Void) {
        // Pre-compute the next 24 hours; iOS decides the exact refresh moment.
        let start = Calendar.current.dateInterval(of: .hour, for: Date())?.start ?? Date()
        let entries = (0..<24).compactMap { h -> VerseEntry? in
            guard let d = Calendar.current.date(byAdding: .hour, value: h, to: start) else { return nil }
            return VerseEntry(date: d, verse: HebrewVerseBank.verse(at: d))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct VerseView: View {
    @Environment(\.widgetFamily) private var family
    let entry: VerseEntry

    var body: some View {
        VStack(alignment: .trailing, spacing: 3) {
            Text(entry.verse.he)
                .font(.system(size: family == .accessoryRectangular ? 15 : 20, weight: .medium, design: .serif))
                .multilineTextAlignment(.trailing)
                .minimumScaleFactor(0.6)
                .lineLimit(family == .accessoryRectangular ? 3 : 6)
            Text(entry.verse.ref).font(.system(size: 10)).foregroundStyle(.secondary)
        }
        .environment(\.layoutDirection, .rightToLeft)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .widgetAccentable()
    }
}

struct VerseWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TehillimVerse", provider: VerseProvider()) { entry in
            VerseView(entry: entry).containerBackground(Theme.cream, for: .widget)
        }
        .configurationDisplayName("פסוק · Verse")
        .description("פסוק מתהילים בעברית שמתחלף במשך היום.")
        .supportedFamilies([.accessoryRectangular, .systemSmall, .systemMedium])
    }
}
