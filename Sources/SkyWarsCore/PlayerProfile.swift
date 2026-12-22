import Foundation

public struct SafetySettings: Codable, Equatable, Sendable {
    public var reducedFlashes: Bool
    public var hapticsEnabled: Bool
    public var indoorSafetyAcknowledged: Bool

    public init(
        reducedFlashes: Bool = false,
        hapticsEnabled: Bool = true,
        indoorSafetyAcknowledged: Bool = false
    ) {
        self.reducedFlashes = reducedFlashes
        self.hapticsEnabled = hapticsEnabled
        self.indoorSafetyAcknowledged = indoorSafetyAcknowledged
    }
}

public struct PlayerProfile: Codable, Equatable, Sendable {
    public var displayName: String
    public var credits: Int
    public var selectedWeapon: WeaponID
    public var upgradesByWeapon: [WeaponID: UpgradeTiers]
    public var ownedCosmetics: [String]
    public var equippedCosmetic: String?
    public var safety: SafetySettings
    public var tagCards: [TagCard]
    public var lastSupplyClaimDay: String?
    public var playedDayStamps: [String]
    public var evenFootingPreferred: Bool
    public var matchesPlayed: Int
    public var soloBestWave: Int

    public init(
        displayName: String = "Operator",
        credits: Int = 120,
        selectedWeapon: WeaponID = .pulseSidearm,
        upgradesByWeapon: [WeaponID: UpgradeTiers] = [:],
        ownedCosmetics: [String] = [],
        equippedCosmetic: String? = nil,
        safety: SafetySettings = SafetySettings(),
        tagCards: [TagCard] = [],
        lastSupplyClaimDay: String? = nil,
        playedDayStamps: [String] = [],
        evenFootingPreferred: Bool = true,
        matchesPlayed: Int = 0,
        soloBestWave: Int = 0
    ) {
        self.displayName = displayName
        self.credits = credits
        self.selectedWeapon = selectedWeapon
        self.upgradesByWeapon = upgradesByWeapon
        self.ownedCosmetics = ownedCosmetics
        self.equippedCosmetic = equippedCosmetic
        self.safety = safety
        self.tagCards = tagCards
        self.lastSupplyClaimDay = lastSupplyClaimDay
        self.playedDayStamps = playedDayStamps
        self.evenFootingPreferred = evenFootingPreferred
        self.matchesPlayed = matchesPlayed
        self.soloBestWave = soloBestWave
    }

    public func upgrades(for weapon: WeaponID) -> UpgradeTiers {
        upgradesByWeapon[weapon] ?? .stock
    }

    public mutating func markPlayed(on dayStamp: String) {
        if !playedDayStamps.contains(dayStamp) {
            playedDayStamps.append(dayStamp)
        }
        matchesPlayed += 1
    }

    public mutating func record(card: TagCard) {
        tagCards.insert(card, at: 0)
        if tagCards.count > 30 {
            tagCards = Array(tagCards.prefix(30))
        }
        soloBestWave = max(soloBestWave, card.wavesCleared)
    }

    public mutating func applyUpgrade(weapon: WeaponID, track: UpgradeTrack) -> Bool {
        var tiers = upgrades(for: weapon)
        let current = tiers.tier(for: track)
        guard current < GameTuning.maxUpgradeTier else { return false }
        let cost = Gunsmith.upgradeCost(currentTier: current)
        guard credits >= cost else { return false }
        credits -= cost
        tiers.set(track, to: current + 1)
        upgradesByWeapon[weapon] = tiers
        return true
    }
}

public enum ProfileCoding {
    public static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()

    public static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    public static func encode(_ profile: PlayerProfile) throws -> Data {
        try encoder.encode(profile)
    }

    public static func decode(_ data: Data) throws -> PlayerProfile {
        try decoder.decode(PlayerProfile.self, from: data)
    }
}

public protocol ProfileStore: AnyObject {
    func load() -> PlayerProfile
    func save(_ profile: PlayerProfile)
}

public final class MemoryProfileStore: ProfileStore {
    private var profile: PlayerProfile

    public init(profile: PlayerProfile = PlayerProfile()) {
        self.profile = profile
    }

    public func load() -> PlayerProfile { profile }

    public func save(_ profile: PlayerProfile) {
        self.profile = profile
    }
}

public final class FileProfileStore: ProfileStore {
    private let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func load() -> PlayerProfile {
        guard let data = try? Data(contentsOf: url),
              let profile = try? ProfileCoding.decode(data) else {
            return PlayerProfile()
        }
        return profile
    }

    public func save(_ profile: PlayerProfile) {
        guard let data = try? ProfileCoding.encode(profile) else { return }
        try? data.write(to: url, options: [.atomic])
    }
}
