import AVFoundation
import Foundation

enum SoundCue {
    case fire
    case reload
    case hit
    case shieldBreak
    case uiConfirm
    case uiDeny
    case waveStart
    case tagged
}

final class AudioSynth {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var started = false

    init() {
        engine.attach(player)
        let format = AVAudioFormat(standardFormatWithSampleRate: 22_050, channels: 1)!
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.7
    }

    func play(_ cue: SoundCue) {
        startIfNeeded()
        guard let buffer = makeBuffer(for: cue) else { return }
        player.scheduleBuffer(buffer, completionHandler: nil)
        if !player.isPlaying { player.play() }
    }

    private func startIfNeeded() {
        guard !started else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        try? engine.start()
        started = true
    }

    private func makeBuffer(for cue: SoundCue) -> AVAudioPCMBuffer? {
        let sampleRate = 22_050.0
        let spec: (duration: Double, freq: Double, noise: Double, decay: Double)
        switch cue {
        case .fire: spec = (0.09, 880, 0.35, 18)
        case .reload: spec = (0.16, 220, 0.15, 8)
        case .hit: spec = (0.07, 540, 0.2, 22)
        case .shieldBreak: spec = (0.22, 160, 0.45, 7)
        case .uiConfirm: spec = (0.08, 660, 0.05, 14)
        case .uiDeny: spec = (0.10, 140, 0.1, 10)
        case .waveStart: spec = (0.20, 330, 0.08, 6)
        case .tagged: spec = (0.18, 190, 0.25, 9)
        }

        let frames = AVAudioFrameCount(sampleRate * spec.duration)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { return nil }
        buffer.frameLength = frames
        guard let data = buffer.floatChannelData?[0] else { return nil }

        for i in 0..<Int(frames) {
            let t = Double(i) / sampleRate
            let env = exp(-spec.decay * t)
            let tone = sin(2 * Double.pi * spec.freq * t)
            let noise = Double.random(in: -1...1) * spec.noise
            data[i] = Float((tone * (1 - spec.noise) + noise) * env * 0.45)
        }
        return buffer
    }
}
