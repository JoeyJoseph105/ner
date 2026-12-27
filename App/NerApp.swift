import SwiftUI
import WidgetKit

@main
struct NerApp: App {
    @StateObject private var model = AppModel()
    @AppStorage("theme") private var themeRaw = "classic"

    var body: some Scene {
        WindowGroup {
            OnboardingGate()
                .id(themeRaw)
                .environmentObject(model)
                .preferredColorScheme((AppTheme(rawValue: themeRaw) ?? .classic).scheme)
                .task { await model.bootstrap() }
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    @Published var window: ObservanceWindow?
    @Published var location: UserLocation? = SharedStore.location
    @Published var profile: ObservanceProfile = SharedStore.profile
    @Published var streak = Streak.current
    @Published var todayDone = Streak.isTodayDone

    func bootstrap() async {
        if location == nil { setLocation(.london) }   // sensible default; change in Profile
        await refresh(force: false)
    }

    func setLocation(_ l: UserLocation) {
        SharedStore.location = l
        location = l
        Task { await refresh(force: true) }
    }

    func setProfile(_ p: ObservanceProfile) {
        SharedStore.profile = p
        profile = p
        Task { await refresh(force: true) }
    }

    func refresh(force: Bool) async {
        await ShabbatRepository.refreshIfNeeded(force: force)
        window = SharedStore.relevantWindow()
        let remindersOn = UserDefaults.standard.object(forKey: "remindersOn") as? Bool ?? true
        if remindersOn, let window { await Reminders.schedule(for: SharedStore.windows(), first: window) }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func completeToday() {
        Streak.markToday()
        streak = Streak.current
        todayDone = true
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.scenePhase) private var phase
    var body: some View {
        TabView {
            HomeScreen().tabItem { Label("Home", systemImage: "house.fill") }
            TehillimScreen().tabItem { Label("Tehillim", systemImage: "books.vertical.fill") }
            SiddurScreen().tabItem { Label("Siddur", systemImage: "text.book.closed.fill") }
            LearnScreen().tabItem { Label("Learn", systemImage: "lightbulb.fill") }
            ProfileHub().tabItem { Label("Profile", systemImage: "person.fill") }
        }
        .tint(Theme.gold)
        .overlay(alignment: .top) {
            Color.clear.frame(height: 0)
                .background(Theme.cream.ignoresSafeArea(edges: .top))
                .allowsHitTesting(false)
        }
        .onChange(of: phase) { _, p in
            if p == .active { model.streak = Streak.current; model.todayDone = Streak.isTodayDone }
        }
    }
}
