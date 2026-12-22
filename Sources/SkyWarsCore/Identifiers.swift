import Foundation

public enum WeaponID: String, Codable, CaseIterable, Sendable, Hashable {
    case pulseSidearm
    case arcCarbine
    case scatterRig
    case railLance
    case novaLauncher
    case ionSMG
}

public enum UpgradeTrack: String, Codable, CaseIterable, Sendable, Hashable {
    case barrel
    case core
    case optics
}

public enum DroneArchetype: String, Codable, CaseIterable, Sendable, Hashable {
    case scout
    case shielder
    case sniper
    case swarmer
}

public enum BossKind: String, Codable, CaseIterable, Sendable, Hashable {
    case coreGuardian
    case bastion
    case twinOrbit
    case eclipse
    case apex

    public var displayName: String {
        switch self {
        case .coreGuardian: return "CORE GUARDIAN"
        case .bastion: return "BASTION"
        case .twinOrbit: return "TWIN ORBIT"
        case .eclipse: return "ECLIPSE"
        case .apex: return "APEX"
        }
    }
}

public enum GameMode: String, Codable, Sendable, Hashable {
    case soloCampaign
    case soloEndless
    case squadFFA
    case squadTeams
}

public enum SquadFormat: String, Codable, Sendable, Hashable {
    case freeForAll
    case teams
}

public enum MatchPhase: String, Codable, Sendable, Hashable {
    case lobby
    case countdown
    case active
    case suddenDeath
    case result
}

public enum SupplyRarity: String, Codable, CaseIterable, Sendable, Hashable {
    case common
    case uncommon
    case rare
    case exotic
}

public enum TeamID: String, Codable, Sendable, Hashable {
    case none
    case ember
    case slate
}
