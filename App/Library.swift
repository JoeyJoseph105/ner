import SwiftUI

// MARK: - Bundled content (written at build time by tools/fetch_sefaria.py)

struct SiddurSection: Codable, Identifiable, Hashable {
    let service: String
    let serviceHe: String
    let group: String
    let title: String
    let heTitle: String
    let he: [String]
    let en: [String]
    var id: String { service + "|" + group + "|" + title }
}

struct Psalm: Codable, Identifiable, Hashable {
    let n: Int
    let he: [String]
    let en: [String]
    var id: Int { n }
}

enum ContentStore {
    private static var cache: [String: [SiddurSection]] = [:]
    /// Siddur for the nusach chosen in Settings (falls back to Ashkenaz if that file wasn't bundled).
    static var siddur: [SiddurSection] {
        let n = UserDefaults.standard.string(forKey: "nusach") ?? "ashkenaz"
        if let c = cache[n] { return c }
        var v: [SiddurSection] = n == "ashkenaz" ? load("siddur") : load("siddur_" + n)
        if v.isEmpty { v = load("siddur") }
        cache[n] = v
        return v
    }
    static let psalms: [Psalm] = load("tehillim")

    private static func load<T: Decodable>(_ name: String) -> [T] {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let items = try? JSONDecoder().decode([T].self, from: data) else { return [] }
        return items
    }
}

// MARK: - Live text from Sefaria (used for Torah learning and as a fallback)

enum Sefaria {
    static func strip(_ s: String) -> String {
        var t = s
        for p in ["<sup[^>]*>.*?</sup>", "<i class=\"footnote\".*?</i>", "<[^>]+>"] {
            t = t.replacingOccurrences(of: p, with: "", options: .regularExpression)
        }
        t = t.replacingOccurrences(of: "&nbsp;", with: " ").replacingOccurrences(of: "&thinsp;", with: " ")
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func flatten(_ any: Any?) -> [String] {
        if let s = any as? String { let c = strip(s); return c.isEmpty ? [] : [c] }
        if let a = any as? [Any] { return a.flatMap { flatten($0) } }
        return []
    }

    static func fetch(ref: String) async throws -> (he: [String], en: [String]) {
        let enc = ref.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ref
        guard let url = URL(string: "https://www.sefaria.org/api/v3/texts/\(enc)?version=hebrew&version=english") else {
            throw URLError(.badURL)
        }
        let (data, _) = try await URLSession.shared.data(from: url)
        guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let versions = obj["versions"] as? [[String: Any]] else { throw URLError(.cannotParseResponse) }
        var he: [String] = [], en: [String] = []
        for v in versions {
            let lines = flatten(v["text"])
            if (v["language"] as? String) == "he" { he += lines } else { en += lines }
        }
        return (he, en)
    }
}

// MARK: - Reader

struct ReaderView: View {
    let title: String
    let he: [String]
    let en: [String]
    @State private var mode = 2   // 0 = Hebrew, 1 = English, 2 = both

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Picker("Language", selection: $mode) {
                    Text("עברית").tag(0); Text("English").tag(1); Text("Both").tag(2)
                }.pickerStyle(.segmented)

                if he.isEmpty && en.isEmpty {
                    Text("Nothing to show.").foregroundStyle(Theme.navy.opacity(0.65))
                }
                ForEach(0..<max(he.count, en.count), id: \.self) { i in
                    VStack(spacing: 6) {
                        if mode != 1, i < he.count {
                            Text(he[i])
                                .font(.system(size: 26, design: .serif))
                                .multilineTextAlignment(.center)
                                .environment(\.layoutDirection, .rightToLeft)
                                .frame(maxWidth: .infinity)
                        }
                        if mode != 0, i < en.count {
                            Text(en[i])
                                .font(Theme.serif(17))
                                .multilineTextAlignment(.center)
                                .foregroundStyle(mode == 2 ? Color.secondary : Theme.navy)
                        }
                    }
                }
            }
            .padding(20)
            .foregroundStyle(Theme.navy)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Loads a Sefaria ref when the screen opens.
struct LiveReaderView: View {
    let title: String
    let ref: String
    @State private var he: [String] = []
    @State private var en: [String] = []
    @State private var loading = true
    @State private var failed = false

    var body: some View {
        Group {
            if loading {
                ProgressView("Loading…").frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.cream)
            } else if failed {
                Text("Couldn't load this text. Check your connection and try again.")
                    .multilineTextAlignment(.center).padding().frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.cream)
            } else {
                ReaderView(title: title, he: he, en: en)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            do { let r = try await Sefaria.fetch(ref: ref); he = r.he; en = r.en; failed = r.he.isEmpty && r.en.isEmpty }
            catch { failed = true }
            loading = false
        }
    }
}

// MARK: - Siddur

struct SiddurTab: View {
    private var services: [String] {
        var seen: [String] = []
        for s in ContentStore.siddur where !seen.contains(s.service) { seen.append(s.service) }
        return seen
    }

    var body: some View {
        NavigationStack {
            Group {
                if ContentStore.siddur.isEmpty {
                    List {
                        Section("Starter prayers") {
                            ForEach([PrayerContent.modehAni, PrayerContent.shema]) { p in
                                NavigationLink(p.title) { ReaderView(title: p.title, he: p.hebrew, en: p.english) }
                            }
                        }
                        Section { Text("The full siddur wasn't bundled in this build.").font(.footnote) }
                    }
                } else {
                    List {
                        ForEach(services, id: \.self) { svc in
                            let items = ContentStore.siddur.filter { $0.service == svc }
                            Section {
                                NavigationLink {
                                    ServiceView(name: svc, items: items)
                                } label: {
                                    HStack {
                                        Text(svc).font(.headline)
                                        Spacer()
                                        Text(items.first?.serviceHe ?? "").font(.title3)
                                    }
                                }
                            }
                        }
                        Section { Text("Texts from Sefaria.org.").font(.caption2) }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.cream.ignoresSafeArea())
            .navigationTitle("Siddur")
        }
    }
}

struct ServiceView: View {
    let name: String
    let items: [SiddurSection]
    private var groups: [String] {
        var seen: [String] = []
        for s in items where !seen.contains(s.group) { seen.append(s.group) }
        return seen
    }
    var body: some View {
        List {
            ForEach(groups, id: \.self) { g in
                Section(g) {
                    ForEach(items.filter { $0.group == g }) { s in
                        NavigationLink {
                            ReaderView(title: s.title, he: s.he, en: s.en)
                        } label: {
                            HStack { Text(s.title); Spacer(); Text(s.heTitle).foregroundStyle(Theme.navy.opacity(0.65)) }
                        }
                    }
                }
            }
        }
        .navigationTitle(name)
    }
}

// MARK: - Tehillim

struct TehillimTab: View {
    struct Category: Identifiable {
        let name: String
        let icon: String
        let psalms: [Int]
        var id: String { name }
    }
    private let categories: [Category] = [
        Category(name: "Calm & trust", icon: "leaf.fill", psalms: [23, 91, 121, 131, 16]),
        Category(name: "Strength & protection", icon: "shield.fill", psalms: [27, 46, 91, 121, 3]),
        Category(name: "Hope & comfort", icon: "sun.max.fill", psalms: [42, 43, 130, 146, 34]),
        Category(name: "Gratitude & joy", icon: "heart.fill", psalms: [100, 103, 118, 136, 150]),
        Category(name: "Guidance", icon: "book.fill", psalms: [1, 19, 25, 32, 119]),
        Category(name: "Healing", icon: "cross.fill", psalms: [6, 30, 41, 88, 107]),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    ForEach(categories) { c in
                        NavigationLink {
                            PsalmList(title: c.name, numbers: c.psalms)
                        } label: {
                            VStack(spacing: 10) {
                                Image(systemName: c.icon).font(.title).foregroundStyle(Theme.gold)
                                Text(c.name).font(.headline).foregroundStyle(Theme.navy).multilineTextAlignment(.center)
                            }.frame(maxWidth: .infinity, minHeight: 100).cardStyle()
                        }
                    }
                }.padding(20)

                NavigationLink {
                    PsalmList(title: "All 150 Psalms", numbers: Array(1...150))
                } label: {
                    Text("All 150 Psalms").frame(maxWidth: .infinity)
                }
                .buttonStyle(GoldButton()).padding(.horizontal, 20).padding(.bottom, 24)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationTitle("Tehillim")
        }
    }
}

struct PsalmList: View {
    let title: String
    let numbers: [Int]
    var body: some View {
        List(numbers, id: \.self) { n in
            NavigationLink("Psalm \(n)") { PsalmView(number: n) }
        }
        .navigationTitle(title)
    }
}

struct PsalmView: View {
    let number: Int
    var body: some View {
        if let p = ContentStore.psalms.first(where: { $0.n == number }) {
            ReaderView(title: "Psalm \(number)", he: p.he, en: p.en)
        } else {
            LiveReaderView(title: "Psalm \(number)", ref: "Psalms.\(number)")
        }
    }
}

// MARK: - Learn (today's Torah learning, live from Sefaria)

struct LearnItem: Identifiable {
    let id = UUID()
    let kind: String
    let value: String
    let ref: String
}

@MainActor
final class LearnModel: ObservableObject {
    @Published var items: [LearnItem] = []
    @Published var loading = true
    @Published var failed = false

    func load() async {
        loading = true; failed = false
        defer { loading = false }
        do {
            guard let url = URL(string: "https://www.sefaria.org/api/calendars") else { return }
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let arr = obj["calendar_items"] as? [[String: Any]] else { failed = true; return }
            let wanted = ["Parashat Hashavua", "Haftarah", "Daf Yomi", "Daily Mishnah", "Daily Rambam",
                          "Halakhah Yomit", "Tanakh Yomi", "Tanya Yomi"]
            items = arr.compactMap { it in
                guard let t = (it["title"] as? [String: Any])?["en"] as? String, wanted.contains(t),
                      let ref = it["ref"] as? String else { return nil }
                let v = ((it["displayValue"] as? [String: Any])?["en"] as? String) ?? ref
                return LearnItem(kind: t, value: v, ref: ref)
            }
            failed = items.isEmpty
        } catch { failed = true }
    }
}

struct LearnTab: View {
    @StateObject private var model = LearnModel()
    private func icon(_ k: String) -> String {
        switch k {
        case "Parashat Hashavua": return "scroll.fill"
        case "Haftarah": return "text.book.closed.fill"
        case "Daf Yomi": return "books.vertical.fill"
        case "Tanya Yomi": return "lightbulb.fill"
        default: return "book.fill"
        }
    }
    var body: some View {
        NavigationStack {
            Group {
                if model.loading {
                    ProgressView("Loading today's learning…")
                } else if model.failed {
                    VStack(spacing: 12) {
                        Text("Couldn't load today's learning.")
                        Button("Try again") { Task { await model.load() } }.buttonStyle(.borderedProminent).tint(Theme.gold)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            Text("Small bites, whenever you have a minute.")
                                .font(.subheadline).foregroundStyle(Theme.navy.opacity(0.65)).frame(maxWidth: .infinity, alignment: .leading)
                            ForEach(model.items) { it in
                                NavigationLink {
                                    LiveReaderView(title: it.kind, ref: it.ref)
                                } label: {
                                    HStack(spacing: 14) {
                                        Image(systemName: icon(it.kind)).font(.title2).foregroundStyle(Theme.gold).frame(width: 34)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(it.kind).font(.headline).foregroundStyle(Theme.navy)
                                            Text(it.value).font(.subheadline).foregroundStyle(Theme.navy.opacity(0.65))
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right").foregroundStyle(Theme.navy.opacity(0.65))
                                    }.cardStyle()
                                }
                            }
                            Text("Texts from Sefaria.org.").font(.caption2).foregroundStyle(Theme.navy.opacity(0.65))
                        }.padding(20)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.cream.ignoresSafeArea())
            .navigationTitle("Learn")
            .task { await model.load() }
        }
    }
}
