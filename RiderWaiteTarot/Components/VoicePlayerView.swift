import AVFoundation
import SwiftUI

/// 原生 AVPlayer 語音解答播放器（支援 HTTP Range 串流與靜音鍵播放）
struct VoicePlayerView: View {
    let url: URL
    @StateObject private var controller = VoicePlayerController()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Button {
                    HapticManager.lightTap()
                    controller.togglePlay(url: url)
                } label: {
                    ZStack {
                        Circle()
                            .fill(AppTheme.roseAccent)
                            .frame(width: 44, height: 44)
                        Image(systemName: controller.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .offset(x: controller.isPlaying ? 0 : 1.5)
                    }
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Sala 專屬語音解答")
                            .font(.system(size: 13.5, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                        Spacer()
                        Text("\(formatTime(controller.currentTime)) / \(formatTime(controller.duration))")
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundColor(AppTheme.textSecondary)
                    }

                    Slider(
                        value: Binding(
                            get: { controller.currentTime },
                            set: { controller.seek(to: $0) }
                        ),
                        in: 0...max(controller.duration, 1)
                    )
                    .tint(AppTheme.roseAccent)
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.roseTint.opacity(0.65))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(AppTheme.roseSoft.opacity(0.6), lineWidth: 1)
                )
        )
        .onAppear {
            controller.prepare(url: url)
        }
        .onDisappear {
            controller.stop()
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite && !seconds.isNaN && seconds >= 0 else { return "00:00" }
        let total = Int(seconds)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}

@MainActor
private final class VoicePlayerController: ObservableObject {
    @Published var isPlaying = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var loadedURL: URL?

    func prepare(url: URL) {
        guard loadedURL != url else { return }
        stop()
        loadedURL = url

        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)

        let item = AVPlayerItem(url: url)
        let newPlayer = AVPlayer(playerItem: item)
        self.player = newPlayer

        Task {
            if let dur = try? await item.asset.load(.duration) {
                let sec = CMTimeGetSeconds(dur)
                if sec.isFinite && sec > 0 {
                    self.duration = sec
                }
            }
        }

        let interval = CMTime(seconds: 0.25, preferredTimescale: 600)
        timeObserver = newPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor in
                guard let self else { return }
                let sec = CMTimeGetSeconds(time)
                if sec.isFinite { self.currentTime = sec }
                if let itemDur = self.player?.currentItem?.duration {
                    let d = CMTimeGetSeconds(itemDur)
                    if d.isFinite && d > 0 { self.duration = d }
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.isPlaying = false
                self?.currentTime = 0
                self?.player?.seek(to: .zero)
            }
        }
    }

    func togglePlay(url: URL) {
        if loadedURL != url || player == nil {
            prepare(url: url)
        }
        guard let player else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
    }

    func seek(to seconds: Double) {
        currentTime = seconds
        player?.seek(to: CMTime(seconds: seconds, preferredTimescale: 600))
    }

    func stop() {
        player?.pause()
        if let obs = timeObserver {
            player?.removeTimeObserver(obs)
            timeObserver = nil
        }
        if let end = endObserver {
            NotificationCenter.default.removeObserver(end)
            endObserver = nil
        }
        player = nil
        isPlaying = false
        currentTime = 0
        duration = 0
        loadedURL = nil
    }
}
