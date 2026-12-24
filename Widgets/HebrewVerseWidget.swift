import WidgetKit
import SwiftUI

// Tehillim verses in Hebrew with vowels. Works on its own (needs no shared data from the app).

struct HebrewVerse: Hashable {
    let he: String
    let ref: String
}

enum HebrewVerseBank {
    static let all: [HebrewVerse] = [
        HebrewVerse(he: "יְהוָה רֹעִי לֹא אֶחְסָר", ref: "תהילים כ״ג:א"),
        HebrewVerse(he: "אֶשָּׂא עֵינַי אֶל הֶהָרִים מֵאַיִן יָבֹא עֶזְרִי", ref: "תהילים קכ״א:א"),
        HebrewVerse(he: "יְהוָה אוֹרִי וְיִשְׁעִי מִמִּי אִירָא", ref: "תהילים כ״ז:א"),
        HebrewVerse(he: "זֶה הַיּוֹם עָשָׂה יְהוָה נָגִילָה וְנִשְׂמְחָה בוֹ", ref: "תהילים קי״ח:כ״ד"),
        HebrewVerse(he: "טַעֲמוּ וּרְאוּ כִּי טוֹב יְהוָה", ref: "תהילים ל״ד:ט"),
        HebrewVerse(he: "לֵב טָהוֹר בְּרָא לִי אֱלֹהִים וְרוּחַ נָכוֹן חַדֵּשׁ בְּקִרְבִּי", ref: "תהילים נ״א:יב"),
        HebrewVerse(he: "הַרְפּוּ וּדְעוּ כִּי אָנֹכִי אֱלֹהִים", ref: "תהילים מ״ו:יא"),
        HebrewVerse(he: "בָּעֶרֶב יָלִין בֶּכִי וְלַבֹּקֶר רִנָּה", ref: "תהילים ל׳:ו"),
        HebrewVerse(he: "בְּטַח בַּיהוָה וַעֲשֵׂה טוֹב", ref: "תהילים ל״ז:ג"),
        HebrewVerse(he: "שִׁוִּיתִי יְהוָה לְנֶגְדִּי תָמִיד", ref: "תהילים ט״ז:ח"),
        HebrewVerse(he: "גַּם כִּי אֵלֵךְ בְּגֵיא צַלְמָוֶת לֹא אִירָא רָע כִּי אַתָּה עִמָּדִי", ref: "תהילים כ״ג:ד"),
        HebrewVerse(he: "הוֹדוּ לַיהוָה כִּי טוֹב כִּי לְעוֹלָם חַסְדּוֹ", ref: "תהילים קי״ח:א"),
        HebrewVerse(he: "מִמַּעֲמַקִּים קְרָאתִיךָ יְהוָה", ref: "תהילים ק״ל:א"),
        HebrewVerse(he: "יְהוָה יִשְׁמָרְךָ מִכָּל רָע יִשְׁמֹר אֶת נַפְשֶׁךָ", ref: "תהילים קכ״א:ז"),
    ]

    static func verse(at date: Date) -> HebrewVerse {
        let slot = Int(date.timeIntervalSince1970 / 3600)
        return all[slot % all.count]
    }
}

struct HebrewVerseEntry: TimelineEntry {
    let date: Date
    let verse: HebrewVerse
}

struct HebrewVerseProvider: TimelineProvider {
    func placeholder(in context: Context) -> HebrewVerseEntry { HebrewVerseEntry(date: Date(), verse: HebrewVerseBank.all[0]) }
    func getSnapshot(in context: Context, completion: @escaping (HebrewVerseEntry) -> Void) {
        completion(placeholder(in: context))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<HebrewVerseEntry>) -> Void) {
        let start = Calendar.current.dateInterval(of: .hour, for: Date())?.start ?? Date()
        let entries = (0..<24).compactMap { h -> HebrewVerseEntry? in
            guard let d = Calendar.current.date(byAdding: .hour, value: h, to: start) else { return nil }
            return HebrewVerseEntry(date: d, verse: HebrewVerseBank.verse(at: d))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct HebrewVerseView: View {
    @Environment(\.widgetFamily) private var family
    let entry: HebrewVerseEntry

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(entry.verse.he)
                .font(.system(size: family == .accessoryRectangular ? 15 : 20, weight: .medium, design: .serif))
                .multilineTextAlignment(.trailing)
                .lineLimit(family == .accessoryRectangular ? 3 : 5)
                .minimumScaleFactor(0.6)
            Text(entry.verse.ref).font(.system(size: 9)).foregroundStyle(.secondary)
        }
        .environment(\.layoutDirection, .rightToLeft)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .widgetAccentable()
    }
}

struct HebrewVerseWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TehillimHebrew", provider: HebrewVerseProvider()) { entry in
            HebrewVerseView(entry: entry).containerBackground(Theme.cream, for: .widget)
        }
        .configurationDisplayName("Tehillim in Hebrew")
        .description("A verse in Hebrew with vowels that changes through the day.")
        .supportedFamilies([.accessoryRectangular, .systemSmall, .systemMedium])
    }
}
