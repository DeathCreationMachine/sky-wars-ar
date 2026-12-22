import Foundation

public struct TagEvent: Codable, Equatable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var timestamp: Date
    public var shooterID: String
    public var targetID: String
    public var damage: Int
    public var remainingHP: Int
    public var weaponID: WeaponID
    public var eliminated: Bool

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        shooterID: String,
        targetID: String,
        damage: Int,
        remainingHP: Int,
        weaponID: WeaponID,
        eliminated: Bool
    ) {
        self.id = id
        self.timestamp = timestamp
        self.shooterID = shooterID
        self.targetID = targetID
        self.damage = damage
        self.remainingHP = remainingHP
        self.weaponID = weaponID
        self.eliminated = eliminated
    }
}

public struct TagCard: Codable, Equatable, Sendable, Identifiable, Hashable {
    public var id: UUID
    public var matchID: String
    public var finishedAt: Date
    public var mode: GameMode
    public var localPlayerID: String
    public var kills: Int
    public var deaths: Int
    public var tags: Int
    public var shotsFired: Int
    public var shotsHit: Int
    public var wavesCleared: Int
    public var score: Int
    public var events: [TagEvent]
    public var winnerIDs: [String]
    public var evenFooting: Bool

    public init(
        id: UUID = UUID(),
        matchID: String,
        finishedAt: Date = Date(),
        mode: GameMode,
        localPlayerID: String,
        kills: Int,
        deaths: Int,
        tags: Int,
        shotsFired: Int,
        shotsHit: Int,
        wavesCleared: Int,
        score: Int,
        events: [TagEvent],
        winnerIDs: [String],
        evenFooting: Bool
    ) {
        self.id = id
        self.matchID = matchID
        self.finishedAt = finishedAt
        self.mode = mode
        self.localPlayerID = localPlayerID
        self.kills = kills
        self.deaths = deaths
        self.tags = tags
        self.shotsFired = shotsFired
        self.shotsHit = shotsHit
        self.wavesCleared = wavesCleared
        self.score = score
        self.events = events
        self.winnerIDs = winnerIDs
        self.evenFooting = evenFooting
    }

    public var accuracy: Double {
        guard shotsFired > 0 else { return 0 }
        return Double(shotsHit) / Double(shotsFired)
    }

    public var didWin: Bool { winnerIDs.contains(localPlayerID) }
}
