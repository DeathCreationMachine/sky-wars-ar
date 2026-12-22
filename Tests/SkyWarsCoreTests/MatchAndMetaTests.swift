import XCTest
@testable import SkyWarsCore

final class MatchAndMetaTests: XCTestCase {
    func testLobbyRequiresMinimumPlayersThenCountdownAndActive() {
        var match = MatchSnapshot(config: MatchConfig(format: .freeForAll, evenFooting: true, squadCode: "ABCD"))
        match = MatchStateMachine.reduce(match, event: .upsertPlayer(SquadPlayer(id: "a", displayName: "A", isHost: true)))
        match = MatchStateMachine.reduce(match, event: .hostStart)
        XCTAssertEqual(match.phase, .lobby)

        match = MatchStateMachine.reduce(match, event: .upsertPlayer(SquadPlayer(id: "b", displayName: "B")))
        match = MatchStateMachine.reduce(match, event: .hostStart)
        XCTAssertEqual(match.phase, .countdown)

        match = MatchStateMachine.countdownPulse(match)
        match = MatchStateMachine.countdownPulse(match)
        match = MatchStateMachine.countdownPulse(match)
        XCTAssertEqual(match.phase, .active)
        XCTAssertEqual(match.players[0].hp, GameTuning.squadMaxHP)
    }

    func testFriendlyFireIgnoredAndEliminationScoresKill() {
        var match = MatchSnapshot(config: MatchConfig(format: .teams, evenFooting: true, squadCode: "TEAM"))
        match = MatchStateMachine.reduce(match, event: .upsertPlayer(SquadPlayer(id: "a", displayName: "A", isHost: true)))
        match = MatchStateMachine.reduce(match, event: .upsertPlayer(SquadPlayer(id: "b", displayName: "B")))
        match = MatchStateMachine.reduce(match, event: .upsertPlayer(SquadPlayer(id: "c", displayName: "C")))
        match = MatchStateMachine.reduce(match, event: .hostStart)
        match.phase = .active

        let ember = match.players.first { $0.team == .ember }!
        let sameTeam = match.players.first { $0.team == .ember && $0.id != ember.id }
        if let sameTeam {
            let before = match
            match = MatchStateMachine.reduce(match, event: .applyHit(shooterID: ember.id, targetID: sameTeam.id, damage: 50))
            XCTAssertEqual(match.players.first { $0.id == sameTeam.id }?.hp, before.players.first { $0.id == sameTeam.id }?.hp)
        }

        let foe = match.players.first { $0.team == .slate }!
        match = MatchStateMachine.reduce(match, event: .applyHit(shooterID: ember.id, targetID: foe.id, damage: 500))
        XCTAssertEqual(match.players.first { $0.id == foe.id }?.hp, 0)
        XCTAssertEqual(match.players.first { $0.id == ember.id }?.kills, 1)
    }

    func testTiedActiveMatchEntersSuddenDeath() {
        var match = MatchSnapshot(config: MatchConfig(format: .freeForAll, durationSeconds: 1, squadCode: "TIE1"))
        match = MatchStateMachine.reduce(match, event: .upsertPlayer(SquadPlayer(id: "a", displayName: "A", isHost: true)))
        match = MatchStateMachine.reduce(match, event: .upsertPlayer(SquadPlayer(id: "b", displayName: "B")))
        match.phase = .active
        match.timeRemaining = 0.2
        match = MatchStateMachine.reduce(match, event: .tick(0.3))
        XCTAssertEqual(match.phase, .suddenDeath)
    }

    func testSupplyOddsAreTransparentAndSumToOne() {
        XCTAssertEqual(SupplyDrop.oddsSum(), 1.0, accuracy: 0.0001)
        XCTAssertEqual(SupplyDrop.publishedOdds.count, 4)
        XCTAssertTrue(SupplyDrop.catalog.allSatisfy(\.cosmeticOnly))
        XCTAssertFalse(SupplyDrop.canClaim(lastClaimDay: "2026-12-22", today: "2026-12-22", playedToday: true))
        XCTAssertFalse(SupplyDrop.canClaim(lastClaimDay: nil, today: "2026-12-22", playedToday: false))
        XCTAssertTrue(SupplyDrop.canClaim(lastClaimDay: nil, today: "2026-12-22", playedToday: true))
    }

    func testSupplyRollIsDeterministicWithSeededGenerator() {
        var rng = SeededGenerator(seed: 42)
        let first = SupplyDrop.roll(dayStamp: "2026-12-22", using: &rng, at: Date(timeIntervalSince1970: 0))
        var rng2 = SeededGenerator(seed: 42)
        let second = SupplyDrop.roll(dayStamp: "2026-12-22", using: &rng2, at: Date(timeIntervalSince1970: 0))
        XCTAssertEqual(first.item.id, second.item.id)
    }

    func testProfileRoundTripAndUpgradeSpend() throws {
        var profile = PlayerProfile(credits: 200)
        XCTAssertTrue(profile.applyUpgrade(weapon: .pulseSidearm, track: .barrel))
        XCTAssertEqual(profile.upgrades(for: .pulseSidearm).barrel, 1)
        XCTAssertEqual(profile.credits, 200 - Gunsmith.upgradeCost(currentTier: 0))

        let data = try ProfileCoding.encode(profile)
        let decoded = try ProfileCoding.decode(data)
        XCTAssertEqual(decoded, profile)

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("skywars-profile-\(UUID().uuidString).json")
        let store = FileProfileStore(url: url)
        store.save(profile)
        XCTAssertEqual(store.load(), profile)
        try? FileManager.default.removeItem(at: url)
    }

    func testHitPacketRoundTripAndAuthority() throws {
        let hit = HitPayload(
            shooterID: "a",
            targetID: "b",
            damage: 22,
            weaponID: .pulseSidearm,
            clientTime: 12,
            lockConfidence: 0.9
        )
        let data = try PacketCodec.wrap(kind: .hit, matchID: "m1", senderID: "a", sequence: 3, payload: hit)
        let packet = try PacketCodec.unwrap(data)
        XCTAssertEqual(packet.kind, .hit)
        let decoded = try PacketCodec.decode(HitPayload.self, from: packet.payload)
        XCTAssertEqual(decoded, hit)
        XCTAssertTrue(HitAuthority.accepts(decoded))
        var weak = hit
        weak.lockConfidence = 0.2
        XCTAssertFalse(HitAuthority.accepts(weak))
    }

    func testSquadCodeNormalizationAndStoreFairness() {
        XCTAssertEqual(SquadCode.normalize("ab-cd"), "ABCD")
        XCTAssertTrue(SquadCode.isValid("WXYZ"))
        XCTAssertFalse(SquadCode.isValid("AB"))
        XCTAssertTrue(StoreCatalog.isFair)
        XCTAssertEqual(StoreCatalog.products.count, 3)
    }

    func testTagCardAccuracy() {
        let card = TagCard(
            matchID: "m",
            mode: .squadFFA,
            localPlayerID: "a",
            kills: 2,
            deaths: 1,
            tags: 8,
            shotsFired: 10,
            shotsHit: 4,
            wavesCleared: 0,
            score: 200,
            events: [],
            winnerIDs: ["a"],
            evenFooting: true
        )
        XCTAssertEqual(card.accuracy, 0.4, accuracy: 0.0001)
        XCTAssertTrue(card.didWin)
    }
}

struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
