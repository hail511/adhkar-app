import Foundation
import AVFoundation

/// تشغيل أذكار الصباح والمساء بصوت الشيخ مشاري راشد العفاسي
/// (إصدار أذكار اليوم والليلة 1425، ملف مستقل لكل ذكر، يُبث مباشرة).
/// الانتقال سريع: يُحمَّل المقطع التالي مسبقًا، وزر التالي/السابق يوقف الحالي
/// ويشغّل الجديد فورًا، والتشغيل المتتابع ينتقل للذكر التالي عند انتهاء الصوت.
final class AdhkarPlayer: NSObject, ObservableObject {
    static let shared = AdhkarPlayer()

    @Published var playingKey: String?      // "morning-3" / "evening-5" / "dua"
    @Published var sequential = false       // تشغيل متتابع
    var onAdvance: (() -> Void)?            // يُستدعى عند انتهاء مقطع في وضع المتتابع

    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?
    private var preloaded: [String: AVPlayerItem] = [:]
    private let synth = AVSpeechSynthesizer()

    static func audioURL(kind: String, track: Int) -> URL? {
        if kind == "morning" {
            return URL(string: "https://archive.org/download/azkar-al-sabah-1425/8-azkar-al-sabah-1425-\(track).mp3")
        } else {
            let file = track == 1 ? "1-ayat-al-kursy" : "\(track)"
            return URL(string: "https://archive.org/download/azkar-al-masa-1425/9-azkar-al-masa-1425-\(file).mp3")
        }
    }

    /// تحميل مسبق للمقطع حتى يبدأ فورًا عند الانتقال إليه
    func preload(kind: String, track: Int) {
        let key = "\(kind)-\(track)"
        guard preloaded[key] == nil, let url = Self.audioURL(kind: kind, track: track) else { return }
        let item = AVPlayerItem(url: url)
        item.preferredForwardBufferDuration = 5
        preloaded[key] = item
        if preloaded.count > 4 { preloaded.removeValue(forKey: preloaded.keys.first!) }
    }

    func toggle(kind: String, track: Int) {
        let key = "\(kind)-\(track)"
        if playingKey == key { stop(); return }
        play(kind: kind, track: track)
    }

    func play(kind: String, track: Int) {
        let key = "\(kind)-\(track)"
        synth.stopSpeaking(at: .immediate)
        guard let url = Self.audioURL(kind: kind, track: track) else { return }
        let item = preloaded.removeValue(forKey: key) ?? AVPlayerItem(url: url)
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.playingKey = nil
            if self.sequential { self.onAdvance?() }
        }
        if player == nil {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try? AVAudioSession.sharedInstance().setActive(true)
            player = AVPlayer(playerItem: item)
        } else {
            player?.replaceCurrentItem(with: item)   // انتقال فوري بدون فجوة
        }
        player?.play()
        playingKey = key
    }

    func stop() {
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        synth.stopSpeaking(at: .immediate)
        playingKey = nil
    }

    var isPlaying: Bool { playingKey != nil }

    /// الأدعية: لا يوجد تسجيل شيخ لكل دعاء، فيُستخدم النطق العربي
    func speakDua(_ text: String) {
        if playingKey == "dua" { stop(); return }
        stop()
        let clean = text.replacingOccurrences(of: "﴿", with: "")
            .replacingOccurrences(of: "﴾", with: "")
        let utterance = AVSpeechUtterance(string: clean)
        utterance.voice = AVSpeechSynthesisVoice(language: "ar-SA")
        utterance.rate = 0.45
        playingKey = "dua"
        synth.delegate = self
        synth.speak(utterance)
    }
}

extension AdhkarPlayer: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            if self.playingKey == "dua" { self.playingKey = nil }
            if self.sequential { self.onAdvance?() }
        }
    }
}
