import Foundation

public struct MagazineState: Equatable, Sendable {
    public var ammoInMag: Int
    public var magazineSize: Int
    public var isReloading: Bool
    public var reloadRemaining: TimeInterval
    public var cooldownRemaining: TimeInterval
    public var autoRefillRemaining: TimeInterval

    public init(stats: ResolvedWeaponStats) {
        self.ammoInMag = stats.magazineSize
        self.magazineSize = stats.magazineSize
        self.isReloading = false
        self.reloadRemaining = 0
        self.cooldownRemaining = 0
        self.autoRefillRemaining = 0
    }

    public var isEmpty: Bool { ammoInMag <= 0 }

    public mutating func tick(dt: TimeInterval, stats: ResolvedWeaponStats) {
        cooldownRemaining = max(0, cooldownRemaining - dt)
        if isReloading {
            reloadRemaining -= dt
            if reloadRemaining <= 0 {
                isReloading = false
                ammoInMag = stats.magazineSize
                magazineSize = stats.magazineSize
            }
        } else if GameTuning.autoRefillWhenEmpty && ammoInMag <= 0 {
            autoRefillRemaining -= dt
            if autoRefillRemaining <= 0 {
                beginReload(stats: stats)
            }
        }
    }

    public mutating func beginReload(stats: ResolvedWeaponStats) {
        guard !isReloading else { return }
        isReloading = true
        reloadRemaining = stats.reloadSeconds
        autoRefillRemaining = 0
    }

    /// Returns true when a shot leaves the barrel.
    public mutating func tryFire(stats: ResolvedWeaponStats) -> Bool {
        guard !isReloading, cooldownRemaining <= 0, ammoInMag > 0 else { return false }
        ammoInMag -= 1
        cooldownRemaining = stats.fireInterval
        if ammoInMag == 0 && GameTuning.autoRefillWhenEmpty {
            autoRefillRemaining = GameTuning.autoRefillDelay
        }
        return true
    }
}

public struct Loadout: Equatable, Sendable {
    public var weaponID: WeaponID
    public var upgrades: UpgradeTiers
    public var evenFooting: Bool

    public init(weaponID: WeaponID, upgrades: UpgradeTiers, evenFooting: Bool) {
        self.weaponID = weaponID
        self.upgrades = upgrades
        self.evenFooting = evenFooting
    }

    public var stats: ResolvedWeaponStats {
        Gunsmith.resolve(weaponID: weaponID, upgrades: upgrades, evenFooting: evenFooting)
    }
}
