import Foundation

public struct UpgradeTiers: Codable, Equatable, Sendable, Hashable {
    public var barrel: Int
    public var core: Int
    public var optics: Int

    public init(barrel: Int = 0, core: Int = 0, optics: Int = 0) {
        self.barrel = barrel
        self.core = core
        self.optics = optics
    }

    public static let stock = UpgradeTiers()

    public func clamped() -> UpgradeTiers {
        UpgradeTiers(
            barrel: min(max(barrel, 0), GameTuning.maxUpgradeTier),
            core: min(max(core, 0), GameTuning.maxUpgradeTier),
            optics: min(max(optics, 0), GameTuning.maxUpgradeTier)
        )
    }

    public func tier(for track: UpgradeTrack) -> Int {
        switch track {
        case .barrel: return barrel
        case .core: return core
        case .optics: return optics
        }
    }

    public mutating func set(_ track: UpgradeTrack, to value: Int) {
        let clampedValue = min(max(value, 0), GameTuning.maxUpgradeTier)
        switch track {
        case .barrel: barrel = clampedValue
        case .core: core = clampedValue
        case .optics: optics = clampedValue
        }
    }
}

public struct ResolvedWeaponStats: Equatable, Sendable {
    public let weaponID: WeaponID
    public let damage: Double
    public let roundsPerMinute: Double
    public let magazineSize: Int
    public let reloadSeconds: TimeInterval
    public let hipSpreadDegrees: Double
    public let rangeMeters: Double
    public let pelletCount: Int
    public let splash: Bool
    public let critMultiplier: Double

    public var fireInterval: TimeInterval { 60.0 / max(roundsPerMinute, 1) }

    public init(weaponID: WeaponID, damage: Double, roundsPerMinute: Double, magazineSize: Int, reloadSeconds: TimeInterval, hipSpreadDegrees: Double, rangeMeters: Double, pelletCount: Int, splash: Bool, critMultiplier: Double) {
        self.weaponID = weaponID
        self.damage = damage
        self.roundsPerMinute = roundsPerMinute
        self.magazineSize = magazineSize
        self.reloadSeconds = reloadSeconds
        self.hipSpreadDegrees = hipSpreadDegrees
        self.rangeMeters = rangeMeters
        self.pelletCount = pelletCount
        self.splash = splash
        self.critMultiplier = critMultiplier
    }
}

public enum Gunsmith {
    /// Barrel raises damage and range. Core raises fire rate and magazine. Optics tighten spread and raise crit.
    public static func resolve(
        weaponID: WeaponID,
        upgrades: UpgradeTiers,
        evenFooting: Bool
    ) -> ResolvedWeaponStats {
        let base = WeaponCatalog.definition(for: weaponID)
        let tiers = evenFooting ? UpgradeTiers.stock : upgrades.clamped()

        let damage = base.damage * (1.0 + 0.08 * Double(tiers.barrel))
        let range = base.rangeMeters * (1.0 + 0.06 * Double(tiers.barrel))
        let rpm = base.roundsPerMinute * (1.0 + 0.07 * Double(tiers.core))
        let magazine = base.magazineSize + tiers.core * 2
        let spread = base.hipSpreadDegrees * (1.0 - 0.08 * Double(tiers.optics))
        let crit = GameTuning.weakPointCritBase + 0.10 * Double(tiers.optics)

        return ResolvedWeaponStats(
            weaponID: weaponID,
            damage: damage,
            roundsPerMinute: rpm,
            magazineSize: magazine,
            reloadSeconds: base.reloadSeconds,
            hipSpreadDegrees: max(spread, 0.12),
            rangeMeters: range,
            pelletCount: base.pelletCount,
            splash: base.splash,
            critMultiplier: crit
        )
    }

    public static func upgradeCost(currentTier: Int) -> Int {
        GameTuning.upgradeCreditCostBase * (currentTier + 1)
    }
}
