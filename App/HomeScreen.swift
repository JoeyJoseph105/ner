import SwiftUI

struct HomeScreen: View {
    @EnvironmentObject var model: AppModel
    @State private var showSession = false
    @State private var showQibla = false
    @State private var showMoments = false
    @State private var banner: String?
    @AppStorage("userName") private var userName = ""
    @AppStorage("theme") private var themeRaw = "classic"

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    if themeRaw == "zion" { zionBanner }
                    heroCard
                    shabbatCard
                    weekCard
                    PlanLinks()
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
            .overlay(alignment: .top) {
                if let banner {
                    Label(banner, systemImage: "flame.fill")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 18).padding(.vertical, 12)
                        .background(Theme.gold, in: Capsule())
                        .shadow(radius: 8, y: 3)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .fullScreenCover(isPresented: $showSession) {
                SessionView(steps: SessionBuilder.morning()).environmentObject(model)
            }
            .fullScreenCover(isPresented: $showQibla) { QiblaView() }
            .fullScreenCover(isPresented: $showMoments) { MomentsView() }
            .onChange(of: showSession) { _, open in
                if !open && model.todayDone { celebrate() }
            }
            .navigationBarHidden(true)
        }
    }

    private func celebrate() {
        let n = model.streak
        withAnimation { banner = n == 1 ? "1 day streak. Great start!" : "\(n) day streak. Keep going!" }
        Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            withAnimation { banner = nil }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(DayInfo.hebrewDate()).font(.caption.weight(.semibold)).foregroundStyle(Theme.gold)
            Text(userName.isEmpty ? DayInfo.greeting() : "\(DayInfo.greeting()), \(userName)").font(Theme.serif(34, weight: .bold)).foregroundStyle(Theme.navy)
        }
        .padding(.top, 6)
    }

    private var zionBanner: some View {
        let blue = Color(red: 0.0, green: 0.22, blue: 0.72)
        return ZStack {
            Color.white
            VStack(spacing: 0) {
                Rectangle().fill(blue).frame(height: 12)
                Spacer()
                Rectangle().fill(blue).frame(height: 12)
            }
            .padding(.vertical, 12)
            HStack(spacing: 10) {
                Text("✡").font(.system(size: 40)).foregroundStyle(blue)
                Text("עם ישראל חי").font(.system(size: 22, weight: .bold, design: .serif)).foregroundStyle(blue)
            }
            .padding(.horizontal, 14)
            .background(Color.white)
        }
        .frame(height: 84)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(blue.opacity(0.2), lineWidth: 1))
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
                    Image(systemName: "moon.stars.fill").font(.title).foregroundStyle(Theme.onDark)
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
            Label(title, systemImage: icon).font(.caption).foregroundStyle(Theme.onDark)
            Text(time).font(.system(size: 30, weight: .semibold, design: .rounded)).foregroundStyle(.white)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
    }

    private var weekDays: [Date] {
        var cal = Calendar.current
        cal.firstWeekday = 2
        guard let start = cal.dateInterval(of: .weekOfYear, for: Date())?.start else { return [] }
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }

    private var weekCard: some View {
        let done = Set(SharedStore.completedDays)
        let todayKey = DayInfo.key(Date())
        let ink = Theme.navy.opacity(0.6)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "flame.fill").foregroundStyle(Theme.gold)
                Text("\(model.streak) day streak").font(.headline).foregroundStyle(Theme.navy)
                Spacer()
                if !model.todayDone {
                    Button("Mark today done") {
                        model.completeToday()
                        celebrate()
                    }
                    .font(.caption.weight(.semibold)).foregroundStyle(Theme.gold)
                }
            }
            HStack {
                ForEach(weekDays, id: \.self) { d in
                    let key = DayInfo.key(d)
                    let isDone = done.contains(key)
                    VStack(spacing: 6) {
                        Text(d, format: .dateTime.weekday(.narrow)).font(.caption.weight(.semibold)).foregroundStyle(ink)
                        ZStack {
                            Circle().fill(isDone ? Theme.gold : Theme.navy.opacity(0.08))
                            if key == todayKey && !isDone {
                                Circle().stroke(Theme.gold, lineWidth: 2)
                            }
                            if isDone {
                                Image(systemName: "checkmark").font(.caption.weight(.bold)).foregroundStyle(.white)
                            } else {
                                Text(d, format: .dateTime.day()).font(.caption.weight(.medium)).foregroundStyle(ink)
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
