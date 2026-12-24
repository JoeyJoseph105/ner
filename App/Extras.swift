import SwiftUI
import CoreLocation

// MARK: - Pray toward Jerusalem

final class CompassModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    @Published var heading: Double = 0
    @Published var bearing: Double?
    @Published var status: String?

    override init() {
        super.init()
        manager.delegate = self
        manager.headingFilter = 2
        if let l = SharedStore.location {
            bearing = Self.bearing(lat: l.latitude, lon: l.longitude)
        }
    }

    static func bearing(lat: Double, lon: Double) -> Double {
        let lat1 = lat * .pi / 180
        let lat2 = 31.7767 * .pi / 180
        let dLon = (35.2345 - lon) * .pi / 180
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }

    func start() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            status = "Location is off, so the compass uses your saved city."
            beginHeading()
        default:
            begin()
        }
    }

    private func begin() {
        manager.startUpdatingLocation()
        beginHeading()
    }

    private func beginHeading() {
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        } else {
            status = "The compass isn't available on this device."
        }
    }

    func stop() {
        manager.stopUpdatingHeading()
        manager.stopUpdatingLocation()
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        if m.authorizationStatus == .authorizedWhenInUse || m.authorizationStatus == .authorizedAlways { begin() }
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        guard let l = locs.last else { return }
        bearing = Self.bearing(lat: l.coordinate.latitude, lon: l.coordinate.longitude)
    }

    func locationManager(_ m: CLLocationManager, didUpdateHeading h: CLHeading) {
        heading = h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading
    }

    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
}

struct QiblaView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var compass = CompassModel()

    private var needleAngle: Double { (compass.bearing ?? 0) - compass.heading }
    private var facing: Bool {
        let d = abs((needleAngle.truncatingRemainder(dividingBy: 360) + 540).truncatingRemainder(dividingBy: 360) - 180)
        return d < 6
    }

    var body: some View {
        VStack(spacing: 22) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.subheadline.weight(.bold)).foregroundStyle(Theme.navy)
                        .padding(11).background(Color.white, in: Circle())
                }
                .buttonStyle(.plain)
                Spacer()
            }
            Text("Pray toward Jerusalem").font(Theme.serif(28, weight: .bold)).foregroundStyle(Theme.navy)
            Text(facing ? "You're facing Jerusalem" : "Turn until the arrow points straight up")
                .font(.subheadline).foregroundStyle(facing ? Theme.gold : .secondary)
            Spacer(minLength: 0)
            ZStack {
                dial.rotationEffect(.degrees(-compass.heading))
                ZStack {
                    Capsule().fill(Theme.navy).frame(width: 8, height: 120).offset(y: -60)
                    Image(systemName: "building.columns.fill").font(.title2).foregroundStyle(Theme.navy).offset(y: -140)
                }
                .rotationEffect(.degrees(needleAngle))
                Circle().fill(Theme.navy).frame(width: 18, height: 18)
            }
            .frame(width: 300, height: 300)
            if let b = compass.bearing {
                Text("Jerusalem is \(Int(b))° from north").font(.footnote).foregroundStyle(Theme.navy.opacity(0.65))
            }
            if let s = compass.status { Text(s).font(.footnote).foregroundStyle(Theme.navy.opacity(0.65)).multilineTextAlignment(.center) }
            Spacer(minLength: 0)
        }
        .padding(20)
        .background(Theme.cream.ignoresSafeArea())
        .onAppear { compass.start() }
        .onDisappear { compass.stop() }
    }

    private var dial: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Theme.gold, Color(red: 0.6, green: 0.45, blue: 0.15)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().stroke(Color.white.opacity(0.35), lineWidth: 2).padding(20)
            ForEach(0..<36, id: \.self) { i in
                Rectangle()
                    .fill(Color.white.opacity(i % 9 == 0 ? 0.95 : 0.45))
                    .frame(width: 2, height: i % 9 == 0 ? 16 : 8)
                    .offset(y: -132)
                    .rotationEffect(.degrees(Double(i) * 10))
            }
            Text("N").font(.system(size: 20, weight: .bold, design: .serif)).foregroundStyle(.white).offset(y: -100)
        }
    }
}

// MARK: - Moments of strength

struct Moment: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let icon: String
    let steps: [String]
}

enum Moments {
    static let all: [Moment] = [
        Moment(title: "Anxiety & rumination", subtitle: "Ground yourself in the present", icon: "brain.head.profile",
               steps: ["Name 5 things you can see.", "Name 4 things you can touch.", "Name 3 things you can hear.",
                       "Name 2 things you can smell.", "Name 1 thing you can taste.",
                       "Breathe out slowly and say: Gam zeh ya'avor. This too shall pass."]),
        Moment(title: "Anger & impulse", subtitle: "Turn heat into calm", icon: "flame.fill",
               steps: ["Pause. You don't have to react right now.",
                       "Breathe in for 4, hold for 4, out for 6. Do it three times.",
                       "Unclench your jaw and drop your shoulders.",
                       "Ask yourself: what will I be glad I said tomorrow?"]),
        Moment(title: "Lashon hara", subtitle: "Choose your words wisely", icon: "text.bubble.fill",
               steps: ["Notice the urge to speak before you speak.",
                       "Is it true, kind and necessary? If not, let it pass.",
                       "Find one good thing to say about the person instead.",
                       "A closed mouth today is a gift to someone tomorrow."]),
        Moment(title: "Guard your eyes", subtitle: "Guard your eyes, guard your soul", icon: "eye.slash.fill",
               steps: ["Look away now. Look at something plain and ordinary.",
                       "Take three slow breaths and let the pull rise and fall.",
                       "Stand up, move your body, change the room.",
                       "You chose again. That is strength."]),
    ]
}

struct MomentsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var picked: Moment?
    @State private var step = 0

    var body: some View {
        ZStack {
            Theme.ink.ignoresSafeArea()
            VStack(spacing: 18) {
                HStack {
                    Button {
                        if picked != nil { picked = nil; step = 0 } else { dismiss() }
                    } label: {
                        Image(systemName: picked == nil ? "xmark" : "chevron.left").font(.subheadline.weight(.bold))
                            .foregroundStyle(.white).padding(11).background(Color.white.opacity(0.12), in: Circle())
                    }
                    Spacer()
                }
                if let m = picked {
                    Spacer()
                    Image(systemName: m.icon).font(.system(size: 54)).foregroundStyle(Theme.gold)
                    Text(m.title).font(Theme.serif(28, weight: .bold)).foregroundStyle(.white)
                    Text(m.steps[step]).font(Theme.serif(22)).foregroundStyle(.white.opacity(0.92))
                        .multilineTextAlignment(.center).padding(.horizontal, 10).padding(.top, 10)
                    Spacer()
                    Button {
                        if step + 1 < m.steps.count { step += 1 } else { picked = nil; step = 0 }
                    } label: {
                        Text(step + 1 < m.steps.count ? "Next" : "Done").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GoldButton())
                } else {
                    Text("Moment of strength").font(Theme.serif(30, weight: .bold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("Stop now. You don't need to act automatically. Choose what you need.")
                        .font(.subheadline).foregroundStyle(.white.opacity(0.7)).frame(maxWidth: .infinity, alignment: .leading)
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 12) {
                            ForEach(Moments.all) { m in
                                Button { picked = m; step = 0 } label: {
                                    HStack(spacing: 14) {
                                        Image(systemName: m.icon).font(.title2).foregroundStyle(Theme.gold).frame(width: 36)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(m.title).font(.headline).foregroundStyle(.white)
                                            Text(m.subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.65))
                                        }
                                        Spacer()
                                    }
                                    .padding(18)
                                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}

// MARK: - Widget guide

struct WidgetGuideView: View {
    var body: some View {
        List {
            Section("Lock Screen") {
                Text("1. Press and hold your Lock Screen, then tap Customize.")
                Text("2. Tap the area under the clock.")
                Text("3. Add \"Shabbat + verse\" (wide), \"Shabbat times\" or \"Tehillim verse\".")
            }
            Section("Home Screen") {
                Text("Press and hold an empty spot, tap + at the top, search for Ner and pick a size.")
            }
            Section("If a widget says Open Ner") {
                Text("Open the Ner app once and choose your location in Profile. The widget then fills in.")
            }
        }
        .navigationTitle("Widgets")
    }
}

// MARK: - Tehillim hub (library, favourites, search)

struct HubCategory: Identifiable {
    let name: String
    let icon: String
    let psalms: [Int]
    var id: String { name }
}

struct TehillimHub: View {
    @AppStorage("favPsalms") private var favRaw = ""
    @State private var tab = 0
    @State private var query = ""

    private let categories: [HubCategory] = [
        HubCategory(name: "Calm & trust", icon: "leaf.fill", psalms: [23, 91, 121, 131, 16]),
        HubCategory(name: "Strength & protection", icon: "shield.fill", psalms: [27, 46, 91, 121, 3]),
        HubCategory(name: "Hope & comfort", icon: "sun.max.fill", psalms: [42, 43, 130, 146, 34]),
        HubCategory(name: "Gratitude & joy", icon: "heart.fill", psalms: [100, 103, 118, 136, 150]),
        HubCategory(name: "Guidance", icon: "book.fill", psalms: [1, 19, 25, 32, 119]),
        HubCategory(name: "Healing", icon: "cross.fill", psalms: [6, 30, 41, 88, 107]),
    ]

    private var favorites: [Int] {
        favRaw.split(separator: ",").compactMap { Int($0) }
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
                    Picker("", selection: $tab) {
                        Text("Library").tag(0); Text("Favorites").tag(1)
                    }
                    .pickerStyle(.segmented)

                    if tab == 0 {
                        TextField("Search a psalm number or a word", text: $query)
                            .padding(12)
                            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
                        if !query.isEmpty {
                            psalmRows(searchHits, empty: "No matches.")
                        } else {
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                                ForEach(categories) { c in
                                    NavigationLink {
                                        HubList(title: c.name, numbers: c.psalms)
                                    } label: {
                                        VStack(spacing: 10) {
                                            Image(systemName: c.icon).font(.title).foregroundStyle(Theme.gold)
                                            Text(c.name).font(.headline).foregroundStyle(Theme.navy)
                                                .multilineTextAlignment(.center)
                                        }
                                        .frame(maxWidth: .infinity, minHeight: 100)
                                        .cardStyle()
                                    }
                                }
                            }
                            NavigationLink {
                                HubList(title: "All 150 Psalms", numbers: Array(1...150))
                            } label: {
                                Text("All 150 Psalms").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(GoldButton())
                        }
                    } else {
                        psalmRows(favorites, empty: "Tap the heart on a psalm to keep it here.")
                    }
                }
                .padding(20)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationTitle("Tehillim")
        }
    }

    @ViewBuilder
    private func psalmRows(_ numbers: [Int], empty: String) -> some View {
        if numbers.isEmpty {
            Text(empty).font(.subheadline).foregroundStyle(Theme.navy.opacity(0.65)).padding(.top, 20)
        } else {
            VStack(spacing: 10) {
                ForEach(numbers, id: \.self) { n in
                    NavigationLink { PsalmDetail(number: n) } label: {
                        HStack {
                            Text("Psalm \(n)").foregroundStyle(Theme.navy)
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.65))
                        }
                        .padding(16)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
        }
    }
}

struct HubList: View {
    let title: String
    let numbers: [Int]
    var body: some View {
        List(numbers, id: \.self) { n in
            NavigationLink("Psalm \(n)") { PsalmDetail(number: n) }
        }
        .navigationTitle(title)
    }
}

struct PsalmDetail: View {
    let number: Int
    @AppStorage("favPsalms") private var favRaw = ""

    private var favs: [Int] { favRaw.split(separator: ",").compactMap { Int($0) } }
    private var isFav: Bool { favs.contains(number) }

    var body: some View {
        PsalmView(number: number)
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
