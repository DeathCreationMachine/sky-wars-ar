import CoreHaptics
import UIKit

final class HapticsService {
    var enabled = true
    private var engine: CHHapticEngine?

    init() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        try? engine?.start()
    }

    func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard enabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }

    func fire() {
        guard enabled else { return }
        tap(.medium)
        pulse(intensity: 0.7, sharpness: 0.8, duration: 0.06)
    }

    func hit() {
        guard enabled else { return }
        tap(.heavy)
        pulse(intensity: 1.0, sharpness: 0.4, duration: 0.12)
    }

    private func pulse(intensity: Float, sharpness: Float, duration: TimeInterval) {
        guard let engine else { return }
        let intensityParam = CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity)
        let sharpnessParam = CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
        let event = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [intensityParam, sharpnessParam],
            relativeTime: 0,
            duration: duration
        )
        guard let pattern = try? CHHapticPattern(events: [event], parameters: []),
              let player = try? engine.makePlayer(with: pattern) else { return }
        try? player.start(atTime: 0)
    }
}
