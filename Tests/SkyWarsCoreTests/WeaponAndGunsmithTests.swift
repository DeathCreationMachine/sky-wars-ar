import XCTest
@testable import SkyWarsCore

final class WeaponAndGunsmithTests: XCTestCase {
    func testCatalogContainsSixOriginalBlasters() {
        XCTAssertEqual(WeaponCatalog.all.count, 6)
        XCTAssertEqual(Set(WeaponCatalog.all.map(\.id)), Set(WeaponID.allCases))
        XCTAssertEqual(WeaponCatalog.definition(for: .pulseSidearm).displayName, "Pulse Sidearm")
        XCTAssertEqual(WeaponCatalog.definition(for: .scatterRig).pelletCount, 6)
        XCTAssertTrue(WeaponCatalog.definition(for: .novaLauncher).splash)
    }

    func testBarrelRaisesDamageAndRange() {
        let stock = Gunsmith.resolve(weaponID: .railLance, upgrades: .stock, evenFooting: false)
        let upgraded = Gunsmith.resolve(
            weaponID: .railLance,
            upgrades: UpgradeTiers(barrel: 5, core: 0, optics: 0),
            evenFooting: false
        )
        XCTAssertGreaterThan(upgraded.damage, stock.damage)
        XCTAssertGreaterThan(upgraded.rangeMeters, stock.rangeMeters)
        XCTAssertEqual(upgraded.magazineSize, stock.magazineSize)
    }

    func testCoreRaisesFireRateAndMagazine() {
        let stock = Gunsmith.resolve(weaponID: .ionSMG, upgrades: .stock, evenFooting: false)
        let upgraded = Gunsmith.resolve(
            weaponID: .ionSMG,
            upgrades: UpgradeTiers(barrel: 0, core: 4, optics: 0),
            evenFooting: false
        )
        XCTAssertGreaterThan(upgraded.roundsPerMinute, stock.roundsPerMinute)
        XCTAssertEqual(upgraded.magazineSize, stock.magazineSize + 8)
    }

    func testOpticsTightenSpreadAndRaiseCrit() {
        let stock = Gunsmith.resolve(weaponID: .arcCarbine, upgrades: .stock, evenFooting: false)
        let upgraded = Gunsmith.resolve(
            weaponID: .arcCarbine,
            upgrades: UpgradeTiers(barrel: 0, core: 0, optics: 5),
            evenFooting: false
        )
        XCTAssertLessThan(upgraded.hipSpreadDegrees, stock.hipSpreadDegrees)
        XCTAssertGreaterThan(upgraded.critMultiplier, stock.critMultiplier)
    }

    func testEvenFootingIgnoresUpgrades() {
        let boosted = UpgradeTiers(barrel: 5, core: 5, optics: 5)
        let even = Gunsmith.resolve(weaponID: .novaLauncher, upgrades: boosted, evenFooting: true)
        let stock = Gunsmith.resolve(weaponID: .novaLauncher, upgrades: .stock, evenFooting: false)
        XCTAssertEqual(even, stock)
    }

    func testUpgradeCostScalesWithTier() {
        XCTAssertEqual(Gunsmith.upgradeCost(currentTier: 0), GameTuning.upgradeCreditCostBase)
        XCTAssertGreaterThan(Gunsmith.upgradeCost(currentTier: 3), Gunsmith.upgradeCost(currentTier: 1))
    }
}
