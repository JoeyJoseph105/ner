import SwiftUI
import UserNotifications

struct ProfileHubOld: View {
    @EnvironmentObject var model: AppModel
    @State private var showQibla = false
    @State private var savedMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    HStack {
                        ScreenTitle(eyebrow: DayInfo.hebrewDate(), title: "Profile")
                        NavigationLink { SettingsScreen() } label: {
                            Image(systemName: "gearshape.fill").font(.title3).foregroundStyle(Theme.navy)
                                .frame(width: 44, height: 44)
                                .background(Theme.card, in: Circle())
                        }
                    }
                    .padding(.top, 6)

                    ProfileAvatarHeader()

                    HStack(spacing: 12) {
                        stat("\(model.streak)", "Day streak")
                        stat("\(SharedStore.completedDays.count)", "Sessions")
                        stat(model.todayDone ? "Done" : "Not yet", "Today")
                    }

                    shabbatCard

                    ProfileExtras()

                    VStack(spacing: 10) {
                        NavigationLink { SettingsScreen() } label: {
                            row("gearshape.fill", "Settings", nil)
                        }
                        NavigationLink { WidgetGuideView() } label: {
                            row("square.grid.2x2.fill", "Widget setup guide", nil)
                        }
                        Button { showQibla = true } label: {
                            row("location.north.line.fill", "Pray toward Jerusalem", nil)
                        }
                        Button {
                            if let w = model.window, let img = WallpaperGenerator.render(window: w, tzid: model.location?.tzid) {
                                UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                                savedMessage = "Saved. Open Photos, tap Share, then Use as Wallpaper."
                            }
                        } label: {
                            row("photo.fill", "Save Shabbat wallpaper to Photos", nil)
                        }
                        if let savedMessage {
                            Text(savedMessage).font(.caption).foregroundStyle(Theme.navy.opacity(0.6))
                        }
                    }
                    .buttonStyle(.plain)

                    Text("Candle lighting and Havdalah times from Hebcal.com (CC BY 4.0). Texts from Sefaria.org.")
                        .font(.caption2).foregroundStyle(Theme.navy.opacity(0.6)).multilineTextAlignment(.center).padding(.top, 6)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationBarHidden(true)
            .fullScreenCover(isPresented: $showQibla) { QiblaView() }
        }
    }

    private var shabbatCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(model.location?.name ?? "Shabbat", systemImage: "moon.stars.fill").font(.headline).foregroundStyle(Theme.onDark)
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

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 22, weight: .bold, design: .rounded)).foregroundStyle(Theme.navy)
                .minimumScaleFactor(0.7).lineLimit(1)
            Text(label).font(.caption2).foregroundStyle(Theme.navy.opacity(0.6))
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
            if let detail { Text(detail).font(.subheadline).foregroundStyle(Theme.navy.opacity(0.6)) }
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.4))
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct SettingsScreenOld: View {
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

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                section("Your profile") {
                    HStack(spacing: 14) {
                        Image(systemName: "person.crop.circle.fill").font(.title2).foregroundStyle(Theme.gold)
                        TextField("Your first name", text: $userName)
                            .foregroundStyle(Theme.navy)
                            .textContentType(.givenName)
                    }
                    .padding(16)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                    Text("Shown in your greeting on the Home screen.")
                        .font(.caption).foregroundStyle(Theme.navy.opacity(0.6))
                }

                section("Appearance") {
                    HStack(spacing: 10) {
                        ForEach(AppTheme.allCases) { t in
                            Button { themeRaw = t.rawValue } label: { themeCard(t) }
                                .buttonStyle(.plain)
                        }
                    }
                    Text("Night is a dark theme for reading without a bright white page. Zion is blue and white.")
                        .font(.caption).foregroundStyle(Theme.navy.opacity(0.6))
                }

                section("Listening") {
                    VStack(alignment: .leading, spacing: 12) {
                        NusachPicker(card: false)
                        HStack {
                            Image(systemName: "speaker.wave.2.fill").foregroundStyle(Theme.gold).frame(width: 28)
                            Text("Pronunciation").foregroundStyle(Theme.navy)
                            Spacer()
                            Picker("Pronunciation", selection: $pronunciation) {
                                ForEach(Pronunciation.allCases) { Text($0.title).tag($0.rawValue) }
                            }
                            .pickerStyle(.menu).tint(Theme.gold)
                        }
                        HStack {
                            Image(systemName: "tortoise.fill").foregroundStyle(Theme.navy.opacity(0.6))
                            Slider(value: $speechRate, in: 0.2...0.55).tint(Theme.gold)
                            Image(systemName: "hare.fill").foregroundStyle(Theme.navy.opacity(0.6))
                        }
                        Text("Tap play on any prayer, psalm or text to hear the Hebrew read aloud. Israeli and Sefardi use the iPhone's Hebrew voice. Ashkenazi and Hasidic are approximate (soft tav as s) because the iPhone voice cannot shift vowels.")
                            .font(.caption).foregroundStyle(Theme.navy.opacity(0.6))
                    }
                    .padding(16)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                }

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
                    HStack(spacing: 14) {
                        Image(systemName: "clock.badge.checkmark").foregroundStyle(Theme.gold).frame(width: 28)
                        Text("Times from").foregroundStyle(Theme.navy)
                        Spacer()
                        Picker("Source", selection: $timesSource) {
                            Text("Hebcal").tag("hebcal")
                            Text("Chabad.org (London)").tag("chabad")
                        }
                        .pickerStyle(.menu).tint(Theme.gold)
                        .onChange(of: timesSource) { _, v in
                            SharedStore.timesSource = v
                            Task { await model.refresh(force: true) }
                        }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 6)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                    Text("Chabad.org times apply when your location is London. If they cannot be read, Hebcal times are used.")
                        .font(.caption).foregroundStyle(Theme.navy.opacity(0.6))
                }

                section("Reading") {
                    VStack(alignment: .leading, spacing: 12) {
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
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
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
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                    .onChange(of: reminders) { _, on in
                        if on { Task { await model.refresh(force: false) } }
                        else { UNUserNotificationCenter.current().removeAllPendingNotificationRequests() }
                    }
                }

                section("Widgets") {
                    NavigationLink { WidgetGuideView() } label: {
                        row("square.grid.2x2.fill", "Widget setup guide", nil)
                    }
                    .buttonStyle(.plain)
                }

                section("Streak") {
                    Button { confirmReset = true } label: {
                        row("arrow.counterclockwise", "Reset my streak", nil)
                    }
                    .buttonStyle(.plain)
                    .confirmationDialog("Reset your streak and session history?", isPresented: $confirmReset, titleVisibility: .visible) {
                        Button("Reset", role: .destructive) {
                            SharedStore.completedDays = []
                            model.streak = 0
                            model.todayDone = false
                        }
                        Button("Cancel", role: .cancel) {}
                    }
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
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                }
            }
            .padding(20)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showLocation) { LocationSheet().environmentObject(model) }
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
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.gold, lineWidth: themeRaw == t.rawValue ? 2.5 : 0))
    }

    private func section<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).font(.caption.weight(.bold)).foregroundStyle(Theme.gold)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func row(_ icon: String, _ title: String, _ detail: String?) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).foregroundStyle(Theme.gold).frame(width: 28)
            Text(title).foregroundStyle(Theme.navy)
            Spacer()
            if let detail { Text(detail).font(.subheadline).foregroundStyle(Theme.navy.opacity(0.6)) }
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(Theme.navy.opacity(0.4))
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
    }
}
