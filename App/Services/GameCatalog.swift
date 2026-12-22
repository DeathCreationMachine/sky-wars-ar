import Foundation
import SkyWarsCore
import SwiftUI
import UIKit

enum AssetLocator {
    static func url(forResource name: String, withExtension ext: String) -> URL? {
        if let url = Bundle.main.url(forResource: name, withExtension: ext) {
            return url
        }
        for sub in ["Models", "Audio", "Resources/Models", "Resources/Audio"] {
            if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: sub) {
                return url
            }
        }
        return nil
    }
}

struct BlasterMetadata: Identifiable, Hashable {
    let id: WeaponID
    let displayName: String
    let subtitle: String
    let modelName: String
    let unlockCost: Int
    let fireSound: SoundCue
    let beamColor: UIColor
    let accentHex: UInt32
    let powerRating: Int
}

struct WeaponFinish: Identifiable, Hashable {
    let id: String
    let name: String
    let unlockCost: Int
    let primaryColor: Color
    let accentColor: Color
    let primaryUIColor: UIColor
    let accentUIColor: UIColor
}

enum GameCatalog {
    static let blasters: [BlasterMetadata] = [
        BlasterMetadata(
            id: .pulseSidearm,
            displayName: "Pulse Carbine",
            subtitle: "Flagship Balanced Rifle",
            modelName: "blaster_pulse",
            unlockCost: 0,
            fireSound: .firePulse,
            beamColor: UIColor(red: 0.14, green: 0.87, blue: 1.0, alpha: 1.0),
            accentHex: 0x24DEFF,
            powerRating: 82
        ),
        BlasterMetadata(
            id: .arcCarbine,
            displayName: "Arc Scatter",
            subtitle: "Close-Range Twin Disperser",
            modelName: "blaster_arc",
            unlockCost: 240,
            fireSound: .fireHeavy,
            beamColor: UIColor(red: 0.20, green: 0.92, blue: 1.0, alpha: 1.0),
            accentHex: 0x33EBFF,
            powerRating: 86
        ),
        BlasterMetadata(
            id: .ionSMG,
            displayName: "Vortex SMG",
            subtitle: "Rapid-Fire Tactical Repeater",
            modelName: "blaster_vortex",
            unlockCost: 320,
            fireSound: .firePulse,
            beamColor: UIColor(red: 0.10, green: 0.95, blue: 0.82, alpha: 1.0),
            accentHex: 0x1AF2D1,
            powerRating: 88
        ),
        BlasterMetadata(
            id: .railLance,
            displayName: "Rail Lance",
            subtitle: "Precision Hyper-Velocity Beam",
            modelName: "blaster_rail",
            unlockCost: 460,
            fireSound: .fireRail,
            beamColor: UIColor(red: 0.65, green: 0.95, blue: 1.0, alpha: 1.0),
            accentHex: 0xA6F2FF,
            powerRating: 93
        ),
        BlasterMetadata(
            id: .novaLauncher,
            displayName: "Nova Plasma",
            subtitle: "Heavy Thermal Plasma Cannon",
            modelName: "blaster_nova",
            unlockCost: 620,
            fireSound: .fireHeavy,
            beamColor: UIColor(red: 1.0, green: 0.66, blue: 0.18, alpha: 1.0),
            accentHex: 0xFFA82E,
            powerRating: 95
        ),
        BlasterMetadata(
            id: .scatterRig,
            displayName: "Helios Heavy",
            subtitle: "Gold-Trimmed Apex Flagship",
            modelName: "blaster_helios",
            unlockCost: 850,
            fireSound: .fireRail,
            beamColor: UIColor(red: 1.0, green: 0.82, blue: 0.30, alpha: 1.0),
            accentHex: 0xFFD14D,
            powerRating: 99
        ),
    ]

    static func blaster(for id: WeaponID) -> BlasterMetadata {
        blasters.first(where: { $0.id == id }) ?? blasters[0]
    }

    static let finishes: [WeaponFinish] = [
        WeaponFinish(
            id: "finish_arctic",
            name: "Arctic Ceramic",
            unlockCost: 0,
            primaryColor: Color(red: 0.93, green: 0.95, blue: 0.98),
            accentColor: Color(red: 0.14, green: 0.87, blue: 1.0),
            primaryUIColor: UIColor(red: 0.93, green: 0.95, blue: 0.98, alpha: 1.0),
            accentUIColor: UIColor(red: 0.14, green: 0.87, blue: 1.0, alpha: 1.0)
        ),
        WeaponFinish(
            id: "finish_obsidian",
            name: "Stealth Obsidian",
            unlockCost: 0,
            primaryColor: Color(red: 0.15, green: 0.18, blue: 0.25),
            accentColor: Color(red: 0.23, green: 0.53, blue: 1.0),
            primaryUIColor: UIColor(red: 0.15, green: 0.18, blue: 0.25, alpha: 1.0),
            accentUIColor: UIColor(red: 0.23, green: 0.53, blue: 1.0, alpha: 1.0)
        ),
        WeaponFinish(
            id: "finish_helios",
            name: "Helios Gold",
            unlockCost: 180,
            primaryColor: Color(red: 0.86, green: 0.67, blue: 0.25),
            accentColor: Color(red: 1.0, green: 0.85, blue: 0.40),
            primaryUIColor: UIColor(red: 0.86, green: 0.67, blue: 0.25, alpha: 1.0),
            accentUIColor: UIColor(red: 1.0, green: 0.85, blue: 0.40, alpha: 1.0)
        ),
        WeaponFinish(
            id: "finish_cobalt",
            name: "Neon Cobalt",
            unlockCost: 220,
            primaryColor: Color(red: 0.11, green: 0.30, blue: 0.66),
            accentColor: Color(red: 0.0, green: 0.94, blue: 1.0),
            primaryUIColor: UIColor(red: 0.11, green: 0.30, blue: 0.66, alpha: 1.0),
            accentUIColor: UIColor(red: 0.0, green: 0.94, blue: 1.0, alpha: 1.0)
        ),
        WeaponFinish(
            id: "finish_crimson",
            name: "Crimson Tactical",
            unlockCost: 260,
            primaryColor: Color(red: 0.68, green: 0.14, blue: 0.22),
            accentColor: Color(red: 1.0, green: 0.45, blue: 0.20),
            primaryUIColor: UIColor(red: 0.68, green: 0.14, blue: 0.22, alpha: 1.0),
            accentUIColor: UIColor(red: 1.0, green: 0.45, blue: 0.20, alpha: 1.0)
        ),
    ]

    static func finish(for id: String?) -> WeaponFinish {
        if let id, let match = finishes.first(where: { $0.id == id }) {
            return match
        }
        return finishes[0]
    }

    static func droneModelName(for archetype: DroneArchetype) -> String {
        switch archetype {
        case .scout: return "drone_scout"
        case .shielder: return "drone_shielder"
        case .sniper: return "drone_sniper"
        case .swarmer: return "drone_swarmer"
        }
    }

    static func droneLabel(for archetype: DroneArchetype) -> String {
        switch archetype {
        case .scout: return "Crystal Scout"
        case .shielder: return "Ring Shielder"
        case .sniper: return "Recon Sniper"
        case .swarmer: return "Striker Swarmer"
        }
    }

    static func bossModelName(for kind: BossKind) -> String {
        switch kind {
        case .coreGuardian: return "boss_core_guardian"
        case .bastion: return "boss_bastion"
        case .twinOrbit: return "boss_valkyrie"
        case .eclipse: return "boss_valkyrie"
        case .apex: return "boss_core_guardian"
        }
    }

    static func bossTitle(for kind: BossKind) -> String {
        switch kind {
        case .coreGuardian: return "CORE GUARDIAN"
        case .bastion: return "BASTION"
        case .twinOrbit: return "VALKYRIE"
        case .eclipse: return "VALKYRIE PRIME"
        case .apex: return "APEX GUARDIAN"
        }
    }
}
