import SwiftUI
import CoreLocation

// MARK: - Hebrew display helpers

enum Hebrew {
    /// Always removes the cantillation marks (they clutter reading). Vowel points are kept or removed.
    static func clean(_ s: String, vowels: Bool) -> String {
        var out = String.UnicodeScalarView()
        for u in s.unicodeScalars {
            let v = u.value
            if (0x0591...0x05AF).contains(v) { continue }
            if !vowels {
                if (0x05B0...0x05BD).contains(v) || v == 0x05BF || v == 0x05C1 || v == 0x05C2
                    || v == 0x05C4 || v == 0x05C5 || v == 0x05C7 { continue }
            }
            out.append(u)
        }
        var t = String(out)
        t = t.replacingOccurrences(of: "\\{[^}]*\\}", with: "", options: .regularExpression)
        return t.trimmingCharacters(in: .whitespaces)
    }
}

struct ScreenTitle: View {
    let eyebrow: String?
    let title: String
    var he: String? = nil
    var inset: Bool = true
    private var topInset: CGFloat {
        guard inset else { return 0 }
        let w = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }.first { $0.isKeyWindow }
        return (w?.safeAreaInsets.top ?? 47) + 4
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let eyebrow { Text(eyebrow).font(.caption.weight(.semibold)).foregroundStyle(Theme.gold) }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(title).font(Theme.serif(34, weight: .bold)).foregroundStyle(Theme.navy)
                if let he { Text(he).font(.system(size: 24, weight: .semibold, design: .serif)).foregroundStyle(Theme.gold) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, topInset)
    }
}

struct GoldBadge: View {
    let icon: String
    var body: some View {
        Image(systemName: icon).font(.headline).foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(LinearGradient(colors: [Theme.gold, Theme.amber], startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Reader

struct ReaderScreen: View {
    let title: String
    let he: [String]
    let en: [String]
    @AppStorage("hebrewVowels") private var vowels = true
    @AppStorage("hebrewSize") private var size = 26.0
    @AppStorage("speechRate") private var rate = 0.4
    @State private var mode = 2   // 0 Hebrew, 1 English, 2 both
    @StateObject private var speech = SpeechReader()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                ScrollCreditMarker()
                Picker("Language", selection: $mode) {
                    Text("עברית").tag(0); Text("English").tag(1); Text("Both").tag(2)
                }
                .pickerStyle(.segmented)

                if mode != 1 {
                    Toggle(isOn: $vowels) {
                        Label("Vowels (nikkud)", systemImage: "textformat.abc.dottedunderline")
                            .font(.subheadline).foregroundStyle(Theme.navy)
                    }
                    .tint(Theme.gold)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                }

                if !he.isEmpty {
                    VStack(spacing: 6) {
                        HStack(spacing: 12) {
                            Button { speech.toggle(verses: he, rate: rate) } label: {
                                Image(systemName: speech.isSpeaking ? "stop.fill" : "play.fill")
                                    .font(.headline).foregroundStyle(.white)
                                    .frame(width: 42, height: 42)
                                    .background(Theme.gold, in: Circle())
                            }
                            Image(systemName: "tortoise.fill").foregroundStyle(Theme.navy.opacity(0.6))
                            Slider(value: $rate, in: 0.2...0.55).tint(Theme.gold)
                            Image(systemName: "hare.fill").foregroundStyle(Theme.navy.opacity(0.6))
                        }
                        Text(speech.missingVoice
                             ? "No Hebrew voice found. Add one in iPhone Settings, Accessibility, Spoken Content, Voices."
                             : "Read aloud in \(Pronunciation.current.title) pronunciation. Change it in Settings.")
                            .font(.caption2).foregroundStyle(Theme.navy.opacity(0.6)).multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                }

                if he.isEmpty && en.isEmpty {
                    Text("Nothing to show.").foregroundStyle(Theme.navy.opacity(0.65))
                }
                ForEach(0..<max(he.count, en.count), id: \.self) { i in
                    VStack(spacing: 10) {
                        if mode != 1, i < he.count {
                            Text(Hebrew.clean(he[i], vowels: vowels))
                                .font(.system(size: size, design: .serif))
                                .lineSpacing(6)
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
                    .foregroundStyle(Theme.navy)
                    .padding(18)
                    .frame(maxWidth: .infinity)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.gold, lineWidth: speech.current == i ? 2 : 0))
                    .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
                }
                if let ins = Insights.lookup(title) { InsightPanel(insight: ins) }
            }
            .padding(20)
        }
        .creditsStreakOnScroll()
        .toolbar { ToolbarItem(placement: .topBarTrailing) { ShareLink(item: title + "\n\n" + he.joined(separator: "\n") + "\n\n" + en.joined(separator: "\n")) } }
        .onDisappear { speech.stop() }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LiveReaderScreen: View {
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
                ReaderScreen(title: title, he: he, en: en)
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

struct PsalmScreen: View {
    let number: Int
    @AppStorage("favPsalms") private var favRaw = ""

    private var favs: [Int] { favRaw.split(separator: ",").compactMap { Int($0) } }
    private var isFav: Bool { favs.contains(number) }

    var body: some View {
        Group {
            if let p = ContentStore.psalms.first(where: { $0.n == number }) {
                ReaderScreen(title: "Psalm \(number)", he: p.he, en: p.en)
            } else {
                LiveReaderScreen(title: "Psalm \(number)", ref: "Psalms.\(number)")
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { toggle() } label: {
                    Image(systemName: isFav ? "heart.fill" : "heart").foregroundStyle(Theme.gold)
                }
            }
        }
    }

    private func toggle() {
        var list = favs
        if let i = list.firstIndex(of: number) { list.remove(at: i) } else { list.append(number) }
        favRaw = list.map(String.init).joined(separator: ",")
    }
}

// MARK: - Tehillim

struct TehillimCategory: Identifiable {
    let name: String
    let icon: String
    let colors: [Color]
    let psalms: [Int]
    var id: String { name }
}

struct TehillimScreen: View {
    @AppStorage("favPsalms") private var favRaw = ""
    @State private var tab = 0
    @State private var query = ""

    private let categories: [TehillimCategory] = [
        TehillimCategory(name: "Calm & trust", icon: "leaf.fill", colors: [Color(red: 0.35, green: 0.62, blue: 0.55), Color(red: 0.2, green: 0.42, blue: 0.4)], psalms: [23, 91, 121, 131, 16]),
        TehillimCategory(name: "Strength & protection", icon: "shield.fill", colors: [Color(red: 0.3, green: 0.38, blue: 0.7), Color(red: 0.12, green: 0.17, blue: 0.4)], psalms: [27, 46, 91, 121, 3]),
        TehillimCategory(name: "Hope & comfort", icon: "sun.max.fill", colors: [Theme.amber, Color(red: 0.8, green: 0.45, blue: 0.2)], psalms: [42, 43, 130, 146, 34]),
        TehillimCategory(name: "Gratitude & joy", icon: "heart.fill", colors: [Color(red: 0.85, green: 0.45, blue: 0.5), Color(red: 0.6, green: 0.25, blue: 0.4)], psalms: [100, 103, 118, 136, 150]),
        TehillimCategory(name: "Guidance", icon: "book.fill", colors: [Theme.gold, Color(red: 0.55, green: 0.42, blue: 0.15)], psalms: [1, 19, 25, 32, 119]),
        TehillimCategory(name: "Healing", icon: "cross.fill", colors: [Color(red: 0.4, green: 0.6, blue: 0.8), Color(red: 0.2, green: 0.35, blue: 0.6)], psalms: [6, 30, 41, 88, 107]),
    ]

    private var favorites: [Int] { favRaw.split(separator: ",").compactMap { Int($0) } }

    private var todayPsalm: Int {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        return SessionBuilder.dailyPsalms[day % SessionBuilder.dailyPsalms.count]
    }

    private var searchHits: [Int] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        if let n = Int(q.replacingOccurrences(of: "psalm", with: "").trimmingCharacters(in: .whitespaces)), (1...150).contains(n) {
            return [n]
        }
        return ContentStore.psalms.filter { p in p.en.contains { $0.lowercased().contains(q) } }.prefix(30).map { $0.n }
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    ScreenTitle(eyebrow: "150 psalms", title: "Tehillim", he: "תהילים").padding(.top, 6)

                    Picker("", selection: $tab) {
                        Text("Library").tag(0); Text("Favorites").tag(1)
                    }
                    .pickerStyle(.segmented)

                    if tab == 0 {
                        HStack(spacing: 10) {
                            Image(systemName: "magnifyingglass").foregroundStyle(Theme.navy.opacity(0.65))
                            TextField("Search a number or a word", text: $query)
                        }
                        .padding(14)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))

                        if !query.isEmpty {
                            rows(searchHits, empty: "No matches.")
                        } else {
                            todayCard
                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible())], spacing: 14) {
                                ForEach(categories) { c in
                                    NavigationLink {
                                        PsalmListScreen(title: c.name, numbers: c.psalms)
                                    } label: { tile(c) }
                                }
                            }
                            NavigationLink {
                                PsalmGridScreen()
                            } label: {
                                HStack {
                                    GoldBadge(icon: "square.grid.3x3.fill")
                                    Text("All 150 psalms").font(.headline).foregroundStyle(Theme.navy)
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
                                }
                                .cardStyle()
                            }
                        }
                    } else {
                        rows(favorites, empty: "Tap the heart on a psalm to keep it here.")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }

    private var todayCard: some View {
        NavigationLink {
            PsalmScreen(number: todayPsalm)
        } label: {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(colors: [Theme.ink, Theme.dusk], startPoint: .topLeading, endPoint: .bottomTrailing)
                Circle().fill(Theme.gold.opacity(0.35)).frame(width: 180, height: 180).blur(radius: 30).offset(x: 160, y: -40)
                VStack(alignment: .leading, spacing: 6) {
                    Text("PSALM OF THE DAY").font(.caption2.weight(.bold)).foregroundStyle(Theme.onDark)
                    Text("Psalm \(todayPsalm)").font(Theme.serif(30, weight: .bold)).foregroundStyle(.white)
                    Text("Read now").font(.subheadline).foregroundStyle(.white.opacity(0.75))
                }
                .padding(20)
            }
            .frame(minHeight: 150)
            .clipShape(RoundedRectangle(cornerRadius: 24))
        }
    }

    private static let heNames: [String: String] = ["Calm & trust": "שלווה ובטחון", "Strength & protection": "עוז והגנה", "Hope & comfort": "תקווה ונחמה", "Gratitude & joy": "הודיה ושמחה", "Guidance": "הדרכה", "Healing": "רפואה"]
    private func tile(_ c: TehillimCategory) -> some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: c.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            Image(systemName: c.icon).font(.system(size: 54)).foregroundStyle(.white.opacity(0.18))
                .offset(x: 70, y: -22)
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: c.icon).font(.title3).foregroundStyle(.white).padding(.bottom, 6)
                Text(c.name).font(.subheadline.weight(.semibold)).foregroundStyle(.white).multilineTextAlignment(.leading)
                Text(Self.heNames[c.name] ?? "").font(.system(size: 13, design: .serif)).foregroundStyle(.white.opacity(0.85))
            }
            .padding(14)
        }
        .frame(height: 136)
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    @ViewBuilder
    private func rows(_ numbers: [Int], empty: String) -> some View {
        if numbers.isEmpty {
            Text(empty).font(.subheadline).foregroundStyle(Theme.navy.opacity(0.65)).padding(.top, 20)
        } else {
            VStack(spacing: 10) {
                ForEach(numbers, id: \.self) { n in
                    NavigationLink { PsalmScreen(number: n) } label: { PsalmRow(n: n) }
                }
            }
        }
    }
}

struct PsalmRow: View {
    let n: Int
    var body: some View {
        HStack(spacing: 14) {
            Text("\(n)").font(.system(.headline, design: .rounded)).foregroundStyle(Theme.gold)
                .frame(width: 44, height: 44)
                .background(Theme.gold.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
            Text("Psalm \(n)").font(.headline).foregroundStyle(Theme.navy)
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct PsalmListScreen: View {
    let title: String
    let numbers: [Int]
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 10) {
                ForEach(numbers, id: \.self) { n in
                    NavigationLink { PsalmScreen(number: n) } label: { PsalmRow(n: n) }
                }
            }
            .padding(20)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PsalmGridScreen: View {
    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10) {
                ForEach(1...150, id: \.self) { n in
                    NavigationLink { PsalmScreen(number: n) } label: {
                        Text("\(n)").font(.system(.headline, design: .rounded)).foregroundStyle(Theme.navy)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
            .padding(20)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle("All 150 Psalms")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Siddur

struct NusachPicker: View {
    var card = true
    @AppStorage("nusach") private var nusach = "ashkenaz"
    var body: some View {
        HStack {
            Image(systemName: "book.closed.fill").foregroundStyle(Theme.gold)
            Text("Nusach").foregroundStyle(Theme.navy)
            Spacer()
            Picker("Nusach", selection: $nusach) {
                Text("Ashkenaz").tag("ashkenaz")
                Text("Sefard (Chasidic)").tag("sefard")
                Text("Edot HaMizrach").tag("edot")
            }
            .pickerStyle(.menu).tint(Theme.gold)
        }
        .modifier(OptionalCard(on: card))
    }
}

struct OptionalCard: ViewModifier {
    let on: Bool
    func body(content: Content) -> some View {
        if on { content.cardStyle() } else { content }
    }
}

struct SiddurScreen: View {
    @AppStorage("nusach") private var nusach = "ashkenaz"
    private var services: [String] {
        var seen: [String] = []
        for s in ContentStore.siddur where !seen.contains(s.service) { seen.append(s.service) }
        return seen
    }

    private func icon(_ s: String) -> String {
        let l = s.lowercased()
        if l.contains("shacharit") || l.contains("shaharit") { return "sunrise.fill" }
        if l.contains("minchah") || l.contains("mincha") { return "sun.max.fill" }
        if l.contains("maariv") || l.contains("arvit") { return "moon.stars.fill" }
        return "text.book.closed.fill"
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    ScreenTitle(eyebrow: "Tefillah", title: "Siddur", he: "סידור").padding(.top, 6)
                    NusachPicker()
                    ZmanimCard()

                    if ContentStore.siddur.isEmpty {
                        ForEach([PrayerContent.modehAni, PrayerContent.shema]) { p in
                            NavigationLink { ReaderScreen(title: p.title, he: p.hebrew, en: p.english) } label: {
                                HStack(spacing: 14) {
                                    GoldBadge(icon: "text.book.closed.fill")
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(p.title).font(.headline).foregroundStyle(Theme.navy)
                                        Text(p.subtitle).font(.subheadline).foregroundStyle(Theme.navy.opacity(0.65))
                                    }
                                    Spacer()
                                }
                                .cardStyle()
                            }
                        }
                        Text("The full siddur wasn't bundled in this build.").font(.footnote).foregroundStyle(Theme.navy.opacity(0.65))
                    } else {
                        ForEach(services, id: \.self) { svc in
                            let items = ContentStore.siddur.filter { $0.service == svc }
                            NavigationLink { ServiceScreen(name: svc, items: items) } label: {
                                ZStack(alignment: .bottomLeading) {
                                    LinearGradient(colors: [Theme.ink, Theme.dusk], startPoint: .topLeading, endPoint: .bottomTrailing)
                                    Image(systemName: icon(svc)).font(.system(size: 80)).foregroundStyle(Theme.gold.opacity(0.22))
                                        .offset(x: 220, y: -20)
                                    VStack(alignment: .leading, spacing: 6) {
                                        Image(systemName: icon(svc)).font(.title2).foregroundStyle(Theme.onDark)
                                        Text(items.first?.serviceHe ?? "").font(.system(size: 26, weight: .bold, design: .serif)).foregroundStyle(.white)
                                        Text("\(svc)  ·  \(items.count) prayers").font(.subheadline).foregroundStyle(.white.opacity(0.75))
                                    }
                                    .padding(20)
                                }
                                .frame(height: 140)
                                .clipShape(RoundedRectangle(cornerRadius: 24))
                            }
                        }
                        Text("Texts from Sefaria.org.").font(.caption2).foregroundStyle(Theme.navy.opacity(0.65)).padding(.top, 4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }
}

struct ServiceScreen: View {
    let name: String
    let items: [SiddurSection]
    private var groups: [String] {
        var seen: [String] = []
        for s in items where !seen.contains(s.group) { seen.append(s.group) }
        return seen
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(groups, id: \.self) { g in
                    Text(g).font(.caption.weight(.bold)).foregroundStyle(Theme.gold).padding(.top, 10)
                    ForEach(items.filter { $0.group == g }) { s in
                        NavigationLink { ReaderScreen(title: s.title, he: s.he, en: s.en) } label: {
                            HStack {
                                Text(s.title).font(.headline).foregroundStyle(Theme.navy).multilineTextAlignment(.leading)
                                Spacer()
                                Text(s.heTitle).font(.system(.body, design: .serif)).foregroundStyle(Theme.navy.opacity(0.65))
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
                            }
                            .padding(16)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Learn

struct LearnScreen: View {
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
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    ScreenTitle(eyebrow: "Small bites, whenever you have a minute", title: "Learn", he: "לימוד").padding(.top, 6)

                    if model.loading {
                        ProgressView("Loading today's learning…").padding(.top, 40)
                    } else if model.failed {
                        VStack(spacing: 12) {
                            Text("Couldn't load today's learning.").foregroundStyle(Theme.navy.opacity(0.65))
                            Button("Try again") { Task { await model.load() } }.buttonStyle(.borderedProminent).tint(Theme.gold)
                        }
                        .padding(.top, 40)
                    } else {
                        if let first = model.items.first(where: { $0.kind == "Parashat Hashavua" }) {
                            NavigationLink { LiveReaderScreen(title: first.kind, ref: first.ref) } label: {
                                ZStack(alignment: .bottomLeading) {
                                    LinearGradient(colors: [Theme.dusk, Theme.amber.opacity(0.9)], startPoint: .top, endPoint: .bottom)
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("THIS WEEK").font(.caption2.weight(.bold)).foregroundStyle(.white.opacity(0.85))
                                        Text(first.value).font(Theme.serif(28, weight: .bold)).foregroundStyle(.white)
                                        Text("Read the portion").font(.subheadline).foregroundStyle(.white.opacity(0.85))
                                    }
                                    .padding(20)
                                }
                                .frame(height: 150)
                                .clipShape(RoundedRectangle(cornerRadius: 24))
                            }
                        }
                        ForEach(model.items.filter { $0.kind != "Parashat Hashavua" }) { it in
                            NavigationLink { LiveReaderScreen(title: it.kind, ref: it.ref) } label: {
                                HStack(spacing: 14) {
                                    GoldBadge(icon: icon(it.kind))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(it.kind).font(.headline).foregroundStyle(Theme.navy)
                                        Text(it.value).font(.subheadline).foregroundStyle(Theme.navy.opacity(0.65)).multilineTextAlignment(.leading)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
                                }
                                .cardStyle()
                            }
                        }
                        Text("Texts from Sefaria.org.").font(.caption2).foregroundStyle(Theme.navy.opacity(0.65))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
            .task { await model.load() }
        }
    }
}

// MARK: - Profile + settings

struct ProfileScreen: View {
    @EnvironmentObject var model: AppModel
    @AppStorage("hebrewVowels") private var vowels = true
    @AppStorage("hebrewSize") private var size = 26.0
    @State private var showLocation = false
    @State private var savedMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    ScreenTitle(eyebrow: DayInfo.hebrewDate(), title: "Profile", he: "פרופיל").padding(.top, 6)

                    HStack(spacing: 12) {
                        stat("\(model.streak)", "Day streak")
                        stat("\(SharedStore.completedDays.count)", "Sessions")
                        stat(model.todayDone ? "Done" : "Not yet", "Today")
                    }

                    shabbatCard

                    section("Location & times") {
                        Button { showLocation = true } label: {
                            row("mappin.and.ellipse", "Location", model.location?.name ?? "Not set")
                        }
                        .buttonStyle(.plain)
                        HStack(spacing: 14) {
                            Image(systemName: "function").foregroundStyle(Theme.gold).frame(width: 28)
                            Text("Zmanim").foregroundStyle(Theme.navy)
                            Spacer()
                            Picker("Zmanim", selection: Binding(
                                get: { model.profile.name },
                                set: { n in if let p = ObservanceProfile.presets.first(where: { $0.name == n }) { model.setProfile(p) } })) {
                                ForEach(ObservanceProfile.presets, id: \.name) { Text($0.name).tag($0.name) }
                            }
                            .pickerStyle(.menu).tint(Theme.gold)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 6)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                    }

                    section("Reading") {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle(isOn: $vowels) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Hebrew with vowels (nikkud)").foregroundStyle(Theme.navy)
                                    Text("Makes the Hebrew easier to read").font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
                                }
                            }
                            .tint(Theme.gold)
                            Text(Hebrew.clean("בְּרֵאשִׁית בָּרָא אֱלֹהִים", vowels: vowels))
                                .font(.system(size: size, design: .serif)).foregroundStyle(Theme.navy)
                                .environment(\.layoutDirection, .rightToLeft)
                                .frame(maxWidth: .infinity)
                            HStack {
                                Image(systemName: "textformat.size.smaller").foregroundStyle(Theme.navy.opacity(0.65))
                                Slider(value: $size, in: 20...40, step: 2).tint(Theme.gold)
                                Image(systemName: "textformat.size.larger").foregroundStyle(Theme.navy.opacity(0.65))
                            }
                        }
                        .padding(16)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                    }

                    section("Widgets & wallpaper") {
                        NavigationLink { WidgetGuideView() } label: {
                            row("square.grid.2x2.fill", "Widget setup guide", nil)
                        }
                        .buttonStyle(.plain)
                        Button {
                            if let w = model.window, let img = WallpaperGenerator.render(window: w, tzid: model.location?.tzid) {
                                UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                                savedMessage = "Saved. Open Photos, tap Share, then Use as Wallpaper."
                            }
                        } label: {
                            row("photo.fill", "Save Shabbat wallpaper to Photos", nil)
                        }
                        .buttonStyle(.plain)
                        if let savedMessage {
                            Text(savedMessage).font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
                        }
                    }

                    Text("Candle lighting and Havdalah times from Hebcal.com (CC BY 4.0). Texts from Sefaria.org.")
                        .font(.caption2).foregroundStyle(Theme.navy.opacity(0.65)).multilineTextAlignment(.center).padding(.top, 6)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
            .sheet(isPresented: $showLocation) { LocationSheet().environmentObject(model) }
        }
    }

    private var shabbatCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Shabbat", systemImage: "moon.stars.fill").font(.headline).foregroundStyle(Theme.onDark)
            if let w = model.window {
                let f = DateFormatter.clock(model.location?.tzid)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Starts").font(.caption).foregroundStyle(.white.opacity(0.6))
                        Text(f.string(from: w.start)).font(.system(size: 28, weight: .semibold, design: .rounded)).foregroundStyle(.white)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Ends").font(.caption).foregroundStyle(.white.opacity(0.6))
                        Text(f.string(from: w.end)).font(.system(size: 28, weight: .semibold, design: .rounded)).foregroundStyle(.white)
                    }
                }
            } else {
                Text("Loading…").foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.ink, in: RoundedRectangle(cornerRadius: 24))
    }

    private func section<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).font(.caption.weight(.bold)).foregroundStyle(Theme.gold)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 22, weight: .bold, design: .rounded)).foregroundStyle(Theme.navy)
                .minimumScaleFactor(0.7).lineLimit(1)
            Text(label).font(.caption2).foregroundStyle(Theme.navy.opacity(0.65))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
    }

    private func row(_ icon: String, _ title: String, _ detail: String?) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).foregroundStyle(Theme.gold).frame(width: 28)
            Text(title).foregroundStyle(Theme.navy)
            Spacer()
            if let detail { Text(detail).font(.subheadline).foregroundStyle(Theme.navy.opacity(0.65)) }
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
    }
}
