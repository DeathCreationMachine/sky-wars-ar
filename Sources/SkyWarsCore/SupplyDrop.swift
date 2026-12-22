import Foundation

public struct SupplyOdds: Equatable, Sendable {
    public var rarity: SupplyRarity
    public var probability: Double

    public init(rarity: SupplyRarity, probability: Double) {
        self.rarity = rarity
        self.probability = probability
    }
}

public struct SupplyItem: Codable, Equatable, Sendable, Hashable, Identifiable {
    public var id: String
    public var name: String
    public var rarity: SupplyRarity
    public var cosmeticOnly: Bool

    public init(id: String, name: String, rarity: SupplyRarity, cosmeticOnly: Bool = true) {
        self.id = id
        self.name = name
        self.rarity = rarity
        self.cosmeticOnly = cosmeticOnly
    }
}

public struct SupplyDropResult: Codable, Equatable, Sendable {
    public var dayStamp: String
    public var item: SupplyItem
    public var rolledAt: Date

    public init(dayStamp: String, item: SupplyItem, rolledAt: Date) {
        self.dayStamp = dayStamp
        self.item = item
        self.rolledAt = rolledAt
    }
}

public enum SupplyDrop {
    public static let catalog: [SupplyItem] = [
        SupplyItem(id: "skin.sidearm.slate", name: "Sidearm Slate Finish", rarity: .common),
        SupplyItem(id: "skin.carbine.field", name: "Carbine Field Coat", rarity: .common),
        SupplyItem(id: "skin.smg.night", name: "Ion Night Coat", rarity: .common),
        SupplyItem(id: "skin.scatter.dust", name: "Scatter Dust Coat", rarity: .uncommon),
        SupplyItem(id: "skin.rail.matte", name: "Rail Matte Wrap", rarity: .uncommon),
        SupplyItem(id: "skin.nova.ember", name: "Nova Ember Wrap", rarity: .rare),
        SupplyItem(id: "skin.guardian.mark", name: "Guardian Mark", rarity: .rare),
        SupplyItem(id: "skin.apex.seal", name: "Apex Seal", rarity: .exotic)
    ]

    public static var publishedOdds: [SupplyOdds] {
        [
            SupplyOdds(rarity: .common, probability: GameTuning.supplyDropCommon),
            SupplyOdds(rarity: .uncommon, probability: GameTuning.supplyDropUncommon),
            SupplyOdds(rarity: .rare, probability: GameTuning.supplyDropRare),
            SupplyOdds(rarity: .exotic, probability: GameTuning.supplyDropExotic)
        ]
    }

    public static func oddsSum() -> Double {
        publishedOdds.reduce(0) { $0 + $1.probability }
    }

    public static func dayStamp(for date: Date, calendar: Calendar = Calendar(identifier: .gregorian)) -> String {
        let comps = calendar.dateComponents(in: TimeZone(secondsFromGMT: 0)!, from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }

    public static func canClaim(lastClaimDay: String?, today: String, playedToday: Bool) -> Bool {
        playedToday && lastClaimDay != today
    }

    public static func roll(
        dayStamp: String,
        using rng: inout some RandomNumberGenerator,
        at date: Date = Date()
    ) -> SupplyDropResult {
        let rarity = rollRarity(using: &rng)
        let pool = catalog.filter { $0.rarity == rarity }
        let item = pool.randomElement(using: &rng) ?? catalog[0]
        return SupplyDropResult(dayStamp: dayStamp, item: item, rolledAt: date)
    }

    public static func rollRarity(using rng: inout some RandomNumberGenerator) -> SupplyRarity {
        let value = Double.random(in: 0..<1, using: &rng)
        var cursor = 0.0
        for odds in publishedOdds {
            cursor += odds.probability
            if value < cursor { return odds.rarity }
        }
        return .common
    }
}
