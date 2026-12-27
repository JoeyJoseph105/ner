import SwiftUI
import PhotosUI

/// Shows the welcome flow once, then the main app.
struct OnboardingGate: View {
    @AppStorage("onboardedV2") private var onboarded = false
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

/// Fixed colours so the welcome flow reads the same in every theme.
private enum OB {
    static let navy = Color(red: 0.05, green: 0.08, blue: 0.16)
    static let navy2 = Color(red: 0.10, green: 0.15, blue: 0.28)
    static let gold = Color(red: 0.84, green: 0.68, blue: 0.27)
    static let field = Color.white.opacity(0.10)
    static let soft = Color.white.opacity(0.72)
}

private func containsHebrew(_ s: String) -> Bool {
    s.unicodeScalars.contains { (0x0590...0x05FF).contains($0.value) }
}

struct OnboardingView: View {
    var finish: () -> Void
    @AppStorage("userName") private var userName = ""
    @AppStorage("userEmail") private var userEmail = ""
    @AppStorage("interests") private var interestsRaw = ""
    @AppStorage("avatarVersion") private var avatarVersion = 0
    @State private var step = 0
    @State private var picked: Set<String> = []
    @State private var name = ""
    @State private var email = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var photo: UIImage?
    @FocusState private var focused: Bool

    private var emailOK: Bool {
        let e = email.trimmingCharacters(in: .whitespaces)
        return e.isEmpty || (e.contains("@") && e.contains(".") && !e.contains(" "))
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [OB.navy, OB.navy2, OB.gold.opacity(0.45)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    ForEach(0..<4) { i in
                        Capsule().fill(i <= step ? OB.gold : Color.white.opacity(0.22)).frame(height: 4)
                    }
                }
                .padding(.horizontal, 28).padding(.top, 12)

                TabView(selection: $step) {
                    welcome.tag(0)
                    interests.tag(1)
                    aboutYou.tag(2)
                    emailStep.tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: step)

                footer
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .preferredColorScheme(.dark)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
                    photo = img
                }
            }
        }
    }

    private func title(_ s: String) -> some View {
        Text(s).font(.system(size: 30, weight: .semibold, design: .serif)).foregroundStyle(.white)
    }

    private var welcome: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "flame.fill").font(.system(size: 64)).foregroundStyle(OB.gold)
            Text("Ner · נר").font(.system(size: 46, weight: .semibold, design: .serif)).foregroundStyle(.white)
            Text("A calm, simple way back to Shabbat, prayer and learning. No pressure, at your own pace.")
                .font(.title3).multilineTextAlignment(.center).foregroundStyle(OB.soft)
                .padding(.horizontal, 32)
            Spacer()
            Text("Free. No ads. Everything you enter stays on this phone.")
                .font(.footnote).foregroundStyle(OB.soft).padding(.bottom, 8)
        }
    }

    private var interests: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                title("What would you like to use Ner for?")
                Text("Pick as many as you like.").foregroundStyle(OB.soft)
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
                        .foregroundStyle(on ? OB.navy : .white)
                        .background(on ? OB.gold : OB.field, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(24)
        }
    }

    private var aboutYou: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                title("About you")
                Text("Add a photo and your name. Both are optional and stay on this phone.").foregroundStyle(OB.soft)

                PhotosPicker(selection: $photoItem, matching: .images) {
                    ZStack(alignment: .bottomTrailing) {
                        Group {
                            if let photo {
                                Image(uiImage: photo).resizable().scaledToFill()
                            } else {
                                ZStack {
                                    OB.field
                                    Image(systemName: "person.fill").font(.system(size: 52)).foregroundStyle(OB.soft)
                                }
                            }
                        }
                        .frame(width: 128, height: 128)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(OB.gold, lineWidth: 2))
                        Image(systemName: photo == nil ? "plus" : "pencil")
                            .font(.footnote.weight(.bold)).foregroundStyle(OB.navy)
                            .frame(width: 36, height: 36).background(OB.gold, in: Circle())
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                Text(photo == nil ? "Add profile photo" : "Change photo")
                    .font(.subheadline).foregroundStyle(OB.gold).frame(maxWidth: .infinity)

                TextField("", text: $name, prompt: Text("Full Name").foregroundColor(.white.opacity(0.45)))
                    .textContentType(.name).autocorrectionDisabled().focused($focused)
                    .multilineTextAlignment(containsHebrew(name) ? .trailing : .leading)
                    .font(.title3).foregroundStyle(.white).padding(16)
                    .background(OB.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .padding(24)
        }
    }

    private var emailStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            title("Your email (optional)")
            Text("Saved only on this phone, so feedback and issue reports can include it. We never send it anywhere.")
                .foregroundStyle(OB.soft)
            TextField("", text: $email, prompt: Text("Email address").foregroundColor(.white.opacity(0.45)))
                .keyboardType(.emailAddress).textContentType(.emailAddress).textInputAutocapitalization(.never)
                .autocorrectionDisabled().focused($focused)
                .multilineTextAlignment(.leading)
                .font(.title3).foregroundStyle(.white).padding(16)
                .background(OB.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            if !emailOK { Text("That email doesn't look right.").font(.footnote).foregroundStyle(OB.gold) }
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
                    .foregroundStyle(OB.navy)
                    .background(OB.gold, in: Capsule())
            }
            .disabled(step == 3 && !emailOK)
            if step > 0 {
                Button("Skip") {
                    focused = false
                    if step < 3 { step += 1 } else { email = ""; save() }
                }
                .font(.subheadline).foregroundStyle(OB.soft)
            }
        }
        .padding(.horizontal, 24).padding(.bottom, 20)
    }

    private func save() {
        userName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        userEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        interestsRaw = picked.sorted().joined(separator: ",")
        if let photo, let data = photo.jpegData(compressionQuality: 0.9) {
            _ = AvatarStore.save(data)
        } else {
            AvatarStore.remove()
        }
        avatarVersion += 1
        finish()
    }
}
