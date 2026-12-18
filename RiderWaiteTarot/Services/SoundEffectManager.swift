import AVFoundation
import Foundation

/// 輕量級塔羅儀式音效管理器（紙牌輕觸、洗牌、揭曉風鈴、拆封火漆信；支援一鍵靜音）
@MainActor
final class SoundEffectManager: ObservableObject {
    static let shared = SoundEffectManager()

    @Published var isSoundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isSoundEnabled, forKey: soundKey)
        }
    }

    private let soundKey = "sala_ritual_sound_enabled_v1"
    private var players: [String: AVAudioPlayer] = [:]

    private init() {
        if UserDefaults.standard.object(forKey: soundKey) == nil {
            self.isSoundEnabled = true
        } else {
            self.isSoundEnabled = UserDefaults.standard.bool(forKey: soundKey)
        }
    }

    func playTick() { play(named: "card_tick", volume: 0.45) }
    func playShuffle() { play(named: "card_shuffle", volume: 0.55) }
    func playChime() { play(named: "card_chime", volume: 0.65) }
    func playWaxSeal() { play(named: "wax_seal", volume: 0.70) }

    private func play(named name: String, volume: Float) {
        guard isSoundEnabled else { return }
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif

        if let existing = players[name] {
            existing.currentTime = 0
            existing.volume = volume
            existing.play()
            return
        }

        let url = Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds")
            ?? Bundle.main.url(forResource: name, withExtension: "wav")
        guard let soundURL = url, let player = try? AVAudioPlayer(contentsOf: soundURL) else {
            return
        }
        player.volume = volume
        player.prepareToPlay()
        player.play()
        players[name] = player
    }
}
