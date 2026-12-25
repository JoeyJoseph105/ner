import SwiftUI
import UserNotifications

// MARK: - Profile tab

struct ProfileHub: View {
    @EnvironmentObject var model: AppModel

    private var log: [ActivityLog.Entry] { ActivityLog.all }

    private func stat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 4) {
            Text(v).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(Theme.navy)
            Text(l).font(.caption.weight(.medium)).foregroundStyle(Theme.navy.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
    }

    private var shabbatCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(model.location?.name ?? "Shabbat", systemImage: "moon.stars.fill").font(.headline).foregroundStyle(Theme.gold)
            if let w = model.window {
                let f = DateFormatter.clock(model.location?.tzid)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Candle lighting").font(.caption).foregroundStyle(.white.opacity(0.65))
                        Text(f.string(from: w.start)).font(.system(size: 28, weight: .semibold, design: .rounded)).foregroundStyle(.white)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Havdalah").font(.caption).foregroundStyle(.white.opacity(0.65))
                        Text(f.string(from: w.end)).font(.system(size: 28, weight: .semibold, design: .rounded)).foregroundStyle(.white)
                    }
                }
            } else {
                Text("Set your location in Settings").font(.subheadline).foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 0.05, green: 0.08, blue: 0.16), in: RoundedRectangle(cornerRadius: 26))
    }

    var body: some View {
        let mins = log.reduce(0) { $0 + $1.seconds } / 60
        let prayers = log.filter { $0.kind != "Learning" }.count
        return NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    ScreenTitle(eyebrow: DayInfo.hebrewDate(), title: "Profile", he: "פרופיל")
                    ProfileAvatarHeader()
                    HStack {
                        stat(String(model.streak), "Day streak")
                        Divider().frame(height: 36)
                        stat(String(mins), "Mins prayed")
                        Divider().frame(height: 36)
                        stat(String(prayers), "Prayers done")
                    }
                    .padding(.vertical, 18)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 24))

                    shabbatCard
                    ProfileExtras()

                    Text("Candle lighting and Havdalah times from Hebcal.com (CC BY 4.0). Texts from Sefaria.org.")
                        .font(.caption).foregroundStyle(Theme.navy.opacity(0.55))
                        .multilineTextAlignment(.center).padding(.top, 6)
                }
                .padding(.horizontal, 20).padding(.bottom, 30)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }
}

// MARK: - Settings

struct SettingsScreen: View {
    @EnvironmentObject var model: AppModel
    @AppStorage("hebrewVowels") private var vowels = true
    @AppStorage("hebrewSize") private var size = 26.0
    @AppStorage("remindersOn") private var reminders = true
    @AppStorage("userName") private var userName = ""
    @AppStorage("theme") private var themeRaw = "classic"
    @AppStorage("pronunciation") private var pronunciation = "israeli"
    @AppStorage("speechRate") private var speechRate = 0.4
    @State private var timesSource = SharedStore.timesSource
    @State private var showLocation = false
    @State private var confirmReset = false
    @State private var saved: String?

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .frame(maxWidth: .infinity)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
    }

    private func section<Content: View>(_ title: String, footer: String? = nil, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).font(.caption.weight(.bold)).foregroundStyle(Theme.gold).padding(.leading, 6)
            card { content() }
            if let footer {
                Text(footer).font(.caption).foregroundStyle(Theme.navy.opacity(0.6)).padding(.horizontal, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func line(_ icon: String, _ title: String, value: String? = nil, chevron: Bool = true) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).foregroundStyle(Theme.gold).frame(width: 26)
            Text(title).foregroundStyle(Theme.navy)
            Spacer(minLength: 8)
            if let value { Text(value).font(.subheadline).foregroundStyle(Theme.navy.opacity(0.6)).lineLimit(1) }
            if chevron { Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.35)) }
        }
        .padding(.horizontal, 16).padding(.vertical, 15)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    private func menuLine<C: View>(_ icon: String, _ title: String, value: String, @ViewBuilder _ content: () -> C) -> some View {
        Menu {
            content()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon).foregroundStyle(Theme.gold).frame(width: 26)
                Text(title).foregroundStyle(Theme.navy)
                Spacer(minLength: 8)
                Text(value).font(.subheadline).foregroundStyle(Theme.gold).lineLimit(1).minimumScaleFactor(0.7)
                Image(systemName: "chevron.up.chevron.down").font(.caption2).foregroundStyle(Theme.gold)
            }
            .padding(.horizontal, 16).padding(.vertical, 15)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
    }

    private var divider: some View { Divider().padding(.leading, 56) }

    private var pronunciationTitle: String {
        Pronunciation.allCases.first(where: { $0.rawValue == pronunciation })?.title ?? "Israeli"
    }

    private var sourceTitle: String { timesSource == "chabad" ? "Chabad.org (London)" : "Hebcal" }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                NavigationLink { EditProfileScreen() } label: {
                    HStack(spacing: 14) {
                        AvatarView(size: 52)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(userName.isEmpty ? "Add your name" : userName).font(.headline).foregroundStyle(Theme.navy)
                            Text("Edit profile").font(.caption).foregroundStyle(Theme.navy.opacity(0.6))
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.35))
                    }
                    .padding(14)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
                }
                .buttonStyle(.plain)

                section("Appearance", footer: "Night is a dark theme for reading without a bright white page. Zion is blue and white.") {
                    HStack(spacing: 10) {
                        ForEach(AppTheme.allCases) { t in
                            Button { themeRaw = t.rawValue } label: { themeCard(t) }.buttonStyle(.plain)
                        }
                    }
                    .padding(12)
                }

                section("Reading") {
                    VStack(alignment: .leading, spacing: 14) {
                        Toggle(isOn: $vowels) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Hebrew with vowels (nikkud)").foregroundStyle(Theme.navy)
                                Text("Makes the Hebrew easier to read").font(.caption).foregroundStyle(Theme.navy.opacity(0.6))
                            }
                        }
                        .tint(Theme.gold)
                        Text(Hebrew.clean("בְּרֵאשִׁית בָּרָא אֱלֹהִים", vowels: vowels))
                            .font(.system(size: size, design: .serif)).foregroundStyle(Theme.navy)
                            .environment(\.layoutDirection, .rightToLeft)
                            .frame(maxWidth: .infinity)
                        HStack {
                            Image(systemName: "textformat.size.smaller").foregroundStyle(Theme.navy.opacity(0.6))
                            Slider(value: $size, in: 20...40, step: 2).tint(Theme.gold)
                            Image(systemName: "textformat.size.larger").foregroundStyle(Theme.navy.opacity(0.6))
                        }
                    }
                    .padding(16)
                }

                section("Prayer and listening", footer: "Tap play on any prayer, psalm or text to hear the Hebrew. Israeli and Sefardi use the iPhone's Hebrew voice. Ashkenazi and Hasidic are approximate, because the iPhone voice cannot shift vowels.") {
                    NusachPicker(card: false).padding(16)
                    divider
                    menuLine("speaker.wave.2.fill", "Pronunciation", value: pronunciationTitle) {
                        Picker("Pronunciation", selection: $pronunciation) {
                            ForEach(Pronunciation.allCases) { Text($0.title).tag($0.rawValue) }
                        }
                    }
                    divider
                    HStack(spacing: 12) {
                        Image(systemName: "tortoise.fill").foregroundStyle(Theme.navy.opacity(0.6))
                        Slider(value: $speechRate, in: 0.2...0.55).tint(Theme.gold)
                        Image(systemName: "hare.fill").foregroundStyle(Theme.navy.opacity(0.6))
                    }
                    .padding(16)
                }

                section("Location and times", footer: "Chabad.org times apply when your location is London. If they cannot be read, Hebcal times are used.") {
                    Button { showLocation = true } label: {
                        line("mappin.and.ellipse", "Location", value: model.location?.name ?? "Not set")
                    }
                    .buttonStyle(.plain)
                    divider
                    menuLine("function", "Zmanim", value: model.profile.name) {
                        Picker("Zmanim", selection: Binding(
                            get: { model.profile.name },
                            set: { n in if let p = ObservanceProfile.presets.first(where: { $0.name == n }) { model.setProfile(p) } })) {
                            ForEach(ObservanceProfile.presets, id: \.name) { Text($0.name).tag($0.name) }
                        }
                    }
                    divider
                    menuLine("clock.badge.checkmark", "Times from", value: sourceTitle) {
                        Picker("Source", selection: $timesSource) {
                            Text("Hebcal").tag("hebcal")
                            Text("Chabad.org (London)").tag("chabad")
                        }
                    }
                    divider
                    NavigationLink { ExportTimesScreen() } label: {
                        line("calendar.badge.plus", "Export times to calendar")
                    }
                    .buttonStyle(.plain)
                }
                .onChange(of: timesSource) { _, v in
                    SharedStore.timesSource = v
                    Task { await model.refresh(force: true) }
                }

                section("Reminders") {
                    Toggle(isOn: $reminders) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Shabbat reminders").foregroundStyle(Theme.navy)
                            Text("A notice before candle lighting and at Havdalah").font(.caption).foregroundStyle(Theme.navy.opacity(0.6))
                        }
                    }
                    .tint(Theme.gold)
                    .padding(16)
                    .onChange(of: reminders) { _, on in
                        if on { Task { await model.refresh(force: false) } }
                        else { UNUserNotificationCenter.current().removeAllPendingNotificationRequests() }
                    }
                }

                section("Widgets and wallpaper") {
                    NavigationLink { WidgetGuideView() } label: {
                        line("square.grid.2x2.fill", "Widget setup guide")
                    }
                    .buttonStyle(.plain)
                    divider
                    Button {
                        if let w = model.window, let img = WallpaperGenerator.render(window: w, tzid: model.location?.tzid) {
                            UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                            saved = "Saved. Open Photos, tap Share, then Use as Wallpaper."
                        }
                    } label: {
                        line("photo.on.rectangle", "Save Shabbat wallpaper to Photos")
                    }
                    .buttonStyle(.plain)
                }

                section("Streak") {
                    Button { confirmReset = true } label: {
                        line("arrow.counterclockwise", "Reset my streak")
                    }
                    .buttonStyle(.plain)
                }

                section("About") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Ner").font(.headline).foregroundStyle(Theme.navy)
                        Text("A personal, free app for Shabbat times, tefillah, Tehillim and learning.")
                            .font(.subheadline).foregroundStyle(Theme.navy.opacity(0.7))
                        Text("Shabbat times: Hebcal.com (CC BY 4.0). Texts: Sefaria.org.")
                            .font(.caption).foregroundStyle(Theme.navy.opacity(0.6))
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 12)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showLocation) { LocationSheet().environmentObject(model) }
        .confirmationDialog("Reset your streak and session history?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset", role: .destructive) {
                SharedStore.completedDays = []
                model.streak = 0
                model.todayDone = false
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Wallpaper", isPresented: Binding(get: { saved != nil }, set: { if !$0 { saved = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(saved ?? "")
        }
    }

    private func themeCard(_ t: AppTheme) -> some View {
        let bg: Color = t == .night ? Color(red: 0.05, green: 0.07, blue: 0.13) : (t == .zion ? Color(red: 0.93, green: 0.96, blue: 1.0) : Color(red: 0.98, green: 0.97, blue: 0.94))
        let accent: Color = t == .zion ? Color(red: 0.0, green: 0.22, blue: 0.72) : Color(red: 0.77, green: 0.63, blue: 0.25)
        let text: Color = t == .night ? .white : Color(red: 0.04, green: 0.10, blue: 0.20)
        return VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(bg)
                VStack(spacing: 5) {
                    Capsule().fill(accent).frame(width: 34, height: 6)
                    Capsule().fill(text.opacity(0.5)).frame(width: 44, height: 5)
                    Capsule().fill(text.opacity(0.3)).frame(width: 30, height: 5)
                }
            }
            .frame(height: 64)
            Text(t.title).font(.footnote.weight(.semibold)).foregroundStyle(Theme.navy)
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.gold, lineWidth: themeRaw == t.rawValue ? 2.5 : 0))
    }
}
