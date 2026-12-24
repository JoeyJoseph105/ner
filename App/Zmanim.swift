import SwiftUI

private struct ZResp: Decodable { let times: [String: String] }

enum ZmanimAPI {
    static func stamp(_ s: String, tzid: String) -> Date? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: tzid)
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return f.date(from: String(s.prefix(19)))
    }

    static func ymd(_ d: Date, tzid: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: tzid)
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    static func day(_ d: Date, location: UserLocation) async -> [String: Date] {
        var c = URLComponents(string: "https://www.hebcal.com/zmanim")
        c?.queryItems = [
            URLQueryItem(name: "cfg", value: "json"),
            URLQueryItem(name: "latitude", value: String(location.latitude)),
            URLQueryItem(name: "longitude", value: String(location.longitude)),
            URLQueryItem(name: "tzid", value: location.tzid),
            URLQueryItem(name: "date", value: ymd(d, tzid: location.tzid)),
        ]
        guard let url = c?.url,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let r = try? JSONDecoder().decode(ZResp.self, from: data) else { return [:] }
        var out: [String: Date] = [:]
        for (k, v) in r.times {
            if let t = stamp(v, tzid: location.tzid) { out[k] = t }
        }
        return out
    }

    struct Shabbos { let title: String; let when: Date; let candles: Bool }

    static func shabbat(profile: ObservanceProfile, location: UserLocation, year: Int, month: Int) async -> [Shabbos] {
        var c = URLComponents(string: "https://www.hebcal.com/hebcal")
        var q: [URLQueryItem] = [
            URLQueryItem(name: "v", value: "1"),
            URLQueryItem(name: "cfg", value: "json"),
            URLQueryItem(name: "c", value: "on"),
            URLQueryItem(name: "geo", value: "pos"),
            URLQueryItem(name: "latitude", value: String(location.latitude)),
            URLQueryItem(name: "longitude", value: String(location.longitude)),
            URLQueryItem(name: "tzid", value: location.tzid),
            URLQueryItem(name: "b", value: String(profile.candleMinutesBeforeSunset)),
            URLQueryItem(name: "year", value: String(year)),
            URLQueryItem(name: "month", value: String(month)),
            URLQueryItem(name: "ss", value: "off"),
            URLQueryItem(name: "mf", value: "off"),
            URLQueryItem(name: "maj", value: "off"),
            URLQueryItem(name: "min", value: "off"),
            URLQueryItem(name: "nx", value: "off"),
            URLQueryItem(name: "mod", value: "off"),
            URLQueryItem(name: "lg", value: "s"),
        ]
        switch profile.havdalah {
        case .tzeit: q.append(URLQueryItem(name: "M", value: "on"))
        case .minutesAfterSunset(let m): q.append(URLQueryItem(name: "m", value: String(m)))
        }
        c?.queryItems = q
        guard let url = c?.url,
              let (data, _) = try? await URLSession.shared.data(from: url),
              let r = try? JSONDecoder().decode(HebcalClient.Response.self, from: data) else { return [] }
        var out: [Shabbos] = []
        for i in r.items where i.category == "candles" || i.category == "havdalah" {
            guard let t = stamp(i.date, tzid: location.tzid) else { continue }
            let candles = i.category == "candles"
            let name = candles ? "Candle lighting · הדלקת נרות" : "Havdalah · הבדלה"
            let clock = i.title.components(separatedBy: ": ").last ?? ""
            out.append(Shabbos(title: name + " " + clock, when: t, candles: candles))
        }
        return out
    }
}

enum ICS {
    static func utc(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        return f.string(from: d)
    }

    static func esc(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: ",", with: "\\,")
            .replacingOccurrences(of: ";", with: "\\;")
    }

    static func event(uid: String, title: String, start: Date, minutes: Int, alarm: Int?) -> [String] {
        var l = [
            "BEGIN:VEVENT",
            "UID:" + uid + "@ner",
            "DTSTAMP:" + utc(Date()),
            "DTSTART:" + utc(start),
            "DTEND:" + utc(start.addingTimeInterval(Double(minutes) * 60)),
            "SUMMARY:" + esc(title),
        ]
        if let a = alarm {
            l += ["BEGIN:VALARM", "ACTION:DISPLAY", "DESCRIPTION:" + esc(title), "TRIGGER:-PT" + String(a) + "M", "END:VALARM"]
        }
        l.append("END:VEVENT")
        return l
    }

    static func file(_ events: [[String]], name: String) -> URL? {
        let all = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Ner//EN", "CALSCALE:GREGORIAN"] + events.flatMap { $0 } + ["END:VCALENDAR"]
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try all.joined(separator: "\r\n").write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch { return nil }
    }
}

struct ZmanimCard: View {
    @EnvironmentObject var model: AppModel
    var day: Date = Date()
    @AppStorage("zmanimOpinion") private var opinion = 0
    @State private var t: [String: Date] = [:]

    private var tz: String { model.location?.tzid ?? TimeZone.current.identifier }

    private func clock(_ k: String) -> String {
        guard let d = t[k] else { return "—" }
        let f = DateFormatter()
        f.timeZone = TimeZone(identifier: tz)
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }

    private var loadKey: String {
        ZmanimAPI.ymd(day, tzid: tz) + String(model.location?.latitude ?? 0) + String(model.location?.longitude ?? 0)
    }

    private func row(_ en: String, _ he: String, _ key: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(en).font(.subheadline).foregroundStyle(Theme.navy)
                Text(he).font(.system(size: 13, design: .serif)).foregroundStyle(Theme.navy.opacity(0.65))
            }
            Spacer()
            Text(clock(key)).font(.system(size: 18, weight: .semibold, design: .rounded)).foregroundStyle(Theme.navy)
        }
    }

    private func group(_ title: String, _ icon: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon).font(.caption.weight(.bold)).foregroundStyle(Theme.gold)
            content()
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Prayer times · זמני תפילה").font(.headline).foregroundStyle(Theme.navy)
                Spacer()
                Picker("Method", selection: $opinion) {
                    Text("GRA").tag(0)
                    Text("MGA").tag(1)
                }
                .pickerStyle(.segmented)
                .frame(width: 110)
            }
            Text(day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                .font(.footnote).foregroundStyle(Theme.navy.opacity(0.65))

            group("Shacharit · שחרית", "sunrise.fill") {
                row("Earliest tallit and tefillin", "משיכיר", "misheyakir")
                row("Sunrise", "הנץ החמה", "sunrise")
                row("Latest Shema", "סוף זמן קריאת שמע", opinion == 0 ? "sofZmanShma" : "sofZmanShmaMGA")
                row("Latest Shacharit", "סוף זמן תפילה", opinion == 0 ? "sofZmanTfilla" : "sofZmanTfillaMGA")
            }
            Divider()
            group("Mincha · מנחה", "sun.max.fill") {
                row("Midday", "חצות היום", "chatzot")
                row("Mincha from", "מנחה גדולה", "minchaGedola")
                row("Sunset (Mincha ends)", "שקיעה", "sunset")
            }
            Divider()
            group("Maariv · מעריב", "moon.stars.fill") {
                row("Nightfall, Shema of the evening", "צאת הכוכבים", "tzeit7083deg")
            }
            Text("Times from Hebcal for your location. Many people follow the GRA; MGA gives earlier Shema and Shacharit limits. Ask your rabbi what you follow.")
                .font(.caption2).foregroundStyle(Theme.navy.opacity(0.6))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
        .task(id: loadKey) {
            if let loc = model.location { t = await ZmanimAPI.day(day, location: loc) }
        }
    }
}

struct ZmanimExportCard: View {
    @EnvironmentObject var model: AppModel
    @State private var days = 14
    @State private var shema = true
    @State private var mincha = true
    @State private var maariv = true
    @State private var shabbat = true
    @State private var working = false
    @State private var fileURL: URL?
    @State private var note = ""

    private func build() async {
        guard let loc = model.location else {
            note = "Set your location first."
            return
        }
        working = true
        fileURL = nil
        note = ""
        var events: [[String]] = []
        let cal = Calendar.current
        for i in 0..<days {
            guard let d = cal.date(byAdding: .day, value: i, to: Date()) else { continue }
            let z = await ZmanimAPI.day(d, location: loc)
            let tag = ZmanimAPI.ymd(d, tzid: loc.tzid)
            if shema, let s = z["sofZmanShma"] {
                events.append(ICS.event(uid: "shema" + tag, title: "Latest Shema · סוף זמן קריאת שמע", start: s, minutes: 15, alarm: 20))
            }
            if mincha, let m = z["minchaGedola"], let sun = z["sunset"] {
                events.append(ICS.event(uid: "mincha" + tag, title: "Mincha opens · מנחה", start: m, minutes: 15, alarm: nil))
                events.append(ICS.event(uid: "sunset" + tag, title: "Sunset, last Mincha · שקיעה", start: sun, minutes: 15, alarm: 25))
            }
            if maariv, let n = z["tzeit7083deg"] {
                events.append(ICS.event(uid: "maariv" + tag, title: "Nightfall, Maariv · מעריב", start: n, minutes: 15, alarm: nil))
            }
        }
        if shabbat {
            for add in 0...3 {
                guard let d = cal.date(byAdding: .month, value: add, to: Date()) else { continue }
                let y = cal.component(.year, from: d)
                let m = cal.component(.month, from: d)
                let list = await ZmanimAPI.shabbat(profile: model.profile, location: loc, year: y, month: m)
                for s in list where s.when > Date().addingTimeInterval(-86400) {
                    events.append(ICS.event(uid: (s.candles ? "candles" : "havdalah") + ICS.utc(s.when), title: s.title, start: s.when, minutes: 30, alarm: s.candles ? 30 : nil))
                }
            }
        }
        if events.isEmpty {
            note = "Nothing to export. Check your connection and location."
        } else {
            fileURL = ICS.file(events, name: "Ner-prayer-times.ics")
            note = String(events.count) + " events ready."
        }
        working = false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Export times to your calendar · ייצוא ליומן", systemImage: "square.and.arrow.up")
                .font(.headline).foregroundStyle(Theme.navy)
            Text("Adds timed events with reminders to Apple, Google or any calendar app.")
                .font(.footnote).foregroundStyle(Theme.navy.opacity(0.65))
            Picker("Days", selection: $days) {
                Text("7 days").tag(7)
                Text("14 days").tag(14)
                Text("30 days").tag(30)
            }
            .pickerStyle(.segmented)
            Toggle("Latest Shema · קריאת שמע", isOn: $shema).tint(Theme.gold)
            Toggle("Mincha and sunset · מנחה", isOn: $mincha).tint(Theme.gold)
            Toggle("Maariv, nightfall · מעריב", isOn: $maariv).tint(Theme.gold)
            Toggle("Shabbat candles and Havdalah (3 months)", isOn: $shabbat).tint(Theme.gold)
            Button {
                Task { await build() }
            } label: {
                Text(working ? "Preparing…" : "Prepare calendar file")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.onLight)
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(Theme.gold, in: RoundedRectangle(cornerRadius: 14))
            }
            .disabled(working)
            if let u = fileURL {
                ShareLink(item: u) {
                    Label("Add to calendar or share", systemImage: "calendar.badge.plus")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.navy)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(Theme.cream, in: RoundedRectangle(cornerRadius: 14))
                }
            }
            if !note.isEmpty { Text(note).font(.caption).foregroundStyle(Theme.navy.opacity(0.65)) }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
    }
}
