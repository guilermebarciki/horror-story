//
//  NoiseSoundPlayer.swift
//  Horror Story
//
//  Created by Gustavo Kumasawa on 17/05/22.
//

import AVFoundation

class NoiseSoundPlayer {
    private var player: AVAudioPlayer?
    private var shouldBePlaying = false
    static let shared = NoiseSoundPlayer()
    
    private init() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(audioSessionInterrupted(_:)),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )
    }
    
    func startSound() {
        stopBackgroundMusic()
        guard let url = Bundle.main.url(forResource: "ruido", withExtension: "wav"),
              let audioPlayer = try? AVAudioPlayer(contentsOf: url) else {
            return
        }
        player = audioPlayer
        audioPlayer.numberOfLoops = -1
        audioPlayer.volume = 0.03
        audioPlayer.prepareToPlay()
        shouldBePlaying = true
        audioPlayer.play()
    }
    
    func pause() {
        player?.pause()
    }
    
    func resume() {
        guard shouldBePlaying else { return }
        player?.play()
    }
    
    func stopBackgroundMusic() {
        shouldBePlaying = false
        player?.stop()
        player = nil
    }
    
    @objc private func audioSessionInterrupted(_ notification: Notification) {
        guard let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: rawType),
              type == .ended else { return }
        DispatchQueue.main.async { [weak self] in
            self?.resume()
        }
    }
}
