import AVFoundation
import Foundation

@MainActor
final class AdventureAudio {
    private var player: AVAudioPlayer?

    func stop() {
        player?.stop()
        player = nil
    }

    @discardableResult
    func play(_ clip: String) -> TimeInterval {
        stop()
        guard let url = Bundle.main.url(forResource: clip, withExtension: "aiff", subdirectory: "Audio")
                ?? Bundle.main.url(forResource: clip, withExtension: "aiff") else { return 0 }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
            let next = try AVAudioPlayer(contentsOf: url)
            next.play()
            player = next
            return next.duration
        } catch {
            return 0
        }
    }
}
