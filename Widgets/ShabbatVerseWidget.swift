import WidgetKit
import SwiftUI

// Shabbat times + verse (like the reference lock-screen widget)

struct ShabbatVerseView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ShabbatEntry

    var body: some View {
        let tz = SharedStore.location?.tzid
        let clock = DateFormatter.clock(tz)
        let verse = VerseBank.verse(at: entry.date)
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                if let w = entry.window {
                    HStack(spacing: 6) {
                        Image(systemName: "flame.fill").font(.caption2)
                        Text(clock.string(from: w.start)).font(.caption.weight(.semibold))
                        Image(systemName: "moon.stars.fill").font(.caption2)
                        Text(clock.string(from: w.end)).font(.caption.weight(.semibold))
                    }
                } else {
                    Text("Open Ner to set location").font(.caption2)
                }
                Text(verse.text).font(.system(size: 10, design: .serif)).lineLimit(2).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetAccentable()
        default:
            VStack(alignment: .leading, spacing: 8) {
                if let w = entry.window {
                    Text(w.parashaHebrew ?? "שבת").font(.system(size: 20, weight: .bold, design: .serif)).foregroundStyle(.white)
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Candles").font(.caption2).foregroundStyle(Theme.gold)
                            Text(clock.string(from: w.start)).font(.system(.title3, design: .rounded).weight(.semibold)).foregroundStyle(.white)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Havdalah").font(.caption2).foregroundStyle(Theme.gold)
                            Text(clock.string(from: w.end)).font(.system(.title3, design: .rounded).weight(.semibold)).foregroundStyle(.white)
                        }
                    }
                } else {
                    Text("Open Ner to set your location").font(.caption).foregroundStyle(.white)
                }
                Text(verse.text).font(.system(size: 11, design: .serif)).foregroundStyle(.white.opacity(0.8)).lineLimit(2)
                Text(entry.locationName).font(.system(size: 9)).foregroundStyle(.white.opacity(0.5))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct ShabbatVerseWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ShabbatVerse", provider: ShabbatProvider()) { entry in
            ShabbatVerseView(entry: entry).containerBackground(Theme.ink, for: .widget)
        }
        .configurationDisplayName("Shabbat + verse")
        .description("Candle lighting, Havdalah and a Tehillim verse together.")
        .supportedFamilies([.accessoryRectangular, .systemSmall, .systemMedium])
    }
}
