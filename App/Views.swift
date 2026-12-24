import SwiftUI
import CoreLocation
import WidgetKit

// MARK: - Helpers

enum DayInfo {
    static func greeting(_ d: Date = Date()) -> String {
        switch Calendar.current.component(.hour, from: d) {
        case 5..<12: return "Boker tov"
        case 12..<17: return "Tzohorayim tovim"
        case 17..<21: return "Erev tov"
        default: return "Layla tov"
        }
    }

    static func hebrewDate(_ d: Date = Date()) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .hebrew)
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "d MMMM yyyy"
        return f.string(from: d)
    }

    private static let keyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    static func key(_ d: Date) -> String { keyFormatter.string(from: d) }
}

struct GoldButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white).padding(.vertical, 16)
            .background(Theme.gold.opacity(configuration.isPressed ? 0.8 : 1), in: Capsule())
    }
}

struct LightButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(Theme.onLight).padding(.vertical, 14).padding(.horizontal, 22)
            .background(Color.white.opacity(configuration.isPressed ? 0.8 : 1), in: Capsule())
    }
}

extension View {
    func cardStyle() -> some View {
        padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 24))
            .shadow(color: .black.opacity(0.05), radius: 10, y: 3)
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var model: AppModel
    @State private var showSession = false
    @State private var showQibla = false
    @State private var showMoments = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    heroCard
                    shabbatCard
                    weekCard
                    HStack(spacing: 14) {
                        tile("Pray toward Jerusalem", "location.north.line.fill") { showQibla = true }
                        tile("Moment of strength", "bolt.heart.fill") { showMoments = true }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(Theme.cream.ignoresSafeArea())
            .fullScreenCover(isPresented: $showSession) { SessionView(steps: SessionBuilder.morning()) }
            .fullScreenCover(isPresented: $showQibla) { QiblaView() }
            .fullScreenCover(isPresented: $showMoments) { MomentsView() }
            .navigationBarHidden(true)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(DayInfo.hebrewDate()).font(.caption.weight(.semibold)).foregroundStyle(Theme.gold)
            Text(DayInfo.greeting()).font(Theme.serif(34, weight: .bold)).foregroundStyle(Theme.navy)
        }
        .padding(.top, 6)
    }

    private var heroCard: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: [Theme.dusk, Theme.amber.opacity(0.9)], startPoint: .top, endPoint: .bottom)
            Circle().fill(Theme.gold.opacity(0.4)).frame(width: 230, height: 230).blur(radius: 34)
                .offset(x: 150, y: -10)
            VStack(alignment: .leading, spacing: 12) {
                Label(model.todayDone ? "Session complete" : "Today's session",
                      systemImage: model.todayDone ? "checkmark.circle.fill" : "sunrise.fill")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: Capsule())
                    .foregroundStyle(.white)
                Spacer(minLength: 0)
                Text("Morning session").font(Theme.serif(30, weight: .bold)).foregroundStyle(.white)
                Text("Modeh Ani  ·  Shema  ·  Tehillim").font(.subheadline).foregroundStyle(.white.opacity(0.85))
                Button { showSession = true } label: {
                    Text(model.todayDone ? "Review" : "Begin")
                }
                .buttonStyle(LightButton())
            }
            .padding(22)
        }
        .frame(height: 260)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .shadow(color: .black.opacity(0.12), radius: 14, y: 6)
    }

    private var shabbatCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let w = model.window {
                let f = DateFormatter.clock(model.location?.tzid)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(w.parashaHebrew ?? "שבת").font(.system(size: 28, weight: .bold, design: .serif)).foregroundStyle(.white)
                        Text(w.parasha.map { "Parashat \($0)" } ?? "Shabbat").font(.subheadline).foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    Image(systemName: "moon.stars.fill").font(.title).foregroundStyle(Theme.gold)
                }
                HStack(spacing: 12) {
                    timeBlock("Candle lighting", f.string(from: w.start), "flame.fill")
                    timeBlock("Havdalah", f.string(from: w.end), "moon.fill")
                }
                HStack {
                    Image(systemName: "mappin.and.ellipse")
                    Text(model.location?.name ?? "—")
                    Spacer()
                    Text(w.start, format: .dateTime.weekday(.wide).day().month(.wide))
                }
                .font(.caption).foregroundStyle(.white.opacity(0.7))
            } else {
                Text("Loading Shabbat times…").foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.ink, in: RoundedRectangle(cornerRadius: 28))
    }

    private func timeBlock(_ title: String, _ time: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon).font(.caption).foregroundStyle(Theme.gold)
            Text(time).font(.system(size: 30, weight: .semibold, design: .rounded)).foregroundStyle(.white)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
    }

    private var weekDays: [Date] {
        let cal = Calendar.current
        guard let start = cal.dateInterval(of: .weekOfYear, for: Date())?.start else { return [] }
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    private var weekCard: some View {
        let done = Set(SharedStore.completedDays)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "flame.fill").foregroundStyle(Theme.gold)
                Text("\(model.streak) day streak").font(.headline).foregroundStyle(Theme.navy)
                Spacer()
            }
            HStack {
                ForEach(weekDays, id: \.self) { d in
                    let isDone = done.contains(DayInfo.key(d))
                    VStack(spacing: 6) {
                        Text(d, format: .dateTime.weekday(.narrow)).font(.caption2).foregroundStyle(Theme.navy.opacity(0.65))
                        ZStack {
                            Circle().fill(isDone ? Theme.gold : Color.gray.opacity(0.15))
                            if isDone {
                                Image(systemName: "checkmark").font(.caption.weight(.bold)).foregroundStyle(.white)
                            } else {
                                Text(d, format: .dateTime.day()).font(.caption2).foregroundStyle(Theme.navy.opacity(0.65))
                            }
                        }
                        .frame(width: 34, height: 34)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .cardStyle()
    }

    private func tile(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon).font(.title2).foregroundStyle(Theme.gold)
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.navy)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 90, alignment: .leading)
            .cardStyle()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Session content

enum SessionBuilder {
    static let dailyPsalms = [23, 27, 34, 37, 91, 100, 103, 121, 130, 145]

    static func morning() -> [PrayerStep] {
        var steps: [PrayerStep] = []
        if let s = ContentStore.siddur.first(where: { $0.title.localizedCaseInsensitiveContains("Modeh") && !$0.he.isEmpty }) {
            steps.append(PrayerStep(id: "modeh", title: "Modeh Ani", titleHebrew: "מוֹדֶה אֲנִי",
                                    subtitle: "Morning gratitude prayer", when: "Upon waking, before getting out of bed",
                                    hebrew: s.he, english: s.en))
        } else {
            steps.append(PrayerContent.modehAni)
        }
        steps.append(PrayerContent.shema)
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        let n = dailyPsalms[day % dailyPsalms.count]
        if let p = ContentStore.psalms.first(where: { $0.n == n }) {
            steps.append(PrayerStep(id: "tehillim", title: "Tehillim \(n)", titleHebrew: "תהילים \(n)",
                                    subtitle: "Today's psalm", when: "Take a slow breath first",
                                    hebrew: p.he, english: p.en))
        }
        return steps
    }
}

// MARK: - Prayer session

struct SessionView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let steps: [PrayerStep]
    @State private var index = 0
    @State private var hebrew = true

    var body: some View {
        let step = steps[index]
        let lines = hebrew ? step.hebrew : step.english
        VStack(spacing: 14) {
            HStack(spacing: 6) {
                ForEach(0..<steps.count, id: \.self) { i in
                    Capsule().fill(i <= index ? Theme.gold : Theme.gold.opacity(0.2)).frame(height: 4)
                }
            }
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.subheadline.weight(.bold)).foregroundStyle(Theme.navy)
                        .padding(11).background(Theme.card, in: Circle())
                }
                .buttonStyle(.plain)
                Spacer()
                Text("\(index + 1) of \(steps.count)").font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
            }
            Text(step.titleHebrew).font(.system(size: 36, weight: .bold, design: .serif)).foregroundStyle(Theme.navy)
            Text(step.title + "  ·  " + step.subtitle).font(.subheadline).foregroundStyle(Theme.navy.opacity(0.65))

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    Picker("Language", selection: $hebrew) {
                        Text("עברית").tag(true); Text("English").tag(false)
                    }
                    .pickerStyle(.segmented).frame(width: 170)
                    Text(step.when).font(.caption).padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Theme.cream, in: Capsule()).foregroundStyle(Theme.gold)
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(hebrew ? .system(size: 26, design: .serif) : Theme.serif(21))
                            .environment(\.layoutDirection, hebrew ? .rightToLeft : .leftToRight)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Theme.navy)
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 28))
                .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
            }

            Button {
                if index + 1 < steps.count { index += 1 } else { model.completeToday(); dismiss() }
            } label: {
                Text(index + 1 < steps.count ? "Continue" : "I've completed today's moment").frame(maxWidth: .infinity)
            }
            .buttonStyle(GoldButton())
        }
        .padding(20)
        .background(Theme.cream.ignoresSafeArea())
    }
}

// MARK: - Profile

struct ProfileView: View {
    @EnvironmentObject var model: AppModel
    @State private var showLocation = false
    @State private var savedMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle().fill(Theme.navy).frame(width: 84, height: 84)
                            Image(systemName: "flame.fill").font(.system(size: 34)).foregroundStyle(Theme.gold)
                        }
                        Text("Ner").font(Theme.serif(26, weight: .bold)).foregroundStyle(Theme.navy)
                        Text(DayInfo.hebrewDate()).font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
                    }
                    .padding(.top, 8)

                    HStack(spacing: 12) {
                        stat("\(model.streak)", "Day streak")
                        stat("\(SharedStore.completedDays.count)", "Sessions")
                        stat(model.todayDone ? "Done" : "Not yet", "Today")
                    }

                    VStack(spacing: 10) {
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
                        .frame(maxWidth: .infinity)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                    }

                    shabbatMode

                    VStack(spacing: 10) {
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

    private var shabbatMode: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Shabbat", systemImage: "moon.stars.fill").font(.headline).foregroundStyle(Theme.gold)
            if let w = model.window {
                let f = DateFormatter.clock(model.location?.tzid)
                HStack {
                    VStack(alignment: .leading) {
                        Text("Starts").font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
                        Text(f.string(from: w.start)).font(.title3.weight(.semibold)).foregroundStyle(Theme.navy)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("Ends").font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
                        Text(f.string(from: w.end)).font(.title3.weight(.semibold)).foregroundStyle(Theme.navy)
                    }
                }
            } else {
                Text("Loading…").foregroundStyle(Theme.navy.opacity(0.65))
            }
        }
        .cardStyle()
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

// MARK: - Location

struct LocationSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var locator = LocationFetcher()
    @State private var query = ""
    @State private var results: [CLPlacemark] = []

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        locator.request { loc in model.setLocation(loc); dismiss() }
                    } label: {
                        Label("Use my current location", systemImage: "location.fill")
                    }
                    if let msg = locator.message {
                        Text(msg).font(.footnote).foregroundStyle(Theme.navy.opacity(0.65))
                    }
                }
                Section("Search a city") {
                    HStack {
                        TextField("e.g. London, Manchester, Jerusalem", text: $query)
                            .submitLabel(.search)
                            .onSubmit { search() }
                        Button("Search") { search() }.buttonStyle(.borderless)
                    }
                    ForEach(results, id: \.self) { p in
                        Button { pick(p) } label: { Text(label(p)).foregroundStyle(Theme.navy) }
                    }
                }
            }
            .navigationTitle("Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
    }

    private func search() {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return }
        CLGeocoder().geocodeAddressString(q) { marks, _ in
            DispatchQueue.main.async { results = marks ?? [] }
        }
    }

    private func label(_ p: CLPlacemark) -> String {
        [p.locality, p.administrativeArea, p.country].compactMap { $0 }.joined(separator: ", ")
    }

    private func pick(_ p: CLPlacemark) {
        guard let c = p.location?.coordinate else { return }
        model.setLocation(UserLocation(name: p.locality ?? p.name ?? query,
                                       latitude: c.latitude, longitude: c.longitude,
                                       tzid: p.timeZone?.identifier ?? TimeZone.current.identifier))
        dismiss()
    }
}

final class LocationFetcher: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var completion: ((UserLocation) -> Void)?
    @Published var message: String?

    override init() { super.init(); manager.delegate = self }

    func request(_ done: @escaping (UserLocation) -> Void) {
        completion = done
        message = nil
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            message = "Location is off for Ner. Turn it on in Settings > Privacy > Location Services > Ner, or search for a city instead."
        default:
            manager.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        guard completion != nil else { return }
        switch m.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            m.requestLocation()
        case .denied, .restricted:
            message = "Location is off for Ner. Turn it on in Settings, or search for a city instead."
        default:
            break
        }
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        guard let loc = locs.first else { return }
        CLGeocoder().reverseGeocodeLocation(loc) { [weak self] marks, _ in
            let mark = marks?.first
            let place = UserLocation(name: mark?.locality ?? "My location",
                                     latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude,
                                     tzid: mark?.timeZone?.identifier ?? TimeZone.current.identifier)
            DispatchQueue.main.async { self?.completion?(place) }
        }
    }

    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async { self.message = "Couldn't get your location. Try searching for a city." }
    }
}
