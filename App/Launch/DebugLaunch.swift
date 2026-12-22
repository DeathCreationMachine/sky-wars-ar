import Foundation
import SkyWarsCore

enum AppScreen: String, Equatable {
    case home
    case armory
    case solo
    case lobby
    case result
    case safety
    case store
    case supply
    case squad
}

enum DebugLaunch {
    static var arguments: [String] {
        ProcessInfo.processInfo.arguments
    }

    static var requestedScreen: AppScreen? {
        guard let raw = arguments.first(where: { $0.hasPrefix("--screen=") }) else { return nil }
        let value = String(raw.dropFirst("--screen=".count))
        return AppScreen(rawValue: value)
    }

    static var forceDebugArena: Bool {
        arguments.contains("--debug-arena") || isSimulator
    }

    static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        true
        #else
        false
        #endif
    }

    static var seedResultCard: TagCard {
        TagCard(
            matchID: "DEBUG",
            mode: .soloCampaign,
            localPlayerID: "local",
            kills: 14,
            deaths: 1,
            tags: 14,
            shotsFired: 40,
            shotsHit: 27,
            wavesCleared: 5,
            score: 860,
            events: [],
            winnerIDs: ["local"],
            evenFooting: false
        )
    }
}
