import Foundation

public enum StoreProductID: String, Codable, CaseIterable, Sendable {
    case starterPack = "com.khalidsaif.skywarsar.starter"
    case seasonPass = "com.khalidsaif.skywarsar.season"
    case skinPackSlate = "com.khalidsaif.skywarsar.skin.slate"
}

public struct StoreProduct: Equatable, Sendable, Identifiable {
    public var id: StoreProductID
    public var title: String
    public var detail: String
    public var cosmeticOnly: Bool
    public var grantsPayToWin: Bool

    public init(
        id: StoreProductID,
        title: String,
        detail: String,
        cosmeticOnly: Bool = true,
        grantsPayToWin: Bool = false
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.cosmeticOnly = cosmeticOnly
        self.grantsPayToWin = grantsPayToWin
    }
}

public enum StoreCatalog {
    public static let products: [StoreProduct] = [
        StoreProduct(
            id: .starterPack,
            title: "Starter Pack",
            detail: "Cosmetic wraps for Pulse Sidearm and Arc Carbine. No combat stats."
        ),
        StoreProduct(
            id: .seasonPass,
            title: "Season Pass",
            detail: "Season cosmetic track. Earn match progress by playing. No loot boxes."
        ),
        StoreProduct(
            id: .skinPackSlate,
            title: "Slate Finish Set",
            detail: "Matte slate weapon finishes. Visual only."
        )
    ]

    public static var isFair: Bool {
        products.allSatisfy { $0.cosmeticOnly && !$0.grantsPayToWin }
    }
}
