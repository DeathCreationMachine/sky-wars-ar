import Foundation
import SkyWarsCore
import StoreKit

/// StoreKit 2 placeholder. Products stay unloaded until App Store Connect IDs are configured.
@MainActor
final class StoreService: ObservableObject {
    @Published var products: [Product] = []
    @Published var status = "Purchases are not configured. Catalog is cosmetic only."
    @Published var isConfigured = false

    func refresh() async {
        do {
            let ids = StoreProductID.allCases.map(\.rawValue)
            let loaded = try await Product.products(for: ids)
            products = loaded
            isConfigured = !loaded.isEmpty
            status = loaded.isEmpty
                ? "No App Store products are configured yet. Nothing can be charged."
                : "Cosmetic catalog loaded. No pay-to-win items."
        } catch {
            status = "Store unavailable on this device. No charge attempted."
        }
    }

    func purchase(_ product: Product) async {
        status = "Purchase flow is wired but held until store configuration is complete."
        _ = product
    }
}
