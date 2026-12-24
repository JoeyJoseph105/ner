import SwiftUI
import AVFoundation

// MARK: - Pronunciation

enum Pronunciation: String, CaseIterable, Identifiable {
    case israeli, sefardi, ashkenazi, hasidic
    var id: String { rawValue }
    var title: String {
        switch self {
        case .israeli: return "Israeli"
        case .sefardi: return "Sefardi"
        case .ashkenazi: return "Ashkenazi"
        case .hasidic: return "Hasidic"
        }
    }

    static var current: Pronunciation {
        Pronunciation(rawValue: UserDefaults.standard.string(forKey: "pronunciation") ?? "") ?? .israeli
    }

    /// Apple's Hebrew voice speaks modern Israeli Hebrew, which is also the Sefardi reading.
    /// For Ashkenazi and Hasidic we change the spelling so the voice says "s" for a soft tav ("Shabbos").
    /// Vowel shifts (kamatz as "o") are not possible with this voice, so those two are approximate.
    func respell(_ s: String) -> String {
        guard self == .ashkenazi || self == .hasidic else { return s }
        let chars = Array(s.unicodeScalars)
        var out = String.UnicodeScalarView()
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if c == "\u{05EA}" {
                var hasDagesh = false
                var j = i + 1
                while j < chars.count, (0x05B0...0x05C7).contains(chars[j].value) {
                    if chars[j] == "\u{05BC}" { hasDagesh = true }
                    j += 1
                }
                out.append(hasDagesh ? c : "\u{05E1}")
            } else {
                out.append(c)
            }
            i += 1
        }
        return String(out)
    }
}

// MARK: - Speech

@MainActor
final class SpeechReader: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var isSpeaking = false
    @Published var current: Int?
    @Published var missingVoice = false

    private let synth = AVSpeechSynthesizer()
    private var pendingIndex: [ObjectIdentifier: Int] = [:]

    override init() {
        super.init()
        synth.delegate = self
    }

    func toggle(verses: [String], rate: Double) {
        if isSpeaking { stop(); return }
        start(verses: verses, rate: rate, from: 0)
    }

    func start(verses: [String], rate: Double, from index: Int) {
        stop()
        let voice = AVSpeechSynthesisVoice(language: "he-IL")
        missingVoice = (voice == nil)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        let style = Pronunciation.current
        for (i, v) in verses.enumerated() where i >= index {
            let text = style.respell(Hebrew.clean(v, vowels: false))
            if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
            let u = AVSpeechUtterance(string: text)
            u.voice = voice
            u.rate = Float(min(max(rate, 0.1), 0.6))
            u.postUtteranceDelay = 0.35
            pendingIndex[ObjectIdentifier(u)] = i
            synth.speak(u)
        }
        isSpeaking = true
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
        pendingIndex.removeAll()
        isSpeaking = false
        current = nil
    }

    nonisolated func speechSynthesizer(_ s: AVSpeechSynthesizer, didStart u: AVSpeechUtterance) {
        let id = ObjectIdentifier(u)
        Task { @MainActor in self.current = self.pendingIndex[id] }
    }

    nonisolated func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) {
        let id = ObjectIdentifier(u)
        Task { @MainActor in
            self.pendingIndex[id] = nil
            if self.pendingIndex.isEmpty { self.isSpeaking = false; self.current = nil }
        }
    }
}

// MARK: - Streak credit for scrolling

struct ScrollCreditKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

/// Place at the top of a ScrollView's content.
struct ScrollCreditMarker: View {
    var body: some View {
        GeometryReader { g in
            Color.clear.preference(key: ScrollCreditKey.self, value: g.frame(in: .named("scrollCredit")).minY)
        }
        .frame(height: 0)
    }
}

private struct ScrollCreditModifier: ViewModifier {
    @EnvironmentObject var model: AppModel
    @State private var first: CGFloat?

    func body(content: Content) -> some View {
        content
            .coordinateSpace(name: "scrollCredit")
            .onPreferenceChange(ScrollCreditKey.self) { y in
                guard !model.todayDone else { return }
                if let f = first {
                    if abs(y - f) > 220 { model.completeToday() }
                } else {
                    first = y
                }
            }
    }
}

extension View {
    /// Counts today toward the streak once the reader has scrolled through some text.
    func creditsStreakOnScroll() -> some View { modifier(ScrollCreditModifier()) }
}
