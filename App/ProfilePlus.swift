import SwiftUI
import PhotosUI
import WidgetKit

// MARK: - Activity log

enum ActivityLog {
    struct Entry: Codable, Identifiable {
        var id = UUID()
        let date: Date
        let title: String
        let kind: String
        let seconds: Int
    }

    private static var started: [String: Date] = [:]
    private static let key = "activityLog"

    static func kind(of title: String) -> String {
        let t = title.lowercased()
        if t.hasPrefix("psalm") { return "Tehillim" }
        let learn = ["parashat", "haftarah", "daf yomi", "daily mishnah", "daily rambam", "halakhah", "tanakh", "tanya"]
        if learn.contains(where: { t.contains($0) }) { return "Learning" }
        return "Davening"
    }

    static var all: [Entry] {
        guard let d = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([Entry].self, from: d) else { return [] }
        return list
    }

    static func begin(_ title: String) { started[title] = Date() }

    static func end(_ title: String) {
        guard let s = started.removeValue(forKey: title) else { return }
        let sec = min(Int(Date().timeIntervalSince(s)), 3600)
        guard sec >= 10 else { return }
        var list = all
        list.append(Entry(date: Date(), title: title, kind: kind(of: title), seconds: sec))
        if list.count > 600 { list.removeFirst(list.count - 600) }
        if let d = try? JSONEncoder().encode(list) { UserDefaults.standard.set(d, forKey: key) }
    }
}

// MARK: - Avatar

enum AvatarStore {
    static var url: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("avatar.jpg")
    }

    static func load() -> UIImage? {
        guard let d = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: d)
    }

    static func save(_ data: Data) -> Bool {
        guard let img = UIImage(data: data) else { return false }
        let side: CGFloat = 512
        let scale = min(side / img.size.width, side / img.size.height, 1)
        let size = CGSize(width: img.size.width * scale, height: img.size.height * scale)
        let out = UIGraphicsImageRenderer(size: size).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        guard let jpg = out.jpegData(compressionQuality: 0.85) else { return false }
        return (try? jpg.write(to: url)) != nil
    }

    static func remove() { try? FileManager.default.removeItem(at: url) }

    static var since: Date {
        if let d = UserDefaults.standard.object(forKey: "installDate") as? Date { return d }
        let n = Date()
        UserDefaults.standard.set(n, forKey: "installDate")
        return n
    }
}

struct AvatarView: View {
    var size: CGFloat = 96
    @AppStorage("avatarVersion") private var version = 0
    @AppStorage("userName") private var name = ""

    var body: some View {
        Group {
            if version >= 0, let img = AvatarStore.load() {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(colors: [Theme.gold, Theme.amber], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Text(String(name.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased())
                        .font(.system(size: size * 0.42, weight: .bold, design: .serif)).foregroundStyle(.white)
                    if name.trimmingCharacters(in: .whitespaces).isEmpty {
                        Image(systemName: "person.fill").font(.system(size: size * 0.42)).foregroundStyle(.white)
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Theme.gold.opacity(0.5), lineWidth: 2))
    }
}

struct ProfileAvatarHeader: View {
    @AppStorage("userName") private var name = ""

    var body: some View {
        VStack(spacing: 10) {
            AvatarView(size: 104)
            Text(name.isEmpty ? "Your name" : name)
                .font(Theme.serif(26, weight: .bold)).foregroundStyle(Theme.navy)
            Text("Since " + AvatarStore.since.formatted(.dateTime.month(.wide).year()))
                .font(.footnote).foregroundStyle(Theme.navy.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }
}

// MARK: - Shared row style

private struct PlusRow: View {
    let icon: String
    let tint: Color
    let title: String
    var destructive = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundStyle(tint)
                .frame(width: 40, height: 40).background(tint.opacity(0.14), in: Circle())
            Text(title).font(.headline).foregroundStyle(destructive ? Color.red.opacity(0.85) : Theme.navy)
            Spacer()
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Theme.navy.opacity(0.35))
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
    }
}

private struct PlusGroup<Content: View>: View {
    let title: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title { Text(title.uppercased()).font(.caption.weight(.bold)).foregroundStyle(Theme.navy.opacity(0.5)).padding(.leading, 6).padding(.top, 8) }
            content
        }
    }
}

struct ProfileExtras: View {
    var body: some View {
        VStack(spacing: 10) {
            NavigationLink { EditProfileScreen() } label: { PlusRow(icon: "pencil", tint: .blue, title: "Edit profile · עריכת פרופיל") }
            NavigationLink { ProgressInsightsScreen() } label: { PlusRow(icon: "chart.line.uptrend.xyaxis", tint: .orange, title: "More insights · התקדמות") }
            NavigationLink { SettingsScreen() } label: { PlusRow(icon: "gearshape.fill", tint: .gray, title: "Settings · הגדרות") }
            NavigationLink { ExportTimesScreen() } label: { PlusRow(icon: "calendar.badge.plus", tint: Theme.gold, title: "Export times to calendar · ייצוא ליומן") }
            ShareLink(item: URL(string: "https://joeyjoseph105.github.io/ner/")!) { PlusRow(icon: "heart.fill", tint: .red, title: "Share Ner") }
            NavigationLink { FeedbackScreen(kind: .feature) } label: { PlusRow(icon: "lightbulb.fill", tint: .yellow, title: "Feature request / feedback") }

            PlusGroup(title: "Support") {
                NavigationLink { FeedbackScreen(kind: .contact) } label: { PlusRow(icon: "envelope", tint: Theme.navy, title: "Contact us") }
                NavigationLink { FeedbackScreen(kind: .issue) } label: { PlusRow(icon: "exclamationmark.bubble", tint: Theme.navy, title: "Report an issue") }
            }
            PlusGroup(title: "Legal") {
                NavigationLink { LegalScreen(kind: .privacy) } label: { PlusRow(icon: "doc.text", tint: Theme.navy, title: "Privacy policy") }
                NavigationLink { LegalScreen(kind: .terms) } label: { PlusRow(icon: "doc.text", tint: Theme.navy, title: "Terms of service") }
                NavigationLink { DeleteDataScreen() } label: { PlusRow(icon: "trash", tint: .red, title: "Delete account / reset data", destructive: true) }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Edit profile

struct EditProfileScreen: View {
    @EnvironmentObject var model: AppModel
    @AppStorage("userName") private var name = ""
    @AppStorage("gender") private var gender = "none"
    @AppStorage("avatarVersion") private var version = 0
    @AppStorage("userEmail") private var email = ""
    @State private var item: PhotosPickerItem?

    private let genders: [(String, String)] = [("man", "Man · גבר"), ("woman", "Woman · אישה"), ("other", "Non-binary / another identity"), ("none", "Prefer not to say")]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                PhotosPicker(selection: $item, matching: .images) {
                    ZStack(alignment: .bottomTrailing) {
                        AvatarView(size: 120)
                        Image(systemName: "pencil").font(.footnote.weight(.bold)).foregroundStyle(.white)
                            .frame(width: 34, height: 34).background(Theme.gold, in: Circle())
                    }
                }
                .frame(maxWidth: .infinity)
                if AvatarStore.load() != nil {
                    Button("Remove photo") { AvatarStore.remove(); version += 1 }
                        .font(.footnote).foregroundStyle(Theme.navy.opacity(0.6)).frame(maxWidth: .infinity)
                }

                label("Name · שם")
                TextField("Your name", text: $name)
                    .padding(16).background(Theme.card, in: RoundedRectangle(cornerRadius: 18)).foregroundStyle(Theme.navy)

                label("Email (optional)")
                TextField("name@example.com", text: $email)
                    .keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
                    .padding(16).background(Theme.card, in: RoundedRectangle(cornerRadius: 18)).foregroundStyle(Theme.navy)
                Text("Kept only on this phone.").font(.footnote).foregroundStyle(Theme.navy.opacity(0.6))

                label("Gender")
                Text("Only used on this phone, to address you correctly in Hebrew.")
                    .font(.footnote).foregroundStyle(Theme.navy.opacity(0.6))
                ForEach(genders, id: \.0) { g in
                    Button { gender = g.0 } label: {
                        HStack {
                            Text(g.1).foregroundStyle(Theme.navy)
                            Spacer()
                            Image(systemName: gender == g.0 ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(gender == g.0 ? Theme.gold : Theme.navy.opacity(0.3))
                        }
                        .padding(16)
                        .background(gender == g.0 ? Theme.gold.opacity(0.16) : Theme.card, in: RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(gender == g.0 ? Theme.gold : Color.clear, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                label("Location · מיקום")
                HStack {
                    Image(systemName: "location.fill").foregroundStyle(Theme.gold)
                    VStack(alignment: .leading) {
                        Text(model.location?.name ?? "Not set").foregroundStyle(Theme.navy)
                        Text(model.location?.tzid ?? "Change it in Settings").font(.caption).foregroundStyle(Theme.navy.opacity(0.55))
                    }
                    Spacer()
                }
                .padding(16).background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
            }
            .padding(.horizontal, 20).padding(.bottom, 30).padding(.top, 8)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle("Edit profile")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: item) {
            guard let item, let data = try? await item.loadTransferable(type: Data.self) else { return }
            if AvatarStore.save(data) { version += 1 }
        }
    }

    private func label(_ t: String) -> some View {
        Text(t.uppercased()).font(.caption.weight(.bold)).foregroundStyle(Theme.navy.opacity(0.5)).padding(.top, 6)
    }
}

// MARK: - Insights

struct ProgressInsightsScreen: View {
    @EnvironmentObject var model: AppModel

    private struct Badge: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let he: String
        let goal: String
        let date: Date?
    }

    private var log: [ActivityLog.Entry] { ActivityLog.all.sorted { $0.date < $1.date } }

    private func streakDate(_ n: Int) -> Date? {
        let cal = Calendar.current
        let days = Array(Set(log.map { cal.startOfDay(for: $0.date) })).sorted()
        var run = 0
        var prev: Date?
        for d in days {
            if let p = prev, cal.date(byAdding: .day, value: 1, to: p) == d { run += 1 } else { run = 1 }
            if run >= n { return d }
            prev = d
        }
        return nil
    }

    private func nthDate(_ n: Int, where match: (ActivityLog.Entry) -> Bool) -> Date? {
        let l = log.filter(match)
        return l.count >= n ? l[n - 1].date : nil
    }

    private var badges: [Badge] {
        var seen = Set<String>()
        var psalmDate: Date?
        for e in log where e.kind == "Tehillim" {
            seen.insert(e.title)
            if seen.count == 10 { psalmDate = e.date; break }
        }
        var total = 0
        var minuteDate: Date?
        for e in log {
            total += e.seconds
            if total >= 1800 && minuteDate == nil { minuteDate = e.date }
        }
        return [
            Badge(icon: "flame.fill", title: "First step", he: "צעד ראשון", goal: "Finish one reading", date: nthDate(1) { _ in true }),
            Badge(icon: "calendar", title: "3 days in a row", he: "שלושה ימים", goal: "Read 3 days running", date: streakDate(3)),
            Badge(icon: "calendar.badge.checkmark", title: "A full week", he: "שבוע שלם", goal: "Read 7 days running", date: streakDate(7)),
            Badge(icon: "book.closed.fill", title: "Psalm explorer", he: "תהילים", goal: "Read 10 different psalms", date: psalmDate),
            Badge(icon: "sunrise.fill", title: "Davener", he: "מתפלל", goal: "Read 5 prayers", date: nthDate(5) { $0.kind == "Davening" }),
            Badge(icon: "graduationcap.fill", title: "Torah student", he: "תלמיד", goal: "Learn 5 times", date: nthDate(5) { $0.kind == "Learning" }),
            Badge(icon: "clock.fill", title: "30 minutes", he: "שלושים דקות", goal: "30 minutes in total", date: minuteDate),
        ]
    }

    private func minutes(on d: Date) -> Int {
        let cal = Calendar.current
        return log.filter { cal.isDate($0.date, inSameDayAs: d) }.reduce(0) { $0 + $1.seconds } / 60
    }

    private func stat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 4) {
            Text(v).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(Theme.navy)
            Text(l.uppercased()).font(.caption2.weight(.semibold)).foregroundStyle(Theme.navy.opacity(0.55))
        }
        .frame(maxWidth: .infinity)
    }

    var body: some View {
        let totalMin = log.reduce(0) { $0 + $1.seconds } / 60
        let cal = Calendar.current
        let week: [Date] = (0..<7).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: Date()) }
        let maxMin = max(week.map { minutes(on: $0) }.max() ?? 1, 1)
        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    stat(String(model.streak), "Day streak")
                    Divider().frame(height: 40)
                    stat(String(totalMin), "Mins prayed")
                    Divider().frame(height: 40)
                    stat(String(log.count), "Readings")
                }
                .padding(18).background(Theme.card, in: RoundedRectangle(cornerRadius: 24))

                VStack(alignment: .leading, spacing: 12) {
                    Text("This week · השבוע").font(.headline).foregroundStyle(Theme.navy)
                    HStack(alignment: .bottom, spacing: 10) {
                        ForEach(week, id: \.self) { d in
                            let m = minutes(on: d)
                            VStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(m > 0 ? Theme.gold : Theme.navy.opacity(0.1))
                                    .frame(height: max(8, CGFloat(m) / CGFloat(maxMin) * 80))
                                Text(d.formatted(.dateTime.weekday(.narrow))).font(.caption2).foregroundStyle(Theme.navy.opacity(0.6))
                            }
                            .frame(maxWidth: .infinity, alignment: .bottom)
                        }
                    }
                    .frame(height: 110, alignment: .bottom)
                }
                .padding(18).background(Theme.card, in: RoundedRectangle(cornerRadius: 24))

                VStack(alignment: .leading, spacing: 12) {
                    Text("Achievements · הישגים").font(.headline).foregroundStyle(Theme.navy)
                    ForEach(badges) { b in
                        HStack(spacing: 14) {
                            Image(systemName: b.icon).foregroundStyle(b.date == nil ? Theme.navy.opacity(0.3) : Theme.gold)
                                .frame(width: 40, height: 40)
                                .background((b.date == nil ? Theme.navy : Theme.gold).opacity(0.12), in: Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text(b.title + " · " + b.he).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.navy)
                                Text(b.date.map { "Earned " + $0.formatted(.dateTime.day().month(.abbreviated).year()) } ?? b.goal)
                                    .font(.caption).foregroundStyle(Theme.navy.opacity(0.6))
                            }
                            Spacer()
                            if b.date != nil { Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.gold) }
                        }
                    }
                }
                .padding(18).background(Theme.card, in: RoundedRectangle(cornerRadius: 24))

                VStack(alignment: .leading, spacing: 12) {
                    Text("What you've done · פעילות").font(.headline).foregroundStyle(Theme.navy)
                    if log.isEmpty {
                        Text("Readings you spend at least 10 seconds on will show here, with the date and time.")
                            .font(.footnote).foregroundStyle(Theme.navy.opacity(0.6))
                    }
                    ForEach(Array(log.suffix(30).reversed())) { e in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(e.title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.navy)
                                Text(e.kind + " · " + e.date.formatted(.dateTime.day().month(.abbreviated).hour().minute()))
                                    .font(.caption).foregroundStyle(Theme.navy.opacity(0.6))
                            }
                            Spacer()
                            Text(e.seconds >= 60 ? String(e.seconds / 60) + " min" : String(e.seconds) + " s")
                                .font(.caption.weight(.semibold)).foregroundStyle(Theme.gold)
                        }
                    }
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 24))
            }
            .padding(.horizontal, 20).padding(.bottom, 30).padding(.top, 8)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle("Insights")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Export screen

struct ExportTimesScreen: View {
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                ZmanimExportCard()
                ZmanimCard()
            }
            .padding(.horizontal, 20).padding(.bottom, 30).padding(.top, 8)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle("Calendar export")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Feedback

struct FeedbackScreen: View {
    enum Kind { case feature, contact, issue }
    let kind: Kind
    @State private var text = ""
    @Environment(\.openURL) private var openURL

    private var heading: String {
        switch kind {
        case .feature: return "Feature request / feedback"
        case .contact: return "Contact us"
        case .issue: return "Report an issue"
        }
    }

    private var prompt: String {
        switch kind {
        case .feature: return "What would make Ner better?"
        case .contact: return "What would you like to say?"
        case .issue: return "What went wrong? What did you tap, and what did you expect?"
        }
    }

    private var body_: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return text + "\n\n---\nNer " + v + " (" + b + "), iOS " + UIDevice.current.systemVersion + ", " + UIDevice.current.model
    }

    private var mailURL: URL? {
        var c = URLComponents(string: "mailto:shaijoseph15@hotmail.co.uk")
        c?.queryItems = [URLQueryItem(name: "subject", value: "Ner: " + heading), URLQueryItem(name: "body", value: body_)]
        return c?.url
    }

    private var whatsappURL: URL? {
        var c = URLComponents(string: "https://wa.me/447466673666")
        c?.queryItems = [URLQueryItem(name: "text", value: "Ner: " + heading + "\n" + body_)]
        return c?.url
    }

    private var issueURL: URL? {
        var c = URLComponents(string: "https://github.com/JoeyJoseph105/ner/issues/new")
        c?.queryItems = [
            URLQueryItem(name: "title", value: heading),
            URLQueryItem(name: "body", value: body_),
        ]
        return c?.url
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text(prompt).font(.headline).foregroundStyle(Theme.navy)
                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .foregroundStyle(Theme.navy)
                    .frame(minHeight: 180)
                    .padding(12)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                Text("Your message opens in your email or WhatsApp, ready to send. Nothing leaves the app until you press send there.")
                    .font(.footnote).foregroundStyle(Theme.navy.opacity(0.6))
                Button {
                    if let u = mailURL { openURL(u) }
                } label: {
                    Label("Send by email", systemImage: "envelope.fill")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.onLight)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Theme.gold, in: RoundedRectangle(cornerRadius: 16))
                }
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button {
                    if let u = whatsappURL { openURL(u) }
                } label: {
                    Label("Send on WhatsApp", systemImage: "message.fill")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.navy)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                }
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 20).padding(.bottom, 30).padding(.top, 8)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle(heading)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Legal

struct LegalScreen: View {
    enum Kind { case privacy, terms }
    let kind: Kind

    private var sections: [(String, String)] {
        switch kind {
        case .privacy: return [
            ("What stays on your phone", "Your name, photo, gender choice, theme, settings, favourite psalms, streak and reading history are stored only on this device. There is no account, no sign-in, no ads and no analytics or tracking."),
            ("What is sent out", "To show prayer times, Ner sends your approximate coordinates and time zone to Hebcal.com, and to Chabad.org if you choose that option. Prayer texts and daily learning are requested from Sefaria.org. Those services see your IP address like any website. Calendar export files are made on your phone."),
            ("Location", "Used only to work out Shabbat, festival and prayer times. You can change or remove your location in Settings."),
            ("Photos", "Your profile photo is copied into the app's own storage. Ner does not read the rest of your photo library."),
            ("Deleting your data", "Profile, Delete account / reset data erases everything Ner stores on this phone. Deleting the app does the same."),
            ("Changes", "If this changes, the new version will be shown here."),
        ]
        case .terms: return [
            ("Personal use", "Ner is a free personal app, provided as it is, with no warranty. It is not sold and has no subscription."),
            ("Not a halachic authority", "Times, texts and explanations are there to help you, and may contain mistakes. For Shabbat, fasts and any halachic question, check with your rabbi or your community's calendar."),
            ("Explanations", "The summaries and takeaways are short general reflections, not a full commentary."),
            ("Sources", "Calendar and times: Hebcal.com (CC BY 4.0). Texts: Sefaria.org, under the licences shown for each text. Optional times: Chabad.org."),
            ("Your responsibility", "You are responsible for how you use the app. Do not rely on a phone app for anything urgent or safety critical."),
        ]
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(sections, id: \.0) { s in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s.0).font(.headline).foregroundStyle(Theme.navy)
                        Text(s.1).font(.body).foregroundStyle(Theme.navy.opacity(0.85)).lineSpacing(3)
                    }
                }
            }
            .padding(.horizontal, 20).padding(.bottom, 30).padding(.top, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle(kind == .privacy ? "Privacy policy" : "Terms of service")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Delete

struct DeleteDataScreen: View {
    @State private var confirm = false
    @State private var done = false

    private func wipe() {
        if let id = Bundle.main.bundleIdentifier { UserDefaults.standard.removePersistentDomain(forName: id) }
        UserDefaults(suiteName: "group.com.shai.ner")?.removePersistentDomain(forName: "group.com.shai.ner")
        AvatarStore.remove()
        WidgetCenter.shared.reloadAllTimelines()
        done = true
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "trash.circle.fill").font(.system(size: 54)).foregroundStyle(.red.opacity(0.8))
            Text("Delete account / reset data").font(Theme.serif(26, weight: .bold)).foregroundStyle(Theme.navy)
            Text("Ner has no online account. This erases everything stored on this phone: your name, photo, settings, favourites, streak, insights and saved location. It cannot be undone.")
                .foregroundStyle(Theme.navy.opacity(0.8))
            if done {
                Text("Done. Close Ner completely and open it again to start fresh.")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.gold)
            } else {
                Button(role: .destructive) { confirm = true } label: {
                    Text("Erase everything")
                        .font(.headline).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color.red.opacity(0.85), in: RoundedRectangle(cornerRadius: 16))
                }
            }
            Spacer()
        }
        .padding(20)
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle("Delete data")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Erase all Ner data on this phone?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Erase everything", role: .destructive) { wipe() }
            Button("Cancel", role: .cancel) {}
        }
    }
}

// MARK: - Language pill and reader header

struct LangPill: View {
    @Binding var mode: Int

    var body: some View {
        HStack(spacing: 0) {
            item("HE", 0)
            Text("|").foregroundStyle(Theme.navy.opacity(0.25))
            item("EN", 1)
            Text("|").foregroundStyle(Theme.navy.opacity(0.25))
            item("HE+EN", 2)
        }
        .padding(.horizontal, 6).padding(.vertical, 4)
        .background(Theme.gold.opacity(0.16), in: Capsule())
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func item(_ t: String, _ v: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) { mode = v }
        } label: {
            Text(t).font(.subheadline.weight(mode == v ? .bold : .regular))
                .foregroundStyle(mode == v ? Theme.gold : Theme.navy.opacity(0.5))
                .padding(.horizontal, 14).padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}

struct ReaderHeader: View {
    let title: String

    var body: some View {
        VStack(spacing: 6) {
            Text(ActivityLog.kind(of: title).uppercased()).font(.caption.weight(.bold)).foregroundStyle(Theme.gold)
            Text(title).font(Theme.serif(36, weight: .bold)).foregroundStyle(Theme.navy).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4).padding(.bottom, 4)
    }
}
