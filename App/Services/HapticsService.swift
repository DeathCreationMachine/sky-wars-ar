import CoreHaptics
import UIKit

enum HapticPatternKind {
    case fire
    case crit
    case shieldHit
    case explosion
    case playerHit
    case reload
    case bossWarning
    case uiTap
}

@MainActor
final class HapticsService {
    var enabled: Bool = true
    private var engine: CHHapticEngine?

    init() {
        prepareEngine()
    }

    private func prepareEngine() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let newEngine = try CHHapticEngine()
            newEngine.resetHandler = { [weak self] in
                Task { @MainActor in
                    try? self?.engine?.start()
                }
            }
            try newEngine.start()
            self.engine = newEngine
        } catch {
            self.engine = nil
        }
    }

    func play(_ kind: HapticPatternKind) {
        guard enabled else { return }
        if let engine, CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            if let pattern = makePattern(for: kind) {
                do {
                    try engine.start()
                    let player = try engine.makePlayer(with: pattern)
                    try player.start(atTime: 0)
                    return
                } catch {}
            }
        }
        fallbackImpact(for: kind)
    }

    private func makePattern(for kind: HapticPatternKind) -> CHHapticPattern? {
        let events: [CHHapticEvent]
        switch kind {
        case .fire:
            events = [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.72),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85)
                    ],
                    relativeTime: 0
                )
            ]
        case .crit:
            events = [
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.95),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 1.0)
                ], relativeTime: 0),
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.80),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
                ], relativeTime: 0.06)
            ]
        case .shieldHit:
            events = [
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.65),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.55)
                ], relativeTime: 0)
            ]
        case .explosion:
            events = [
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.45)
                ], relativeTime: 0),
                CHHapticEvent(eventType: .hapticContinuous, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.75),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.25)
                ], relativeTime: 0.03, duration: 0.24)
            ]
        case .playerHit:
            events = [
                CHHapticEvent(eventType: .hapticContinuous, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.90),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.30)
                ], relativeTime: 0, duration: 0.18)
            ]
        case .reload:
            events = [
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.45),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.7)
                ], relativeTime: 0),
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.70),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
                ], relativeTime: 0.18)
            ]
        case .bossWarning:
            events = [
                CHHapticEvent(eventType: .hapticContinuous, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.85),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.35)
                ], relativeTime: 0, duration: 0.32),
                CHHapticEvent(eventType: .hapticContinuous, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.95),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.50)
                ], relativeTime: 0.40, duration: 0.32)
            ]
        case .uiTap:
            events = [
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.45),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.75)
                ], relativeTime: 0)
            ]
        }
        return try? CHHapticPattern(events: events, parameters: [])
    }

    private func fallbackImpact(for kind: HapticPatternKind) {
        switch kind {
        case .uiTap, .reload:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .fire, .shieldHit:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .crit, .explosion, .playerHit, .bossWarning:
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        }
    }
}
