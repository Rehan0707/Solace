import AVFoundation
import Combine


final class AmbientAudioManager: ObservableObject {

    static let shared = AmbientAudioManager()

    private var player: AVAudioPlayer?
    private var isPlaying = false

    private init() {
        observeAudioInterruptions()
    }



    func start(track: String = "sun_session") {
        if isPlaying {
             // If already playing, stop the current one first.
             // We pass true to indicate it's a transition.
             stop(fadeOutDuration: 0.5, isTransitioning: true)
        }

        guard let url = Bundle.module.url(
            forResource: track,
            withExtension: "m4a"
        ) else {
            print("❌ \(track).m4a not found in bundle")
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, options: [.mixWithOthers])
            try session.setActive(true)

            let audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer.numberOfLoops = -1
            audioPlayer.volume = 0.0
            audioPlayer.prepareToPlay()
            audioPlayer.play()

            player = audioPlayer
            isPlaying = true

            fadeIn()

        } catch {
            print("❌ Audio error:", error.localizedDescription)
        }
    }

    func stop(fadeOutDuration: TimeInterval = 2.0, isTransitioning: Bool = false) {
        guard let currentPlayer = player else { 
            isPlaying = false
            return 
        }

        fadeOut(duration: fadeOutDuration) { [weak self] in
            // Only clear if this is still the player we were stopping
            if self?.player === currentPlayer {
                currentPlayer.stop()
                if !isTransitioning {
                    self?.player = nil
                    self?.isPlaying = false
                }
            } else {
                // Different player is now active, just stop the old one
                currentPlayer.stop()
            }
        }
    }


    private func fadeIn() {
        player?.setVolume(0.35, fadeDuration: 2.5)
    }

    private func fadeOut(duration: TimeInterval, completion: @escaping () -> Void) {
        player?.setVolume(0.0, fadeDuration: duration)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            completion()
        }
    }

  

    private func observeAudioInterruptions() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )
    }

    @objc private func handleInterruption(notification: Notification) {
        guard
            let info = notification.userInfo,
            let typeValue = info[AVAudioSessionInterruptionTypeKey] as? UInt,
            let type = AVAudioSession.InterruptionType(rawValue: typeValue)
        else { return }

        switch type {
        case .began:
            // System took audio focus
            break

        case .ended:
            // Resume ONLY if we were playing
            if isPlaying {
                start()
            }

        @unknown default:
            break
        }
    }
}
