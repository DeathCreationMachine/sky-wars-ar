import Foundation

public struct SquadPlayer: Codable, Equatable, Sendable, Identifiable, Hashable {
    public var id: String
    public var displayName: String
    public var team: TeamID
    public var hp: Int
    public var kills: Int
    public var deaths: Int
    public var tags: Int
    public var isHost: Bool
    public var weaponID: WeaponID
    public var upgrades: UpgradeTiers

    public init(
        id: String,
        displayName: String,
        team: TeamID = .none,
        hp: Int = GameTuning.squadMaxHP,
        kills: Int = 0,
        deaths: Int = 0,
        tags: Int = 0,
        isHost: Bool = false,
        weaponID: WeaponID = .pulseSidearm,
        upgrades: UpgradeTiers = .stock
    ) {
        self.id = id
        self.displayName = displayName
        self.team = team
        self.hp = hp
        self.kills = kills
        self.deaths = deaths
        self.tags = tags
        self.isHost = isHost
        self.weaponID = weaponID
        self.upgrades = upgrades
    }

    public var isDown: Bool { hp <= 0 }
}

public struct MatchConfig: Codable, Equatable, Sendable {
    public var format: SquadFormat
    public var evenFooting: Bool
    public var durationSeconds: TimeInterval
    public var squadCode: String

    public init(
        format: SquadFormat = .freeForAll,
        evenFooting: Bool = true,
        durationSeconds: TimeInterval = GameTuning.matchDurationSeconds,
        squadCode: String = SquadCode.generate()
    ) {
        self.format = format
        self.evenFooting = evenFooting
        self.durationSeconds = durationSeconds
        self.squadCode = squadCode
    }

    public var minimumPlayers: Int {
        switch format {
        case .freeForAll: return 2
        case .teams: return 3
        }
    }

    public var maximumPlayers: Int {
        switch format {
        case .freeForAll: return 4
        case .teams: return 6
        }
    }
}

public struct MatchSnapshot: Equatable, Sendable {
    public var phase: MatchPhase
    public var config: MatchConfig
    public var players: [SquadPlayer]
    public var countdownRemaining: Int
    public var timeRemaining: TimeInterval
    public var winnerIDs: [String]
    public var resultReason: String

    public init(config: MatchConfig) {
        self.phase = .lobby
        self.config = config
        self.players = []
        self.countdownRemaining = GameTuning.countdownSeconds
        self.timeRemaining = config.durationSeconds
        self.winnerIDs = []
        self.resultReason = ""
    }
}

public enum MatchEvent: Equatable, Sendable {
    case upsertPlayer(SquadPlayer)
    case removePlayer(String)
    case hostStart
    case tick(TimeInterval)
    case applyHit(shooterID: String, targetID: String, damage: Int)
    case abort
}

public enum MatchStateMachine {
    public static func reduce(_ snapshot: MatchSnapshot, event: MatchEvent) -> MatchSnapshot {
        var next = snapshot
        switch event {
        case .upsertPlayer(let player):
            guard next.phase == .lobby else { return snapshot }
            if let index = next.players.firstIndex(where: { $0.id == player.id }) {
                next.players[index] = player
            } else if next.players.count < next.config.maximumPlayers {
                next.players.append(player)
            }
            assignTeamsIfNeeded(&next)
            return next

        case .removePlayer(let id):
            next.players.removeAll { $0.id == id }
            if next.phase != .lobby && next.phase != .result && next.players.count < 2 {
                return finish(&next, reason: "Squad dropped below two players")
            }
            return next

        case .hostStart:
            guard next.phase == .lobby else { return snapshot }
            guard next.players.count >= next.config.minimumPlayers else { return snapshot }
            if next.config.format == .teams {
                let ember = next.players.filter { $0.team == .ember }.count
                let slate = next.players.filter { $0.team == .slate }.count
                guard ember > 0 && slate > 0 else { return snapshot }
            }
            next.phase = .countdown
            next.countdownRemaining = GameTuning.countdownSeconds
            resetCombatStats(&next)
            return next

        case .tick(let dt):
            return tick(&next, dt: dt)

        case .applyHit(let shooterID, let targetID, let damage):
            guard next.phase == .active || next.phase == .suddenDeath else { return snapshot }
            guard shooterID != targetID else { return snapshot }
            guard let shooterIndex = next.players.firstIndex(where: { $0.id == shooterID }),
                  let targetIndex = next.players.firstIndex(where: { $0.id == targetID }) else {
                return snapshot
            }
            if next.config.format == .teams,
               next.players[shooterIndex].team == next.players[targetIndex].team {
                return snapshot
            }
            if next.players[targetIndex].isDown { return snapshot }

            next.players[targetIndex].hp = max(0, next.players[targetIndex].hp - max(0, damage))
            next.players[shooterIndex].tags += 1
            if next.players[targetIndex].hp == 0 {
                next.players[shooterIndex].kills += 1
                next.players[targetIndex].deaths += 1
                if next.phase == .suddenDeath {
                    return finish(&next, reason: "Sudden death tag")
                }
            }
            return next

        case .abort:
            next.phase = .lobby
            next.winnerIDs = []
            next.resultReason = ""
            return next
        }
    }

    private static func tick(_ snapshot: inout MatchSnapshot, dt: TimeInterval) -> MatchSnapshot {
        switch snapshot.phase {
        case .countdown:
            snapshot.timeRemaining -= dt
            if snapshot.timeRemaining <= 0 {
                snapshot.countdownRemaining -= 1
                snapshot.timeRemaining = 1
                if snapshot.countdownRemaining <= 0 {
                    snapshot.phase = .active
                    snapshot.timeRemaining = snapshot.config.durationSeconds
                }
            }
            // Countdown uses countdownRemaining; consume whole seconds from an internal 1s bucket.
            return snapshot
        case .active:
            snapshot.timeRemaining = max(0, snapshot.timeRemaining - dt)
            if snapshot.timeRemaining == 0 {
                if isTied(snapshot) {
                    snapshot.phase = .suddenDeath
                    snapshot.timeRemaining = GameTuning.suddenDeathSeconds
                    return snapshot
                }
                return finish(&snapshot, reason: "Time expired")
            }
            return snapshot
        case .suddenDeath:
            snapshot.timeRemaining = max(0, snapshot.timeRemaining - dt)
            if snapshot.timeRemaining == 0 {
                return finish(&snapshot, reason: "Sudden death expired")
            }
            return snapshot
        case .lobby, .result:
            return snapshot
        }
    }

    /// Countdown ticks arrive as 1-second pulses from the host clock.
    public static func countdownPulse(_ snapshot: MatchSnapshot) -> MatchSnapshot {
        var next = snapshot
        guard next.phase == .countdown else { return snapshot }
        next.countdownRemaining -= 1
        if next.countdownRemaining <= 0 {
            next.phase = .active
            next.timeRemaining = next.config.durationSeconds
        }
        return next
    }

    private static func resetCombatStats(_ snapshot: inout MatchSnapshot) {
        for i in snapshot.players.indices {
            snapshot.players[i].hp = GameTuning.squadMaxHP
            snapshot.players[i].kills = 0
            snapshot.players[i].deaths = 0
            snapshot.players[i].tags = 0
        }
        snapshot.timeRemaining = snapshot.config.durationSeconds
        snapshot.winnerIDs = []
        snapshot.resultReason = ""
    }

    private static func assignTeamsIfNeeded(_ snapshot: inout MatchSnapshot) {
        guard snapshot.config.format == .teams else {
            for i in snapshot.players.indices { snapshot.players[i].team = .none }
            return
        }
        for i in snapshot.players.indices {
            snapshot.players[i].team = i % 2 == 0 ? .ember : .slate
        }
    }

    private static func isTied(_ snapshot: MatchSnapshot) -> Bool {
        let ranked = standings(snapshot)
        guard ranked.count >= 2 else { return false }
        if snapshot.config.format == .teams {
            return teamScore(snapshot, team: .ember) == teamScore(snapshot, team: .slate)
        }
        return ranked[0].kills == ranked[1].kills && ranked[0].hp == ranked[1].hp
    }

    public static func standings(_ snapshot: MatchSnapshot) -> [SquadPlayer] {
        snapshot.players.sorted {
            if $0.kills != $1.kills { return $0.kills > $1.kills }
            if $0.tags != $1.tags { return $0.tags > $1.tags }
            return $0.hp > $1.hp
        }
    }

    public static func teamScore(_ snapshot: MatchSnapshot, team: TeamID) -> Int {
        snapshot.players.filter { $0.team == team }.reduce(0) { $0 + $1.kills }
    }

    private static func finish(_ snapshot: inout MatchSnapshot, reason: String) -> MatchSnapshot {
        snapshot.phase = .result
        snapshot.resultReason = reason
        if snapshot.config.format == .teams {
            let ember = teamScore(snapshot, team: .ember)
            let slate = teamScore(snapshot, team: .slate)
            if ember == slate {
                snapshot.winnerIDs = snapshot.players.map(\.id)
            } else {
                let winner: TeamID = ember > slate ? .ember : .slate
                snapshot.winnerIDs = snapshot.players.filter { $0.team == winner }.map(\.id)
            }
        } else {
            let ranked = standings(snapshot)
            if let top = ranked.first {
                snapshot.winnerIDs = ranked.filter { $0.kills == top.kills && $0.tags == top.tags }.map(\.id)
            }
        }
        return snapshot
    }
}

public enum SquadCode {
    public static let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ")

    public static func generate(using rng: inout some RandomNumberGenerator) -> String {
        String((0..<4).map { _ in alphabet.randomElement(using: &rng)! })
    }

    public static func generate() -> String {
        var rng = SystemRandomNumberGenerator()
        return generate(using: &rng)
    }

    public static func normalize(_ raw: String) -> String {
        String(raw.uppercased().filter { alphabet.contains($0) }.prefix(4))
    }

    public static func isValid(_ raw: String) -> Bool {
        normalize(raw).count == 4
    }
}
