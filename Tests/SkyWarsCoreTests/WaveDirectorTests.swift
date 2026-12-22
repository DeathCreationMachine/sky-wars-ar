import XCTest
@testable import SkyWarsCore

final class WaveDirectorTests: XCTestCase {
    func testBossesAppearEveryFiveWavesInNamedOrder() {
        XCTAssertFalse(WaveDirector.plan(for: 1, endless: false).isBoss)
        XCTAssertEqual(WaveDirector.plan(for: 5, endless: false).boss?.kind, .coreGuardian)
        XCTAssertEqual(WaveDirector.plan(for: 10, endless: false).boss?.kind, .bastion)
        XCTAssertEqual(WaveDirector.plan(for: 15, endless: false).boss?.kind, .twinOrbit)
        XCTAssertEqual(WaveDirector.plan(for: 20, endless: false).boss?.kind, .eclipse)
        XCTAssertEqual(WaveDirector.plan(for: 25, endless: false).boss?.kind, .apex)
        XCTAssertEqual(WaveDirector.plan(for: 30, endless: true).boss?.kind, .coreGuardian)
        XCTAssertEqual(WaveDirector.plan(for: 30, endless: true).boss?.cycle, 1)
    }

    func testLaterWavesScaleAndIntroduceArchetypes() {
        let early = WaveDirector.plan(for: 1, endless: false)
        let later = WaveDirector.plan(for: 8, endless: false)
        XCTAssertGreaterThan(later.drones.count, early.drones.count)
        XCTAssertTrue(later.drones.contains { $0.archetype == .sniper })
        XCTAssertTrue(later.drones.contains { $0.archetype == .shielder })
        XCTAssertTrue(WaveDirector.plan(for: 3, endless: false).drones.contains { $0.archetype == .swarmer })
        XCTAssertGreaterThan(later.difficultyScale, early.difficultyScale)
    }

    func testCampaignClearsAtWaveCap() {
        XCTAssertTrue(WaveDirector.isCampaignComplete(afterWave: 50, endless: false))
        XCTAssertFalse(WaveDirector.isCampaignComplete(afterWave: 50, endless: true))
        XCTAssertFalse(WaveDirector.isCampaignComplete(afterWave: 49, endless: false))
    }

    func testSoloRunAdvancesAndDefeats() {
        var run = SoloRunState(endless: false)
        let plan = run.beginNextWave()
        XCTAssertEqual(run.wave, 1)
        XCTAssertEqual(run.remainingHostiles, plan.drones.count)
        while run.remainingHostiles > 0 {
            run.registerHostileDown(scoreValue: 10)
        }
        XCTAssertEqual(run.creditsEarned, GameTuning.creditsPerSoloWave)
        run.applyIncomingDamage(1_000)
        XCTAssertTrue(run.isDefeated)
    }
}
