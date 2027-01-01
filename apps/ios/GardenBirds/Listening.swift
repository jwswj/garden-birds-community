import AVFoundation
import SwiftUI

private enum BirdAudio {
    // Both spoken names and tapped recordings should use the media volume,
    // even if the phone's ringer is silenced.
    static func configure() throws {
        let session = AVAudioSession.sharedInstance()
        if session.category != .playback {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        }
    }
}

@MainActor
final class Listening: ObservableObject {
    @Published private(set) var loading: Int?
    @Published private(set) var playing: Int?
    @Published private(set) var progress: Double = 0
    @Published private(set) var failed: Int?
    private var playback: Task<Void, Never>?
    private let speaker = AVSpeechSynthesizer()

    func say(_ name: String) {
        stop()
        try? BirdAudio.configure()
        speaker.usesApplicationAudioSession = true
        let utterance = AVSpeechUtterance(string: name)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-AU")
        utterance.rate = 0.43
        speaker.speak(utterance)
    }

    func toggle(_ clip: Recording, audio: Data? = nil) {
        let isCurrent = playing == clip.id || loading == clip.id
        stop()
        guard !isCurrent else { return }
        loading = clip.id
        playback = Task { [weak self] in
            do {
                let data: Data
                if let audio { data = audio }
                else { data = try await BirdNET.home.audio(clip) }
                try Task.checkCancellation()
                try await ClipPlayer().play(data) { [weak self] fraction in
                    guard let self, !Task.isCancelled else { return }
                    if self.loading != nil {
                        self.loading = nil
                        self.playing = clip.id
                    }
                    self.progress = fraction
                }
                try Task.checkCancellation()
                self?.loading = nil
                self?.playing = nil
            } catch {
                guard !Task.isCancelled else { return }
                self?.loading = nil
                self?.failed = clip.id
            }
        }
    }

    func stop() {
        playback?.cancel()
        playback = nil
        speaker.stopSpeaking(at: .immediate)
        playing = nil
        loading = nil
        progress = 0
        failed = nil
    }
}

// Audio session activation and decoding can block. Keep both off the main actor.
actor ClipPlayer {
    func play(_ data: Data, volume: Float = 1,
              progress: @MainActor (Double) -> Void) async throws {
        try Task.checkCancellation()
        try BirdAudio.configure()
        let player = try AVAudioPlayer(data: data)
        player.volume = volume
        try Task.checkCancellation()
        guard player.play() else { throw URLError(.cannotDecodeContentData) }
        defer { player.stop() }
        while player.isPlaying {
            try Task.checkCancellation()
            await progress(player.currentTime / max(player.duration, 0.1))
            try await Task.sleep(for: .milliseconds(100))
        }
    }
}
