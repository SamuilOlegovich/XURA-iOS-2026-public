import AVFoundation
import Observation

@Observable
final class AudioManager {
    static let shared = AudioManager()

    private var bgPlayer: AVAudioPlayer?
    private var sfxPlayers: [String: AVAudioPlayer] = [:]
    var isSoundEnabled = UserPrefs.soundEnabled

    func playBackground(_ name: String, loop: Bool = true) {
        guard isSoundEnabled else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return }
        bgPlayer = try? AVAudioPlayer(contentsOf: url)
        bgPlayer?.numberOfLoops = loop ? -1 : 0
        bgPlayer?.volume = 0.5
        bgPlayer?.play()
    }

    func stopBackground() {
        bgPlayer?.stop()
        bgPlayer = nil
    }

    func playSFX(_ name: String) {
        guard isSoundEnabled else { return }
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return }
        let player = try? AVAudioPlayer(contentsOf: url)
        sfxPlayers[name] = player
        player?.play()
    }

    func stopAll() {
        stopBackground()
        sfxPlayers.values.forEach { $0.stop() }
        sfxPlayers.removeAll()
    }
}
