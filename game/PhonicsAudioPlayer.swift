import AVFoundation
import Foundation

@MainActor
final class PhonicsAudioPlayer {
    private static let demonstrationRate: Float = 0.85
    private let speech = AVSpeechSynthesizer()
    private var player: AVAudioPlayer?
    private lazy var americanFemaleVoice: AVSpeechSynthesisVoice? = {
        let available = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language == "en-US" && $0.gender == .female
        }
        let preferred = available.filter { $0.name.hasPrefix("Ava") || $0.name.hasPrefix("Samantha") }
        return (preferred.isEmpty ? available : preferred).max { $0.quality.rawValue < $1.quality.rawValue }
            ?? AVSpeechSynthesisVoice(language: "en-US")
    }()

    func stop() {
        player?.stop()
        player = nil
        if speech.isSpeaking { speech.stopSpeaking(at: .immediate) }
    }

    @discardableResult
    func start(_ id: String) -> TimeInterval {
        stop()
        for ext in ["aiff", "wav"] {
            guard let url = Bundle.main.url(forResource: id, withExtension: ext, subdirectory: "PhonicsAudio")
                    ?? Bundle.main.url(forResource: id, withExtension: ext) else { continue }
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
                let playback = try AVAudioPlayer(contentsOf: url)
                if id.hasPrefix("phonic-demo-") || id.hasPrefix("phonic-word-") || id.hasPrefix("phonic-slow-") {
                    playback.enableRate = true
                    playback.rate = Self.demonstrationRate
                }
                guard playback.play() else { return 0 }
                player = playback
                return playback.duration / Double(playback.rate)
            } catch {
                return 0
            }
        }
        return 0
    }

    func clip(_ id: String) async throws {
        try Task.checkCancellation()
        let duration = start(id)
        try await Task.sleep(for: .seconds(duration))
    }

    func word(_ value: String) async throws {
        try Task.checkCancellation()
        if PhonicsWords.recorded.contains(value) {
            try await clip("phonic-word-\(value)")
        } else {
            stop()
            try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
            let phrase = AVSpeechUtterance(string: value)
            phrase.voice = americanFemaleVoice
            phrase.rate = 0.46 * Self.demonstrationRate
            speech.speak(phrase)
            try await Task.sleep(for: .milliseconds(100))
            while speech.isSpeaking { try await Task.sleep(for: .milliseconds(35)) }
        }
    }
}
