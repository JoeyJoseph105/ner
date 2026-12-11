import SwiftUI
import CoreLocation
import WidgetKit

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var model: AppModel
    @State private var showSession = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Boker tov").font(Theme.serif(32, weight: .bold)).foregroundStyle(Theme.navy)

                    sessionCard
                    shabbatCard
                    streakCard
                }
                .padding(20)
            }
            .background(Theme.cream.ignoresSafeArea())
            .fullScreenCover(isPresented: $showSession) { SessionView(steps: PrayerContent.morningSession) }
        }
    }

    private var sessionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Morning session", systemImage: "sunrise.fill")
                .font(.headline).foregroundStyle(Theme.gold)
            Text(model.todayDone ? "Completed today" : "Modeh Ani · Shema · Tehillim")
                .font(.subheadline).foregroundStyle(.secondary)
            Button { showSession = true } label: {
                Text(model.todayDone ? "Review" : "Begin").frame(maxWidth: .infinity)
            }
            .buttonStyle(GoldButton())
        }
        .cardStyle()
    }

    private var shabbatCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let w = model.window {
                let f = DateFormatter.clock(model.location?.tzid)
                Text(w.parasha.map { "Shabbat · \($0)" } ?? "Shabbat").font(.headline).foregroundStyle(Theme.navy)
                HStack { Label(f.string(from: w.start), systemImage: "flame.fill"); Spacer()
                         Label(f.string(from: w.end), systemImage: "moon.stars.fill") }
                    .foregroundStyle(Theme.gold)
                Text(w.start, format: .dateTime.weekday(.wide).day().month(.wide)).font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Loading Shabbat times…").foregroundStyle(.secondary)
            }
        }
        .cardStyle()
    }

    private var streakCard: some View {
        HStack {
            Image(systemName: "flame.fill").foregroundStyle(Theme.gold)
            Text("\(model.streak) day streak").font(.headline)
            Spacer()
        }
        .cardStyle()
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
        VStack(spacing: 16) {
            HStack {
                Button { dismiss() } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text(step.title).font(.subheadline).foregroundStyle(Theme.gold)
            }
            Text(hebrew ? step.titleHebrew : step.title)
                .font(Theme.serif(36, weight: .bold)).foregroundStyle(Theme.navy)
            Text(step.subtitle).foregroundStyle(.secondary)

            VStack(spacing: 14) {
                Picker("Language", selection: $hebrew) {
                    Text("HE").tag(true); Text("EN").tag(false)
                }.pickerStyle(.segmented).frame(width: 120)
                Text(step.when).font(.caption).padding(8)
                    .background(Theme.cream, in: Capsule()).foregroundStyle(Theme.gold)
                ForEach(hebrew ? step.hebrew : step.english, id: \.self) { line in
                    Text(line)
                        .font(hebrew ? .system(size: 26, weight: .regular, design: .serif) : Theme.serif(22))
                        .environment(\.layoutDirection, hebrew ? .rightToLeft : .leftToRight)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Theme.navy)
                }
            }
            .padding(20).frame(maxWidth: .infinity).background(Theme.card, in: RoundedRectangle(cornerRadius: 28))
            .shadow(color: .black.opacity(0.06), radius: 12, y: 4)

            Spacer()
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

// MARK: - Tehillim library (categories as in the reference app)

struct TehillimLibraryView: View {
    private let categories: [(String, String)] = [
        ("Calm & trust", "leaf.fill"), ("Strength & protection", "shield.fill"),
        ("Hope & comfort", "sun.max.fill"), ("Gratitude & Joy", "heart.fill"),
        ("Guidance", "book.fill"), ("Healing", "cross.fill"),
    ]
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    ForEach(categories, id: \.0) { c in
                        VStack(spacing: 10) {
                            Image(systemName: c.1).font(.title).foregroundStyle(Theme.gold)
                            Text(c.0).font(.headline).foregroundStyle(Theme.navy).multilineTextAlignment(.center)
                        }.frame(maxWidth: .infinity, minHeight: 100).cardStyle()
                    }
                }.padding(20)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationTitle("Tehillim")
        }
    }
}

// MARK: - Profile / settings

struct ProfileView: View {
    @EnvironmentObject var model: AppModel
    @StateObject private var locator = LocationFetcher()
    @State private var savedMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Location") {
                    HStack { Text(model.location?.name ?? "Not set"); Spacer()
                        Button("Use my location") { locator.request { model.setLocation($0) } } }
                }
                Section("Zmanim calculation") {
                    Picker("Candle lighting & Havdalah", selection: Binding(
                        get: { model.profile.name },
                        set: { n in if let p = ObservanceProfile.presets.first(where: { $0.name == n }) { model.setProfile(p) } })) {
                        ForEach(ObservanceProfile.presets, id: \.name) { Text($0.name).tag($0.name) }
                    }
                }
                Section("Wallpaper") {
                    Button("Save Shabbat wallpaper to Photos") {
                        if let w = model.window, let img = WallpaperGenerator.render(window: w, tzid: model.location?.tzid) {
                            UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                            savedMessage = "Saved — set it from Photos → Share → Use as Wallpaper."
                        }
                    }
                    if let savedMessage { Text(savedMessage).font(.caption).foregroundStyle(.secondary) }
                }
                Section("Widgets") {
                    Text("Long-press your Lock Screen → Customize → add \"Shabbat times\" and \"Tehillim verse\".")
                        .font(.footnote)
                }
                Section {
                    Text("Candle lighting and Havdalah times from Hebcal.com (CC BY 4.0).").font(.caption2)
                }
            }
            .navigationTitle("Profile")
        }
    }
}

// MARK: - Styling helpers

struct GoldButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).foregroundStyle(.white).padding(.vertical, 16)
            .background(Theme.gold.opacity(configuration.isPressed ? 0.8 : 1), in: Capsule())
    }
}

extension View {
    func cardStyle() -> some View {
        padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 24))
            .shadow(color: .black.opacity(0.05), radius: 10, y: 3)
    }
}

// MARK: - Location

final class LocationFetcher: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var completion: ((UserLocation) -> Void)?

    override init() { super.init(); manager.delegate = self }

    func request(_ done: @escaping (UserLocation) -> Void) {
        completion = done
        manager.requestWhenInUseAuthorization()
        manager.requestLocation()
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        guard let loc = locs.first else { return }
        CLGeocoder().reverseGeocodeLocation(loc) { [weak self] marks, _ in
            let name = marks?.first?.locality ?? "My location"
            self?.completion?(UserLocation(name: name, latitude: loc.coordinate.latitude,
                                           longitude: loc.coordinate.longitude, tzid: TimeZone.current.identifier))
        }
    }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
}
