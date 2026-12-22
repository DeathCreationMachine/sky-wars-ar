import XCTest
@testable import SkyWarsCore

final class CombatAndMagazineTests: XCTestCase {
    func testWeakPointAppliesCritMultiplier() {
        let stats = Gunsmith.resolve(weaponID: .pulseSidearm, upgrades: .stock, evenFooting: true)
        let body = CombatMath.resolveHit(
            HitQuery(weapon: stats, aimingDownSights: true, distanceMeters: 4, hitWeakPoint: false)
        )
        let crit = CombatMath.resolveHit(
            HitQuery(weapon: stats, aimingDownSights: true, distanceMeters: 4, hitWeakPoint: true)
        )
        XCTAssertFalse(body.didCrit)
        XCTAssertTrue(crit.didCrit)
        XCTAssertGreaterThan(crit.appliedDamage, body.appliedDamage)
    }

    func testShielderFaceReducesBodyDamage() {
        let stats = Gunsmith.resolve(weaponID: .arcCarbine, upgrades: .stock, evenFooting: true)
        let open = CombatMath.resolveHit(
            HitQuery(weapon: stats, aimingDownSights: false, distanceMeters: 5, hitWeakPoint: false)
        )
        let shielded = CombatMath.resolveHit(
            HitQuery(
                weapon: stats,
                aimingDownSights: false,
                distanceMeters: 5,
                hitWeakPoint: false,
                targetIsShielder: true,
                hitShieldFace: true
            )
        )
        XCTAssertLessThan(shielded.appliedDamage, open.appliedDamage)
    }

    func testOutOfRangeDealsNoDamage() {
        let stats = Gunsmith.resolve(weaponID: .scatterRig, upgrades: .stock, evenFooting: true)
        let result = CombatMath.resolveHit(
            HitQuery(weapon: stats, aimingDownSights: false, distanceMeters: 40, hitWeakPoint: false)
        )
        XCTAssertTrue(result.outOfRange)
        XCTAssertEqual(result.appliedDamage, 0)
    }

    func testADSTightensSpread() {
        let stats = Gunsmith.resolve(weaponID: .ionSMG, upgrades: .stock, evenFooting: true)
        let hip = CombatMath.spreadDegrees(weapon: stats, aimingDownSights: false)
        let ads = CombatMath.spreadDegrees(weapon: stats, aimingDownSights: true)
        XCTAssertLessThan(ads, hip)
    }

    func testShieldAbsorbsBeforeHealth() {
        var vitals = VitalPool.soloFull
        let outcome = vitals.applyDamage(20)
        XCTAssertEqual(vitals.shield, GameTuning.soloMaxShield - 20)
        XCTAssertEqual(vitals.health, GameTuning.soloMaxHealth)
        XCTAssertEqual(outcome.healthDamaged, 0)
    }

    func testShieldBreakSpillsIntoHealth() {
        var vitals = VitalPool.soloFull
        let outcome = vitals.applyDamage(GameTuning.soloMaxShield + 15)
        XCTAssertTrue(outcome.shieldBroken)
        XCTAssertEqual(vitals.shield, 0)
        XCTAssertEqual(vitals.health, GameTuning.soloMaxHealth - 15)
    }

    func testMagazineFireReloadAndAutoRefill() {
        let stats = Gunsmith.resolve(weaponID: .pulseSidearm, upgrades: .stock, evenFooting: true)
        var mag = MagazineState(stats: stats)
        XCTAssertEqual(mag.ammoInMag, stats.magazineSize)

        for _ in 0..<stats.magazineSize {
            mag.cooldownRemaining = 0
            XCTAssertTrue(mag.tryFire(stats: stats))
        }
        XCTAssertEqual(mag.ammoInMag, 0)
        XCTAssertFalse(mag.tryFire(stats: stats))

        mag.tick(dt: GameTuning.autoRefillDelay + 0.01, stats: stats)
        XCTAssertTrue(mag.isReloading)
        mag.tick(dt: stats.reloadSeconds + 0.01, stats: stats)
        XCTAssertEqual(mag.ammoInMag, stats.magazineSize)
        XCTAssertFalse(mag.isReloading)
    }
}
