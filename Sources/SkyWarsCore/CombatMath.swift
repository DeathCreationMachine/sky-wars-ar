import Foundation

public struct HitQuery: Equatable, Sendable {
    public var weapon: ResolvedWeaponStats
    public var aimingDownSights: Bool
    public var distanceMeters: Double
    public var hitWeakPoint: Bool
    public var targetIsShielder: Bool
    public var hitShieldFace: Bool
    public var pelletsHit: Int

    public init(
        weapon: ResolvedWeaponStats,
        aimingDownSights: Bool,
        distanceMeters: Double,
        hitWeakPoint: Bool,
        targetIsShielder: Bool = false,
        hitShieldFace: Bool = false,
        pelletsHit: Int? = nil
    ) {
        self.weapon = weapon
        self.aimingDownSights = aimingDownSights
        self.distanceMeters = distanceMeters
        self.hitWeakPoint = hitWeakPoint
        self.targetIsShielder = targetIsShielder
        self.hitShieldFace = hitShieldFace
        self.pelletsHit = pelletsHit ?? weapon.pelletCount
    }
}

public struct DamageResult: Equatable, Sendable {
    public var rawDamage: Double
    public var appliedDamage: Int
    public var didCrit: Bool
    public var outOfRange: Bool

    public init(rawDamage: Double, appliedDamage: Int, didCrit: Bool, outOfRange: Bool) {
        self.rawDamage = rawDamage
        self.appliedDamage = appliedDamage
        self.didCrit = didCrit
        self.outOfRange = outOfRange
    }
}

public enum CombatMath {
    public static func spreadDegrees(weapon: ResolvedWeaponStats, aimingDownSights: Bool) -> Double {
        let multiplier = aimingDownSights ? GameTuning.adsSpreadMultiplier : GameTuning.hipSpreadMultiplier
        return weapon.hipSpreadDegrees * multiplier
    }

    public static func resolveHit(_ query: HitQuery) -> DamageResult {
        if query.distanceMeters > query.weapon.rangeMeters {
            return DamageResult(rawDamage: 0, appliedDamage: 0, didCrit: false, outOfRange: true)
        }

        let pellets = max(0, min(query.pelletsHit, query.weapon.pelletCount))
        var raw = query.weapon.damage * Double(pellets)

        let rangeFalloffStart = query.weapon.rangeMeters * 0.65
        if query.distanceMeters > rangeFalloffStart {
            let t = (query.distanceMeters - rangeFalloffStart) / max(query.weapon.rangeMeters - rangeFalloffStart, 0.001)
            raw *= max(0.45, 1.0 - 0.55 * t)
        }

        var didCrit = false
        if query.hitWeakPoint {
            raw *= query.weapon.critMultiplier
            didCrit = true
        }

        if query.targetIsShielder && query.hitShieldFace && !query.hitWeakPoint {
            raw *= (1.0 - GameTuning.shielderFrontReduction)
        }

        let applied = max(0, Int(raw.rounded()))
        return DamageResult(rawDamage: raw, appliedDamage: applied, didCrit: didCrit, outOfRange: false)
    }

    public static func splashDamage(direct: Int) -> Int {
        max(0, Int((Double(direct) * GameTuning.novaSplashFactor).rounded()))
    }
}

public struct VitalPool: Equatable, Sendable {
    public var health: Int
    public var shield: Int
    public var maxHealth: Int
    public var maxShield: Int

    public init(health: Int, shield: Int, maxHealth: Int, maxShield: Int) {
        self.health = health
        self.shield = shield
        self.maxHealth = maxHealth
        self.maxShield = maxShield
    }

    public static var soloFull: VitalPool {
        VitalPool(
            health: GameTuning.soloMaxHealth,
            shield: GameTuning.soloMaxShield,
            maxHealth: GameTuning.soloMaxHealth,
            maxShield: GameTuning.soloMaxShield
        )
    }

    public static var squadFull: VitalPool {
        VitalPool(
            health: GameTuning.squadMaxHP,
            shield: 0,
            maxHealth: GameTuning.squadMaxHP,
            maxShield: 0
        )
    }

    public var isDown: Bool { health <= 0 }

    public mutating func applyDamage(_ amount: Int) -> (shieldBroken: Bool, healthDamaged: Int) {
        var remaining = max(0, amount)
        var shieldBroken = false
        if shield > 0 {
            let absorbed = min(shield, remaining)
            shield -= absorbed
            remaining -= absorbed
            if shield == 0 && absorbed > 0 { shieldBroken = true }
        }
        let healthHit = min(health, remaining)
        health -= healthHit
        return (shieldBroken, healthHit)
    }

    public mutating func regenShield(deltaSeconds: TimeInterval, timeSinceHit: TimeInterval) {
        guard maxShield > 0, timeSinceHit >= GameTuning.soloShieldRegenDelay, shield < maxShield else { return }
        let gained = Int((GameTuning.soloShieldRegenPerSecond * deltaSeconds).rounded(.down))
        if gained > 0 {
            shield = min(maxShield, shield + max(1, gained))
        }
    }
}
