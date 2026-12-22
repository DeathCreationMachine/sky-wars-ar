import Foundation

/// Central feel and balance knobs. Keep gameplay constants here, not scattered in views.
public enum GameTuning {
    public static let squadMaxHP = 500
    public static let soloMaxHealth = 100
    public static let soloMaxShield = 60
    public static let soloShieldRegenDelay: TimeInterval = 3.2
    public static let soloShieldRegenPerSecond = 14.0

    public static let campaignWaveCap = 50
    public static let bossEveryNWaves = 5
    public static let countdownSeconds = 3
    public static let matchDurationSeconds: TimeInterval = 180
    public static let suddenDeathSeconds: TimeInterval = 45

    public static let evenFootingUpgradeTier = 0
    public static let maxUpgradeTier = 5

    public static let adsSpreadMultiplier = 0.42
    public static let hipSpreadMultiplier = 1.0
    public static let adsMoveReticleSettle: TimeInterval = 0.18

    public static let autoRefillWhenEmpty = true
    public static let autoRefillDelay: TimeInterval = 0.85

    public static let weakPointCritBase = 1.5
    public static let shielderFrontReduction = 0.55
    public static let novaSplashRadius: Float = 1.6
    public static let novaSplashFactor = 0.45

    public static let visionDetectHz = 8.0
    public static let targetLockOverlap = 0.18

    public static let supplyDropCommon = 0.70
    public static let supplyDropUncommon = 0.22
    public static let supplyDropRare = 0.07
    public static let supplyDropExotic = 0.01

    public static let creditsPerSoloWave = 12
    public static let creditsPerSquadMatch = 40
    public static let upgradeCreditCostBase = 80

    public static let recoilKick: Float = 0.018
    public static let muzzleFlashSeconds: TimeInterval = 0.05
    public static let tracerSeconds: TimeInterval = 0.07

    public static let droneSpawnRadiusMin: Float = 1.6
    public static let droneSpawnRadiusMax: Float = 3.4
    public static let bossSpawnDistance: Float = 2.8
}
