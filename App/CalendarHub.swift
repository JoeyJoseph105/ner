import SwiftUI

private struct CalResponse: Codable { let items: [HolidayItem] }

@MainActor
final class CalStore: ObservableObject {
    @Published var items: [HolidayItem] = []
    @Published var loading = false

    func load(israel: Bool) async {
        let key = israel ? "calCacheIL" : "calCacheDiaspora"
        if let d = UserDefaults.standard.data(forKey: key),
           let c = try? JSONDecoder().decode([HolidayItem].self, from: d) {
            items = Self.keep(c)
        }
        loading = items.isEmpty
        let y = Calendar.current.component(.year, from: Date())
        let il = israel ? "on" : "off"
        var all: [HolidayItem] = []
        for yr in [y - 1, y, y + 1] {
            let s = "https://www.hebcal.com/hebcal?v=1&cfg=json&maj=on&min=on&mod=off&nx=off&mf=on&ss=off&s=off&i=" + il + "&year=" + String(yr) + "&month=x&lg=s"
            guard let url = URL(string: s) else { continue }
            if let (data, _) = try? await URLSession.shared.data(from: url),
               let r = try? JSONDecoder().decode(CalResponse.self, from: data) {
                all += r.items
            }
        }
        if !all.isEmpty {
            items = Self.keep(all)
            if let enc = try? JSONEncoder().encode(all) { UserDefaults.standard.set(enc, forKey: key) }
        }
        loading = false
    }

    static func keep(_ list: [HolidayItem]) -> [HolidayItem] {
        let k = list.filter { i in
            if i.day == nil { return false }
            if i.noWork || i.isErev || i.isFast || i.subcat == "major" { return true }
            return i.title.hasPrefix("Chanukah: 1 ") || i.title.hasPrefix("Purim")
        }
        return k.sorted { ($0.day ?? .distantFuture) < ($1.day ?? .distantFuture) }
    }

    func events(on day: Date) -> [HolidayItem] {
        let cal = Calendar.current
        return items.filter { cal.isDate($0.day ?? .distantPast, inSameDayAs: day) }
    }
}

struct CalendarHub: View {
    @EnvironmentObject var model: AppModel
    @StateObject private var store = CalStore()
    @State private var mode = 0
    @State private var anchor = Date()
    @State private var selected: Date? = Date()

    private var israel: Bool { model.location?.tzid == "Asia/Jerusalem" }

    private var cal: Calendar {
        var c = Calendar.current
        c.firstWeekday = 1
        return c
    }

    private func daysAway(_ d: Date?) -> Int {
        guard let d else { return 0 }
        let c = Calendar.current
        return c.dateComponents([.day], from: c.startOfDay(for: Date()), to: c.startOfDay(for: d)).day ?? 0
    }

    private var upcoming: [HolidayItem] {
        store.items.filter { daysAway($0.day) >= 0 }
    }

    private var nextNoWork: HolidayItem? { upcoming.first { $0.noWork } }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                ScreenTitle(eyebrow: israel ? "Israel schedule" : "Diaspora schedule", title: "Chagim and Yom Tov", he: "חגים ומועדים", inset: false)
                    .padding(.top, 6)

                if let n = nextNoWork { nextCard(n) }

                Picker("View", selection: $mode) {
                    Text("List · רשימה").tag(0)
                    Text("Month · חודש").tag(1)
                    Text("Week · שבוע").tag(2)
                }
                .pickerStyle(.segmented)

                addMenu

                ZmanimExportCard()

                if store.loading { ProgressView().frame(maxWidth: .infinity).padding(.top, 10) }

                if mode == 0 { listView } else if mode == 1 { monthView } else { weekView }

                Text("Dates from Hebcal.com (CC BY 4.0). A work-free day begins at candle lighting the evening before.")
                    .font(.caption2).foregroundStyle(Theme.navy.opacity(0.6)).padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .task { await store.load(israel: israel) }
    }

    private func nextCard(_ n: HolidayItem) -> some View {
        let d = daysAway(n.day)
        return VStack(alignment: .leading, spacing: 8) {
            Label("Next work-free day · היום הפטור הבא", systemImage: "briefcase.fill")
                .font(.caption.weight(.semibold)).foregroundStyle(Theme.onDark)
            Text(n.title).font(Theme.serif(26, weight: .bold)).foregroundStyle(.white)
            Text(d <= 0 ? "Today" : (d == 1 ? "Tomorrow" : "In " + String(d) + " days"))
                .font(.headline).foregroundStyle(.white.opacity(0.9))
            Text("Starts at candle lighting the evening before and ends at nightfall. Tell work early and sort shifts, food and travel in advance.")
                .font(.footnote).foregroundStyle(.white.opacity(0.75))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.ink, in: RoundedRectangle(cornerRadius: 24))
    }

    private var feedHTTPS: String {
        "https://www.hebcal.com/hebcal?v=1&cfg=ics&year=now&month=x&maj=on&mf=on&ss=off&nx=off&mod=off&s=off&c=off&i=" + (israel ? "on" : "off") + "&subscribe=1"
    }

    private func enc(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? s
    }

    private var addMenu: some View {
        let webcal = feedHTTPS.replacingOccurrences(of: "https://", with: "webcal://")
        return Menu {
            if let u = URL(string: webcal) { Link("Apple Calendar", destination: u) }
            if let u = URL(string: "https://calendar.google.com/calendar/r?cid=" + enc(webcal)) { Link("Google Calendar", destination: u) }
            if let u = URL(string: "https://outlook.live.com/calendar/0/addfromweb?name=Jewish%20holidays&url=" + enc(feedHTTPS)) { Link("Outlook / online calendar", destination: u) }
            if let u = URL(string: feedHTTPS) { ShareLink("Share calendar link", item: u) }
        } label: {
            Label("Add all to my calendar · הוסף ליומן", systemImage: "calendar.badge.plus")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.onLight)
                .padding(.horizontal, 16).padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(Theme.gold, in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private var listView: some View {
        let groups = grouped(upcoming)
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(groups, id: \.0) { g in
                Text(g.0.uppercased()).font(.caption.weight(.bold)).foregroundStyle(Theme.gold).padding(.top, 6)
                ForEach(g.1) { item in eventRow(item) }
            }
        }
    }

    private func grouped(_ list: [HolidayItem]) -> [(String, [HolidayItem])] {
        let f = DateFormatter()
        f.dateFormat = "LLLL yyyy"
        var out: [(String, [HolidayItem])] = []
        for i in list {
            guard let d = i.day else { continue }
            let k = f.string(from: d)
            if let last = out.last, last.0 == k { out[out.count - 1].1.append(i) } else { out.append((k, [i])) }
        }
        return out
    }

    private func badge(_ item: HolidayItem) -> (String, Color)? {
        if item.noWork { return ("No work", Theme.gold) }
        if item.isErev { return ("Prepare", Theme.amber) }
        if item.isFast { return ("Fast", Theme.dusk) }
        return nil
    }

    private func eventRow(_ item: HolidayItem) -> some View {
        NavigationLink { HolidayDetail(item: item, israel: israel) } label: {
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
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.4))
            }
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    private var monthView: some View {
        let first = cal.dateInterval(of: .month, for: anchor)?.start ?? anchor
        let count = cal.range(of: .day, in: .month, for: first)?.count ?? 30
        let lead = (cal.component(.weekday, from: first) - cal.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: lead)
        for i in 0..<count { cells.append(cal.date(byAdding: .day, value: i, to: first)) }
        let letters = ["S", "M", "T", "W", "T", "F", "S"]
        let hebLetters = ["א", "ב", "ג", "ד", "ה", "ו", "ש"]
        return VStack(spacing: 10) {
            HStack {
                Button { shift(.month, -1) } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text(first.formatted(.dateTime.month(.wide).year())).font(.headline)
                Spacer()
                Button { shift(.month, 1) } label: { Image(systemName: "chevron.right") }
            }
            .foregroundStyle(Theme.navy)

            HStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: 0) {
                        Text(letters[i]).font(.caption2.weight(.bold))
                        Text(hebLetters[i]).font(.caption2)
                    }
                    .foregroundStyle(i == 6 ? Theme.gold : Theme.navy.opacity(0.65))
                    .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(0..<cells.count, id: \.self) { i in
                    if let d = cells[i] { dayCell(d) } else { Color.clear.frame(height: 44) }
                }
            }

            if let s = selected {
                let ev = store.events(on: s)
                VStack(alignment: .leading, spacing: 8) {
                    Text(s.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.navy)
                    if ev.isEmpty {
                        Text("Nothing special. A normal working day, or Shabbat if it is a Saturday.")
                            .font(.footnote).foregroundStyle(Theme.navy.opacity(0.65))
                    }
                    ForEach(ev) { item in eventRow(item) }
                    ZmanimCard(day: s)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(14)
        .background(Theme.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 22))
    }

    private func dayCell(_ d: Date) -> some View {
        let ev = store.events(on: d)
        let off = ev.contains { $0.noWork }
        let other = ev.contains { !$0.noWork }
        let isToday = cal.isDateInToday(d)
        let isSel = selected.map { cal.isDate($0, inSameDayAs: d) } ?? false
        let shabbat = cal.component(.weekday, from: d) == 7
        return Button { selected = d } label: {
            VStack(spacing: 2) {
                Text(d.formatted(.dateTime.day()))
                    .font(.system(size: 16, weight: off || isToday ? .bold : .regular, design: .rounded))
                    .foregroundStyle(off ? Color.white : (shabbat ? Theme.gold : Theme.navy))
                Circle().fill(other && !off ? Theme.amber : Color.clear).frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(off ? Theme.gold : Color.clear, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(isSel ? Theme.navy : (isToday ? Theme.gold : Color.clear), lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    private var weekView: some View {
        let start = cal.dateInterval(of: .weekOfYear, for: anchor)?.start ?? anchor
        let days: [Date] = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
        return VStack(spacing: 10) {
            HStack {
                Button { shift(.weekOfYear, -1) } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text(start.formatted(.dateTime.day().month(.abbreviated)) + " – " + (days.last ?? start).formatted(.dateTime.day().month(.abbreviated)))
                    .font(.headline)
                Spacer()
                Button { shift(.weekOfYear, 1) } label: { Image(systemName: "chevron.right") }
            }
            .foregroundStyle(Theme.navy)

            ForEach(days, id: \.self) { d in
                let ev = store.events(on: d)
                let shabbat = cal.component(.weekday, from: d) == 7
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(d.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(cal.isDateInToday(d) ? Theme.gold : Theme.navy)
                        Spacer()
                        if shabbat { Text("שבת").font(.system(size: 15, weight: .bold, design: .serif)).foregroundStyle(Theme.gold) }
                    }
                    if ev.isEmpty {
                        Text("—").foregroundStyle(Theme.navy.opacity(0.4))
                    }
                    ForEach(ev) { item in eventRow(item) }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private func shift(_ comp: Calendar.Component, _ n: Int) {
        anchor = cal.date(byAdding: comp, value: n, to: anchor) ?? anchor
        selected = nil
    }
}

struct HolidayDetail: View {
    let item: HolidayItem
    let israel: Bool

    private var story: HolidayStory? { HolidayStories.find(item.title) }

    private func ymd(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: d)
    }

    private var googleURL: URL? {
        guard let d = item.day, let next = Calendar.current.date(byAdding: .day, value: 1, to: d) else { return nil }
        var c = URLComponents(string: "https://calendar.google.com/calendar/render")
        c?.queryItems = [
            URLQueryItem(name: "action", value: "TEMPLATE"),
            URLQueryItem(name: "text", value: item.title),
            URLQueryItem(name: "dates", value: ymd(d) + "/" + ymd(next)),
            URLQueryItem(name: "details", value: item.noWork ? "Work-free day. Starts at candle lighting the evening before." : "Jewish calendar"),
        ]
        return c?.url
    }

    private var icsFile: URL? {
        guard let d = item.day, let next = Calendar.current.date(byAdding: .day, value: 1, to: d) else { return nil }
        let title = item.title.replacingOccurrences(of: ",", with: " ")
        let lines = [
            "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Ner//EN", "BEGIN:VEVENT",
            "UID:" + ymd(d) + "-" + ParshaBank.norm(item.title) + "@ner",
            "DTSTAMP:" + ymd(Date()) + "T000000Z",
            "DTSTART;VALUE=DATE:" + ymd(d),
            "DTEND;VALUE=DATE:" + ymd(next),
            "SUMMARY:" + title,
            "END:VEVENT", "END:VCALENDAR",
        ]
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(ParshaBank.norm(item.title) + ".ics")
        do {
            try lines.joined(separator: "\r\n").write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch { return nil }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.day.map { $0.formatted(.dateTime.weekday(.wide).day().month(.wide).year()) } ?? "")
                        .font(.caption.weight(.semibold)).foregroundStyle(Theme.gold)
                    Text(item.title).font(Theme.serif(32, weight: .bold)).foregroundStyle(Theme.navy)
                    Text(story?.he ?? item.hebrew ?? "")
                        .font(.system(size: 26, weight: .bold, design: .serif)).foregroundStyle(Theme.navy)
                }
                .padding(.top, 6)

                if item.noWork {
                    Label("No work · יום טוב", systemImage: "briefcase.fill")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(Theme.gold, in: Capsule())
                }

                if let s = story {
                    section("The story · הסיפור", "book.fill", s.story, dark: false)
                    section("What we can learn · מה אפשר ללמוד", "sparkles", s.learn, dark: true)
                    section("How to prepare · הכנות", "checklist", s.prepare, dark: false)
                } else {
                    section("About", "book.fill", "A day in the Jewish calendar. Dates and details are from Hebcal.", dark: false)
                }

                if let g = googleURL { Link(destination: g) { actionLabel("Add to Google Calendar", "calendar.badge.plus") } }
                if let f = icsFile { ShareLink(item: f) { actionLabel("Add to Apple Calendar or share", "square.and.arrow.up") } }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }

    private func actionLabel(_ t: String, _ icon: String) -> some View {
        Label(t, systemImage: icon)
            .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.navy)
            .padding(14).frame(maxWidth: .infinity)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private func section(_ title: String, _ icon: String, _ text: String, dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon).font(.caption.weight(.semibold)).foregroundStyle(dark ? Theme.onDark : Theme.gold)
            Text(text).font(dark ? Theme.serif(19, weight: .semibold) : .body).foregroundStyle(dark ? Color.white : Theme.navy)
                .lineSpacing(3)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(dark ? Theme.ink : Theme.card, in: RoundedRectangle(cornerRadius: 22))
    }
}
