import Foundation

public struct WeaponDefinition: Equatable, Sendable, Hashable {
    public let id: WeaponID
    public let displayName: String
    public let role: String
    public let damage: Double
    public let roundsPerMinute: Double
    public let magazineSize: Int
    public let reloadSeconds: TimeInterval
    public let hipSpreadDegrees: Double
    public let rangeMeters: Double
    public let pelletCount: Int
    public let splash: Bool

    public var fireInterval: TimeInterval { 60.0 / roundsPerMinute }

    public init(id: WeaponID, displayName: String, role: String, damage: Double, roundsPerMinute: Double, magazineSize: Int, reloadSeconds: TimeInterval, hipSpreadDegrees: Double, rangeMeters: Double, pelletCount: Int, splash: Bool) {
        self.id = id
        self.displayName = displayName
        self.role = role
        self.damage = damage
        self.roundsPerMinute = roundsPerMinute
        self.magazineSize = magazineSize
        self.reloadSeconds = reloadSeconds
        self.hipSpreadDegrees = hipSpreadDegrees
        self.rangeMeters = rangeMeters
        self.pelletCount = pelletCount
        self.splash = splash
    }
}

public enum WeaponCatalog {
    public static let all: [WeaponDefinition] = [
        WeaponDefinition(
            id: .pulseSidearm,
            displayName: "Pulse Sidearm",
            role: "Starter sidearm",
            damage: 22,
            roundsPerMinute: 240,
            magazineSize: 12,
            reloadSeconds: 1.10,
            hipSpreadDegrees: 1.8,
            rangeMeters: 18,
            pelletCount: 1,
            splash: false
        ),
        WeaponDefinition(
            id: .arcCarbine,
            displayName: "Arc Carbine",
            role: "Mid-range rifle",
            damage: 18,
            roundsPerMinute: 420,
            magazineSize: 24,
            reloadSeconds: 1.40,
            hipSpreadDegrees: 2.2,
            rangeMeters: 22,
            pelletCount: 1,
            splash: false
        ),
        WeaponDefinition(
            id: .scatterRig,
            displayName: "Scatter Rig",
            role: "Close scatter",
            damage: 8,
            roundsPerMinute: 90,
            magazineSize: 6,
            reloadSeconds: 1.80,
            hipSpreadDegrees: 6.5,
            rangeMeters: 10,
            pelletCount: 6,
            splash: false
        ),
        WeaponDefinition(
            id: .railLance,
            displayName: "Rail Lance",
            role: "Precision lance",
            damage: 70,
            roundsPerMinute: 50,
            magazineSize: 4,
            reloadSeconds: 2.00,
            hipSpreadDegrees: 0.4,
            rangeMeters: 40,
            pelletCount: 1,
            splash: false
        ),
        WeaponDefinition(
            id: .novaLauncher,
            displayName: "Nova Launcher",
            role: "Splash launcher",
            damage: 55,
            roundsPerMinute: 40,
            magazineSize: 3,
            reloadSeconds: 2.20,
            hipSpreadDegrees: 3.0,
            rangeMeters: 16,
            pelletCount: 1,
            splash: true
        ),
        WeaponDefinition(
            id: .ionSMG,
            displayName: "Ion SMG",
            role: "High cyclic",
            damage: 12,
            roundsPerMinute: 720,
            magazineSize: 32,
            reloadSeconds: 1.30,
            hipSpreadDegrees: 3.2,
            rangeMeters: 14,
            pelletCount: 1,
            splash: false
        )
    ]

    public static func definition(for id: WeaponID) -> WeaponDefinition {
        all.first { $0.id == id } ?? all[0]
    }
}
