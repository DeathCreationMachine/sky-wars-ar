import Foundation

public struct DroneBlueprint: Equatable, Sendable {
    public var archetype: DroneArchetype
    public var maxHP: Int
    public var contactDamage: Int
    public var moveSpeed: Double
    public var fireInterval: TimeInterval

    public init(archetype: DroneArchetype, maxHP: Int, contactDamage: Int, moveSpeed: Double, fireInterval: TimeInterval) {
        self.archetype = archetype
        self.maxHP = maxHP
        self.contactDamage = contactDamage
        self.moveSpeed = moveSpeed
        self.fireInterval = fireInterval
    }
}

public struct BossBlueprint: Equatable, Sendable {
    public var kind: BossKind
    public var maxHP: Int
    public var contactDamage: Int
    public var weakPointCount: Int
    public var ringCount: Int
    public var cycle: Int

    public init(kind: BossKind, maxHP: Int, contactDamage: Int, weakPointCount: Int, ringCount: Int, cycle: Int) {
        self.kind = kind
        self.maxHP = maxHP
        self.contactDamage = contactDamage
        self.weakPointCount = weakPointCount
        self.ringCount = ringCount
        self.cycle = cycle
    }
}

public struct WavePlan: Equatable, Sendable {
    public var wave: Int
    public var isBoss: Bool
    public var drones: [DroneBlueprint]
    public var boss: BossBlueprint?
    public var difficultyScale: Double

    public init(wave: Int, isBoss: Bool, drones: [DroneBlueprint], boss: BossBlueprint?, difficultyScale: Double) {
        self.wave = wave
        self.isBoss = isBoss
        self.drones = drones
        self.boss = boss
        self.difficultyScale = difficultyScale
    }
}

public enum WaveDirector {
    public static func plan(for wave: Int, endless: Bool) -> WavePlan {
        let clampedWave = max(1, wave)
        let scale = 1.0 + 0.08 * Double(clampedWave - 1)
        if clampedWave % GameTuning.bossEveryNWaves == 0 {
            let boss = bossBlueprint(for: clampedWave, scale: scale)
            return WavePlan(
                wave: clampedWave,
                isBoss: true,
                drones: escortDrones(for: clampedWave, scale: scale),
                boss: boss,
                difficultyScale: scale
            )
        }

        return WavePlan(
            wave: clampedWave,
            isBoss: false,
            drones: dronePack(for: clampedWave, scale: scale),
            boss: nil,
            difficultyScale: scale
        )
    }

    public static func isCampaignComplete(afterWave wave: Int, endless: Bool) -> Bool {
        !endless && wave >= GameTuning.campaignWaveCap
    }

    public static func bossKind(for wave: Int) -> BossKind {
        let index = ((wave / GameTuning.bossEveryNWaves) - 1) % BossKind.allCases.count
        return BossKind.allCases[index]
    }

    private static func bossBlueprint(for wave: Int, scale: Double) -> BossBlueprint {
        let kind = bossKind(for: wave)
        let cycle = ((wave / GameTuning.bossEveryNWaves) - 1) / BossKind.allCases.count
        let baseHP: Int
        let weakPoints: Int
        let rings: Int
        switch kind {
        case .coreGuardian:
            baseHP = 420; weakPoints = 3; rings = 2
        case .bastion:
            baseHP = 520; weakPoints = 2; rings = 3
        case .twinOrbit:
            baseHP = 480; weakPoints = 2; rings = 2
        case .eclipse:
            baseHP = 500; weakPoints = 4; rings = 3
        case .apex:
            baseHP = 640; weakPoints = 4; rings = 4
        }
        return BossBlueprint(
            kind: kind,
            maxHP: Int((Double(baseHP) * scale * (1.0 + 0.18 * Double(cycle))).rounded()),
            contactDamage: Int((16.0 * scale).rounded()),
            weakPointCount: weakPoints,
            ringCount: rings,
            cycle: cycle
        )
    }

    private static func escortDrones(for wave: Int, scale: Double) -> [DroneBlueprint] {
        let count = min(4, 1 + wave / 10)
        return (0..<count).map { _ in blueprint(.scout, scale: scale) }
    }

    private static func dronePack(for wave: Int, scale: Double) -> [DroneBlueprint] {
        var pack: [DroneArchetype] = []
        let total = min(12, 3 + wave)
        for i in 0..<total {
            pack.append(archetype(forWave: wave, index: i))
        }
        return pack.map { blueprint($0, scale: scale) }
    }

    private static func archetype(forWave wave: Int, index: Int) -> DroneArchetype {
        if wave >= 6 && index % 5 == 4 { return .sniper }
        if wave >= 4 && index % 4 == 3 { return .shielder }
        if wave >= 3 && index % 3 == 2 { return .swarmer }
        return .scout
    }

    public static func blueprint(_ archetype: DroneArchetype, scale: Double) -> DroneBlueprint {
        switch archetype {
        case .scout:
            return DroneBlueprint(
                archetype: .scout,
                maxHP: Int((36.0 * scale).rounded()),
                contactDamage: Int((8.0 * scale).rounded()),
                moveSpeed: 0.85 * scale.squareRoot(),
                fireInterval: 1.6
            )
        case .shielder:
            return DroneBlueprint(
                archetype: .shielder,
                maxHP: Int((70.0 * scale).rounded()),
                contactDamage: Int((10.0 * scale).rounded()),
                moveSpeed: 0.45,
                fireInterval: 2.0
            )
        case .sniper:
            return DroneBlueprint(
                archetype: .sniper,
                maxHP: Int((28.0 * scale).rounded()),
                contactDamage: Int((18.0 * scale).rounded()),
                moveSpeed: 0.30,
                fireInterval: 2.4
            )
        case .swarmer:
            return DroneBlueprint(
                archetype: .swarmer,
                maxHP: Int((16.0 * scale).rounded()),
                contactDamage: Int((5.0 * scale).rounded()),
                moveSpeed: 1.25,
                fireInterval: 1.1
            )
        }
    }
}

public struct SoloRunState: Equatable, Sendable {
    public var wave: Int
    public var endless: Bool
    public var vitals: VitalPool
    public var remainingHostiles: Int
    public var score: Int
    public var creditsEarned: Int
    public var isDefeated: Bool
    public var isCampaignClear: Bool

    public init(endless: Bool) {
        self.wave = 0
        self.endless = endless
        self.vitals = .soloFull
        self.remainingHostiles = 0
        self.score = 0
        self.creditsEarned = 0
        self.isDefeated = false
        self.isCampaignClear = false
    }

    public mutating func beginNextWave() -> WavePlan {
        wave += 1
        let plan = WaveDirector.plan(for: wave, endless: endless)
        remainingHostiles = plan.drones.count + (plan.boss == nil ? 0 : 1)
        return plan
    }

    public mutating func registerHostileDown(scoreValue: Int) {
        remainingHostiles = max(0, remainingHostiles - 1)
        score += scoreValue
        if remainingHostiles == 0 {
            creditsEarned += GameTuning.creditsPerSoloWave
            if WaveDirector.isCampaignComplete(afterWave: wave, endless: endless) {
                isCampaignClear = true
            }
        }
    }

    public mutating func applyIncomingDamage(_ amount: Int) {
        _ = vitals.applyDamage(amount)
        if vitals.isDown { isDefeated = true }
    }
}
