import SwiftUI

// MARK: - Holidays (Hebcal)

struct HolidayItem: Codable, Identifiable, Hashable {
    let title: String
    let date: String
    let hebrew: String?
    let subcat: String?
    let yomtov: Bool?

    var id: String { date + title }
    var noWork: Bool { yomtov == true }
    var isErev: Bool { title.hasPrefix("Erev ") }
    var isFast: Bool { subcat == "fast" }

    static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()
    var day: Date? { HolidayItem.fmt.date(from: String(date.prefix(10))) }
}

private struct HolidayResponse: Codable { let items: [HolidayItem] }

@MainActor
final class HolidayStore: ObservableObject {
    @Published var items: [HolidayItem] = []
    @Published var loading = false
    @Published var failed = false

    func load(israel: Bool) async {
        let key = israel ? "holidayCacheIL" : "holidayCacheDiaspora"
        if let d = UserDefaults.standard.data(forKey: key),
           let c = try? JSONDecoder().decode([HolidayItem].self, from: d) {
            items = Self.upcoming(c)
        }
        loading = items.isEmpty
        let y = Calendar.current.component(.year, from: Date())
        let il = israel ? "on" : "off"
        var all: [HolidayItem] = []
        for yr in [y, y + 1] {
            let s = "https://www.hebcal.com/hebcal?v=1&cfg=json&maj=on&min=on&mod=off&nx=off&mf=on&ss=off&s=off&i=" + il + "&year=" + String(yr) + "&month=x&lg=s"
            guard let url = URL(string: s) else { continue }
            if let (data, _) = try? await URLSession.shared.data(from: url),
               let r = try? JSONDecoder().decode(HolidayResponse.self, from: data) {
                all += r.items
            }
        }
        if all.isEmpty {
            failed = items.isEmpty
        } else {
            items = Self.upcoming(all)
            if let enc = try? JSONEncoder().encode(all) { UserDefaults.standard.set(enc, forKey: key) }
            failed = false
        }
        loading = false
    }

    static func upcoming(_ list: [HolidayItem]) -> [HolidayItem] {
        let today = Calendar.current.startOfDay(for: Date())
        let keep = list.filter { i in
            guard let d = i.day, d >= today else { return false }
            if i.noWork || i.isErev || i.isFast { return true }
            if i.subcat == "major" { return true }
            return i.title.hasPrefix("Chanukah: 1 ") || i.title.hasPrefix("Purim")
        }
        return keep.sorted { ($0.day ?? .distantFuture) < ($1.day ?? .distantFuture) }
    }
}

struct CalendarScreen: View {
    @EnvironmentObject var model: AppModel
    @StateObject private var store = HolidayStore()

    private var israel: Bool { model.location?.tzid == "Asia/Jerusalem" }

    private var nextNoWork: HolidayItem? { store.items.first { $0.noWork } }

    private func daysAway(_ d: Date?) -> Int {
        guard let d else { return 0 }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: d)).day ?? 0
    }

    private var noWorkSoon: Int {
        store.items.filter { $0.noWork && daysAway($0.day) <= 90 }.count
    }

    private var months: [(String, [HolidayItem])] {
        let f = DateFormatter()
        f.dateFormat = "LLLL yyyy"
        var out: [(String, [HolidayItem])] = []
        for i in store.items {
            guard let d = i.day else { continue }
            let k = f.string(from: d)
            if let last = out.last, last.0 == k { out[out.count - 1].1.append(i) } else { out.append((k, [i])) }
        }
        return out
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                ScreenTitle(eyebrow: israel ? "Israel schedule" : "Diaspora schedule", title: "Chagim and Yom Tov")
                    .padding(.top, 6)

                if let n = nextNoWork {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Next work-free day", systemImage: "briefcase.fill")
                            .font(.caption.weight(.semibold)).foregroundStyle(Theme.onDark)
                        Text(n.title).font(Theme.serif(26, weight: .bold)).foregroundStyle(.white)
                        let d = daysAway(n.day)
                        Text(d <= 0 ? "Today" : (d == 1 ? "Tomorrow" : "In " + String(d) + " days"))
                            .font(.headline).foregroundStyle(.white.opacity(0.9))
                        Text("It starts at candle lighting the evening before and ends at nightfall. Tell work early, swap shifts and sort food and travel in advance.")
                            .font(.footnote).foregroundStyle(.white.opacity(0.75))
                        Text(String(noWorkSoon) + " work-free days in the next 90 days")
                            .font(.footnote.weight(.semibold)).foregroundStyle(Theme.onDark)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.ink, in: RoundedRectangle(cornerRadius: 24))
                }

                if store.loading { ProgressView().frame(maxWidth: .infinity).padding(.top, 20) }
                if store.failed {
                    Text("Couldn't load the calendar. Check your connection and try again.")
                        .font(.footnote).foregroundStyle(Theme.navy.opacity(0.65))
                }

                ForEach(months, id: \.0) { month in
                    Text(month.0.uppercased()).font(.caption.weight(.bold)).foregroundStyle(Theme.gold).padding(.top, 6)
                    ForEach(month.1) { item in row(item) }
                }

                Text("Dates from Hebcal.com (CC BY 4.0). Yom Tov days are marked work-free; Erev means the day before.")
                    .font(.caption2).foregroundStyle(Theme.navy.opacity(0.6)).padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .task { await store.load(israel: israel) }
    }

    private func badge(_ item: HolidayItem) -> (String, Color)? {
        if item.noWork { return ("No work", Theme.gold) }
        if item.isErev { return ("Prepare", Theme.amber) }
        if item.isFast { return ("Fast", Theme.dusk) }
        return nil
    }

    private func row(_ item: HolidayItem) -> some View {
        HStack(spacing: 14) {
            VStack(spacing: 0) {
                Text(item.day.map { $0.formatted(.dateTime.day()) } ?? "").font(.system(size: 24, weight: .bold, design: .rounded))
                Text(item.day.map { $0.formatted(.dateTime.weekday(.abbreviated)) } ?? "").font(.caption2)
            }
            .foregroundStyle(Theme.navy)
            .frame(width: 48)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title).font(.headline).foregroundStyle(Theme.navy)
                if let h = item.hebrew, !h.isEmpty {
                    Text(h).font(.system(size: 15, design: .serif)).foregroundStyle(Theme.navy.opacity(0.65))
                }
            }
            Spacer()
            if let b = badge(item) {
                Text(b.0).font(.caption2.weight(.bold)).foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(b.1, in: Capsule())
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Parsha: what it is about and how to use it

struct ParshaInsight {
    let aliases: [String]
    let theme: String
    let life: String
}

enum ParshaBank {
    static func norm(_ s: String) -> String {
        s.lowercased().filter { $0.isLetter }
    }

    static func find(_ name: String) -> [ParshaInsight] {
        let whole = norm(name)
        if let e = all.first(where: { $0.aliases.contains(whole) }) { return [e] }
        var out: [ParshaInsight] = []
        let parts = name.split(whereSeparator: { "-–/".contains($0) }).map { norm(String($0)) }
        for p in parts {
            if let e = all.first(where: { $0.aliases.contains(p) }) { out.append(e) }
        }
        return out
    }

    static let all: [ParshaInsight] = [
        ParshaInsight(aliases: ["bereshit", "bereishit", "bereshis"], theme: "The creation of the world, and of people made in God's image with the job of looking after it.", life: "Every day is a fresh page. What you do with your time and your words really counts."),
        ParshaInsight(aliases: ["noach", "noah"], theme: "Noach stays good in a world that isn't, builds the ark, then rebuilds after the flood.", life: "Staying decent when those around you aren't is hard, and it protects the people near you."),
        ParshaInsight(aliases: ["lechlecha"], theme: "Avraham leaves home for an unknown land because he is told to go.", life: "Growth starts when you step out of your comfort zone, even before you see the whole road."),
        ParshaInsight(aliases: ["vayera"], theme: "Avraham welcomes guests in the heat, argues for Sodom, and faces the Akeidah.", life: "Make kindness to strangers an instinct. Do it first, then think."),
        ParshaInsight(aliases: ["chayeisarah", "chayeisara", "chayesarah"], theme: "Sarah passes away, Avraham buys a burial place, and Rivka becomes Yitzchak's wife.", life: "Honour the people you love while they are here, and judge people by their acts of kindness."),
        ParshaInsight(aliases: ["toldot", "toldos"], theme: "Yaakov and Eisav grow up very different, and the blessings go to Yaakov.", life: "Everyone has their own path. Stop comparing yourself with a sibling or a friend."),
        ParshaInsight(aliases: ["vayetzei", "vayeitzei", "vayetze"], theme: "Yaakov dreams of a ladder to heaven and builds a family while working for Lavan.", life: "You are never as alone as it feels. Make the place where you are into a place that matters."),
        ParshaInsight(aliases: ["vayishlach"], theme: "Yaakov prepares to meet Eisav, wrestles through the night and is renamed Yisrael.", life: "Prepare, pray, then act. Some struggles leave a limp but change who you are."),
        ParshaInsight(aliases: ["vayeshev"], theme: "Yosef's dreams make his brothers jealous and they sell him, and he ends up in prison.", life: "Jealousy tears families apart. When you hit a low point, hold on to hope and stay useful."),
        ParshaInsight(aliases: ["miketz", "mikeitz"], theme: "Yosef goes from prison to ruler of Egypt after interpreting Pharaoh's dreams.", life: "Things can turn around in a day. Stay patient and be ready for your moment."),
        ParshaInsight(aliases: ["vayigash"], theme: "Yehuda steps forward and Yosef finally tells his brothers who he is.", life: "Repair is possible even after years of hurt. Be the one who makes the first move."),
        ParshaInsight(aliases: ["vayechi"], theme: "Yaakov blesses his children and grandchildren and Yosef reassures his brothers.", life: "You will be remembered for how you blessed others. Say the kind words now."),
        ParshaInsight(aliases: ["shemot", "shemos"], theme: "The Jewish people are enslaved, Moshe is born, and he meets God at the burning bush.", life: "Leaders often feel unready. You can start before you feel ready."),
        ParshaInsight(aliases: ["vaera"], theme: "God promises redemption and the first plagues begin, but Pharaoh will not listen.", life: "Real change is slow. Keep going when you do not see results straight away."),
        ParshaInsight(aliases: ["bo"], theme: "The last plagues, the Exodus, and the first mitzvah to a free people: to mark time.", life: "Freedom starts with owning your time. Make each day count."),
        ParshaInsight(aliases: ["beshalach", "beshalah"], theme: "The sea splits, the people sing, and manna falls each day.", life: "Be grateful and take one day at a time. Trust is built in small steps."),
        ParshaInsight(aliases: ["yitro", "yisro"], theme: "Yitro advises Moshe how to share the load, then the Ten Commandments are given.", life: "Accept good advice and delegate. Values give your life a structure to build on."),
        ParshaInsight(aliases: ["mishpatim"], theme: "Laws of fairness between people: workers, loans, damages, and care for the vulnerable.", life: "Faith is not only ritual. It is how you treat people when nobody is watching."),
        ParshaInsight(aliases: ["terumah"], theme: "Everyone is asked to give from the heart to build the Mishkan.", life: "Everyone has something to give. What you offer willingly matters more than how big it is."),
        ParshaInsight(aliases: ["tetzaveh", "tetzave"], theme: "Oil for the Menorah and the special garments of the Kohanim.", life: "How you show up matters. Prepare for what is important."),
        ParshaInsight(aliases: ["kitisa", "kisisa"], theme: "The Golden Calf, Moshe pleads, and God teaches the thirteen attributes of mercy.", life: "Everyone fails sometimes. The door to a fresh start is always open."),
        ParshaInsight(aliases: ["vayakhel"], theme: "Shabbat is commanded and then the Mishkan is built.", life: "Rest and creating belong together. Take one day off a week, properly."),
        ParshaInsight(aliases: ["pekudei"], theme: "A full accounting of everything donated to the Mishkan.", life: "Be open and honest about money and responsibility."),
        ParshaInsight(aliases: ["vayikra"], theme: "The offerings: how a person draws close to God by giving something of themselves.", life: "Closeness needs giving. Start with something small and real."),
        ParshaInsight(aliases: ["tzav"], theme: "The duties of the Kohanim and the fire on the altar that must never go out.", life: "Keep your spark alive each day, even when it feels like routine."),
        ParshaInsight(aliases: ["shmini", "shemini"], theme: "The Mishkan is dedicated with joy, a tragedy follows, and the laws of kosher animals are given.", life: "Joy and awe go together. Choose what you take in, with food and with words."),
        ParshaInsight(aliases: ["tazria"], theme: "Childbirth, and the laws of tzaraat, a skin sign linked to harmful speech.", life: "Words can wound. Pause before speaking about other people."),
        ParshaInsight(aliases: ["metzora"], theme: "How a person is purified and welcomed back after tzaraat.", life: "Healing takes time and community. Welcome people back."),
        ParshaInsight(aliases: ["achreimot", "acharemot", "achareimot", "acharimot"], theme: "The Yom Kippur service of the Kohen Gadol and laws of living with integrity.", life: "A reset is possible. Start again with a clear intention."),
        ParshaInsight(aliases: ["kedoshim"], theme: "Be holy: honest business, respect for elders, care for the poor, love your neighbour as yourself.", life: "Holiness is built in ordinary life: how you do business and treat people."),
        ParshaInsight(aliases: ["emor"], theme: "Rules for the Kohanim and the cycle of Shabbat and the festivals.", life: "Holidays give the year its rhythm. Put the dates in your diary."),
        ParshaInsight(aliases: ["behar"], theme: "Shemitah and Yovel: the land rests, debts are released, and nobody is owned.", life: "Rest is part of success. You are not the owner of everything, so be generous."),
        ParshaInsight(aliases: ["bechukotai", "bechukosai"], theme: "Blessings for following the path and warnings if it is abandoned.", life: "Small steady efforts add up. Choices have results."),
        ParshaInsight(aliases: ["bamidbar"], theme: "The people are counted and the camp is arranged around the Mishkan.", life: "Everyone counts and everyone has a place."),
        ParshaInsight(aliases: ["nasso", "naso"], theme: "Duties of the Levi families, the Nazir, and the priestly blessing.", life: "You can bless others with peace. A kind word is free."),
        ParshaInsight(aliases: ["behaalotcha", "behaaloscha", "behaalotecha"], theme: "Lighting the Menorah, the second Pesach, and the people's complaints.", life: "Help others shine, and be careful of complaining all the time."),
        ParshaInsight(aliases: ["shlach", "shelach", "shlachlecha"], theme: "Twelve scouts go to Israel and ten come back with a fearful report.", life: "Your mindset shapes your result. Look for possibilities, not only obstacles."),
        ParshaInsight(aliases: ["korach"], theme: "Korach challenges Moshe's leadership and the challenge ends badly.", life: "Disagreement is healthy when it is not about ego. Humility is a strength."),
        ParshaInsight(aliases: ["chukat", "chukas"], theme: "The red heifer, the death of Miriam, and Moshe hitting the rock.", life: "Not everything has an explanation. Manage anger before it manages you."),
        ParshaInsight(aliases: ["balak"], theme: "A king hires Bilaam to curse the Jews, but only blessings come out.", life: "Words can curse or bless. Choose to be a blessing."),
        ParshaInsight(aliases: ["pinchas", "pinchos"], theme: "Pinchas takes action, the daughters of Tzelofchad ask for a share, Yehoshua is appointed.", life: "Speak up for what is right, and think about who will carry on after you."),
        ParshaInsight(aliases: ["matot", "matos"], theme: "The laws of vows and the settlement east of the Jordan.", life: "Keep your word. People trust the ones who do what they say."),
        ParshaInsight(aliases: ["masei"], theme: "A list of every stop on the way from Egypt, and the cities of refuge.", life: "Life is a long journey with many stops. Every stage shaped you."),
        ParshaInsight(aliases: ["devarim"], theme: "Moshe begins his farewell speeches, looking back before they enter the land.", life: "Look back honestly, learn from it, then move forward."),
        ParshaInsight(aliases: ["vaetchanan", "vaeschanan"], theme: "Moshe asks to enter the land, the Ten Commandments again, and the Shema.", life: "Teach what you love to the next generation. Keep praying, even if the answer is no."),
        ParshaInsight(aliases: ["eikev", "ekev"], theme: "Reasons to trust in God, and the command to bless after eating.", life: "Say thank you after you are full, not only before you eat."),
        ParshaInsight(aliases: ["reeh", "reei"], theme: "A blessing and a curse are set before you, and tzedakah is commanded.", life: "Open your hand to people in need. Giving makes you richer."),
        ParshaInsight(aliases: ["shoftim"], theme: "Judges and fair courts, and rules for kings and war.", life: "Justice and honesty come first. Pursue what is fair."),
        ParshaInsight(aliases: ["kiteitzei", "kiteitze", "kitetzei", "kitetze"], theme: "Many mitzvot: lost property, kindness to animals, fair wages, and remembering Amalek.", life: "If you find something that is not yours, return it. Care about the details of fairness."),
        ParshaInsight(aliases: ["kitavo", "kisavo"], theme: "The first fruits and the blessings and warnings for the people.", life: "Notice what you have and be happy with it."),
        ParshaInsight(aliases: ["nitzavim"], theme: "The whole people stand together and the Torah is not far away, it is in your mouth and heart.", life: "Coming back is closer than you think. You are already standing at the door."),
        ParshaInsight(aliases: ["vayeilech", "vayelech"], theme: "Moshe hands over to Yehoshua and the command to write a Torah.", life: "Be strong in transitions. Teach and pass it on."),
        ParshaInsight(aliases: ["haazinu"], theme: "Moshe's poem to the heavens and the earth, retelling the people's story.", life: "Listen and remember. Looking back helps you choose where to go."),
        ParshaInsight(aliases: ["vezotheberakhah", "vezotabracha", "vzothaberachah", "vezothaberachah", "vezotheberachah"], theme: "Moshe blesses every tribe and the Torah ends with his passing.", life: "Finish well and bless people before you go. And every end is a beginning."),
    ]
}

struct ParshaScreen: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let name = model.window?.parasha ?? ""
        let hits = ParshaBank.find(name)
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                ScreenTitle(eyebrow: "This week", title: name.isEmpty ? "Parsha" : "Parashat " + name, inset: false)
                    .padding(.top, 6)
                if let he = model.window?.parashaHebrew {
                    Text(he).font(.system(size: 34, weight: .bold, design: .serif)).foregroundStyle(Theme.navy)
                }
                if hits.isEmpty {
                    Text("Open Ner on a day when Shabbat times have loaded to see this week's parsha.")
                        .foregroundStyle(Theme.navy.opacity(0.7))
                }
                ForEach(Array(hits.enumerated()), id: \.offset) { _, p in
                    VStack(alignment: .leading, spacing: 8) {
                        Label("The story · הסיפור", systemImage: "book.fill")
                            .font(.caption.weight(.semibold)).foregroundStyle(Theme.gold)
                        Text(p.aliases.compactMap { ParshaStories.table[ParshaBank.norm($0)] }.first ?? p.theme).font(.body).lineSpacing(3).foregroundStyle(Theme.navy)
                    }
                    .cardStyle()
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Take it into your week", systemImage: "sparkles")
                            .font(.caption.weight(.semibold)).foregroundStyle(Theme.onDark)
                        Text(p.life).font(Theme.serif(20, weight: .semibold)).foregroundStyle(.white)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.ink, in: RoundedRectangle(cornerRadius: 24))
                }
                Text("A short summary only. For the full text, see the Learn tab.")
                    .font(.caption2).foregroundStyle(Theme.navy.opacity(0.6))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Home links

struct PlanLinks: View {
    var body: some View {
        VStack(spacing: 12) {
            NavigationLink { ParshaScreen() } label: { card("book.pages.fill", "This week's parsha", "What it is about and how to use it") }
            NavigationLink { CalendarHub() } label: { card("calendar", "Chagim and Yom Tov", "Work-free days for your location") }
        }
        .buttonStyle(.plain)
    }

    private func card(_ icon: String, _ title: String, _ sub: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title3).foregroundStyle(Theme.gold).frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(Theme.navy)
                Text(sub).font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.4))
        }
        .cardStyle()
    }
}
