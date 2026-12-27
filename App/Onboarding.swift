import SwiftUI

/// Shows the welcome flow once, then the main app.
struct OnboardingGate: View {
    @AppStorage("onboarded") private var onboarded = false
    var body: some View {
        if onboarded { RootView() } else { OnboardingView { onboarded = true } }
    }
}

struct Interest: Identifiable, Hashable {
    let id: String
    let title: String
    let he: String
    let icon: String
    static let all: [Interest] = [
        Interest(id: "shabbat", title: "Shabbat times", he: "זמני שבת", icon: "flame"),
        Interest(id: "davening", title: "Daily prayer", he: "תפילה", icon: "book.closed"),
        Interest(id: "tehillim", title: "Tehillim", he: "תהילים", icon: "heart.text.square"),
        Interest(id: "learning", title: "Learning Torah", he: "לימוד תורה", icon: "lightbulb"),
        Interest(id: "chagim", title: "Chagim and calendar", he: "חגים", icon: "calendar"),
        Interest(id: "reconnect", title: "Reconnecting at my own pace", he: "לחזור בנחת", icon: "sparkles")
    ]
}

struct OnboardingView: View {
    var finish: () -> Void
    @AppStorage("userName") private var userName = ""
    @AppStorage("userEmail") private var userEmail = ""
    @AppStorage("interests") private var interestsRaw = ""
    @State private var step = 0
    @State private var picked: Set<String> = []
    @State private var name = ""
    @State private var email = ""
    @FocusState private var focused: Bool

    private var emailOK: Bool {
        let e = email.trimmingCharacters(in: .whitespaces)
        return e.isEmpty || (e.contains("@") && e.contains(".") && !e.contains(" "))
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.navy, Theme.navy.opacity(0.85), Theme.gold.opacity(0.55)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    ForEach(0..<4) { i in
                        Capsule().fill(i <= step ? Theme.gold : Color.white.opacity(0.25))
                            .frame(height: 4)
                    }
                }
                .padding(.horizontal, 28).padding(.top, 12)

                TabView(selection: $step) {
                    welcome.tag(0)
                    interests.tag(1)
                    nameStep.tag(2)
                    emailStep.tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: step)

                footer
            }
        }
        .onAppear { name = userName; email = userEmail; picked = Set(interestsRaw.split(separator: ",").map(String.init)) }
    }

    private var welcome: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "flame.fill").font(.system(size: 64)).foregroundStyle(Theme.gold)
            Text("Ner · נר").font(.system(size: 44, weight: .semibold, design: .serif)).foregroundStyle(.white)
            Text("A calm, simple way back to Shabbat, prayer and learning. No pressure, at your own pace.")
                .font(.title3).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.85))
                .padding(.horizontal, 32)
            Spacer()
            Text("Free. No ads. Everything you enter stays on this phone.")
                .font(.footnote).foregroundStyle(.white.opacity(0.7)).padding(.bottom, 8)
        }
    }

    private var interests: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("What would you like to use Ner for?").font(.system(size: 28, weight: .semibold, design: .serif)).foregroundStyle(.white)
                Text("Pick as many as you like.").foregroundStyle(.white.opacity(0.75))
                ForEach(Interest.all) { item in
                    let on = picked.contains(item.id)
                    Button {
                        if on { picked.remove(item.id) } else { picked.insert(item.id) }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: item.icon).font(.title3).frame(width: 30)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title).font(.headline)
                                Text(item.he).font(.subheadline).opacity(0.7)
                            }
                            Spacer()
                            Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title3)
                        }
                        .padding(16)
                        .foregroundStyle(on ? Theme.navy : .white)
                        .background(on ? Theme.gold : Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(24)
        }
    }

    private var nameStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            Text("What should we call you?").font(.system(size: 28, weight: .semibold, design: .serif)).foregroundStyle(.white)
            Text("Used for your greeting on the Home screen.").foregroundStyle(.white.opacity(0.75))
            TextField("", text: $name, prompt: Text("First name").foregroundColor(.white.opacity(0.5)))
                .textContentType(.givenName).autocorrectionDisabled().focused($focused)
                .font(.title3).foregroundStyle(.white).padding(16)
                .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            Spacer(); Spacer()
        }
        .padding(24)
    }

    private var emailStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            Text("Your email (optional)").font(.system(size: 28, weight: .semibold, design: .serif)).foregroundStyle(.white)
            Text("Saved only on this phone, so feedback and issue reports can include it. We never send it anywhere.")
                .foregroundStyle(.white.opacity(0.75))
            TextField("", text: $email, prompt: Text("name@example.com").foregroundColor(.white.opacity(0.5)))
                .keyboardType(.emailAddress).textContentType(.emailAddress).textInputAutocapitalization(.never)
                .autocorrectionDisabled().focused($focused)
                .font(.title3).foregroundStyle(.white).padding(16)
                .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            if !emailOK { Text("That email doesn't look right.").font(.footnote).foregroundStyle(Theme.gold) }
            Spacer(); Spacer()
        }
        .padding(24)
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Button {
                focused = false
                if step < 3 { step += 1 } else { save() }
            } label: {
                Text(step == 0 ? "Get started" : (step == 3 ? "Start using Ner" : "Continue"))
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                    .foregroundStyle(Theme.navy)
                    .background(Theme.gold, in: Capsule())
            }
            .disabled(step == 3 && !emailOK)
            if step > 0 {
                Button(step == 3 ? "Skip" : (step == 2 ? "Skip" : "Skip for now")) {
                    focused = false
                    if step < 3 { step += 1 } else { email = ""; save() }
                }
                .font(.subheadline).foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(.horizontal, 24).padding(.bottom, 20)
    }

    private func save() {
        userName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        userEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        interestsRaw = picked.sorted().joined(separator: ",")
        finish()
    }
}
