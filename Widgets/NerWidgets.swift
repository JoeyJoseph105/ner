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
        guard let w = entry.window else { return AnyView(Text("Open Ner to set your location").font(.caption)) }
        let clock = DateFormatter.clock(tz)
        let active = w.isActive(at: entry.date)

        switch family {
        case .accessoryInline:
            return AnyView(Text(active ? "Havdalah \(clock.string(from: w.end))" : "Candles \(clock.string(from: w.start))"))
        case .accessoryRectangular:
            return AnyView(
                VStack(alignment: .leading, spacing: 2) {
                    Text(w.parasha.map { "Shabbat · \($0)" } ?? "Shabbat")
                        .font(.system(.caption, design: .serif).weight(.semibold))
                        .lineLimit(1)
                    Label(clock.string(from: w.start), systemImage: "flame").font(.caption2)
                    Label(clock.string(from: w.end), systemImage: "moon.stars").font(.caption2)
                    Text(w.start, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                        .font(.system(size: 9)).foregroundStyle(.secondary)
                }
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
        .configurationDisplayName("Shabbat times")
        .description("Candle lighting and Havdalah for your location.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .systemSmall])
    }
}

// MARK: - Verse

struct VerseEntry: TimelineEntry {
    let date: Date
    let verse: Verse
}

struct VerseProvider: TimelineProvider {
    func placeholder(in context: Context) -> VerseEntry { VerseEntry(date: Date(), verse: VerseBank.all[0]) }
    func getSnapshot(in context: Context, completion: @escaping (VerseEntry) -> Void) {
        completion(placeholder(in: context))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<VerseEntry>) -> Void) {
        // Pre-compute the next 24 hours; iOS decides the exact refresh moment.
        let start = Calendar.current.dateInterval(of: .hour, for: Date())?.start ?? Date()
        let entries = (0..<24).compactMap { h -> VerseEntry? in
            guard let d = Calendar.current.date(byAdding: .hour, value: h, to: start) else { return nil }
            return VerseEntry(date: d, verse: VerseBank.verse(at: d))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct VerseView: View {
    @Environment(\.widgetFamily) private var family
    let entry: VerseEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(entry.verse.text)
                .font(.system(family == .accessoryRectangular ? .caption : .body, design: .serif))
                .minimumScaleFactor(0.7)
                .lineLimit(family == .accessoryRectangular ? 4 : 6)
            Text("• \(entry.verse.ref)").font(.system(size: 9)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetAccentable()
    }
}

struct VerseWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TehillimVerse", provider: VerseProvider()) { entry in
            VerseView(entry: entry).containerBackground(Theme.cream, for: .widget)
        }
        .configurationDisplayName("Tehillim verse")
        .description("A verse that changes through the day.")
        .supportedFamilies([.accessoryRectangular, .systemSmall, .systemMedium])
    }
}
