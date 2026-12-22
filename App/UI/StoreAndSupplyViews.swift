import SwiftUI
import SkyWarsCore

struct StoreView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var storeKit: StoreService

    init(model: AppModel) {
        self.model = model
        self.storeKit = model.storeKit
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("STORE")
                    .font(Theme.header)
                    .foregroundStyle(Theme.text)
                Spacer()
                GhostButton(title: "BACK") { model.go(.home) }
            }

            Text(storeKit.status.uppercased())
                .font(Theme.readout)
                .foregroundStyle(Theme.muted)

            ForEach(StoreCatalog.products) { product in
                VStack(alignment: .leading, spacing: 6) {
                    Text(product.title.uppercased())
                        .font(Theme.title)
                        .foregroundStyle(Theme.text)
                    Text(product.detail)
                        .font(Theme.body)
                        .foregroundStyle(Theme.muted)
                    Text("COSMETIC ONLY")
                        .font(Theme.micro)
                        .foregroundStyle(Theme.accent)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface)
                .hairline()
            }

            Text("NO LOOT BOXES. NO PAY TO WIN. CHARGES STAY OFF UNTIL STOREKIT IS CONFIGURED.")
                .font(Theme.micro)
                .foregroundStyle(Theme.muted)

            Spacer()
        }
        .padding(20)
        .background(Theme.bg)
        .task { await storeKit.refresh() }
    }
}

struct SupplyDropView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("SUPPLY DROP")
                    .font(Theme.header)
                    .foregroundStyle(Theme.text)
                Spacer()
                GhostButton(title: "BACK") { model.go(.home) }
            }

            Text("EARNED ONLY BY PLAYING TODAY. ODDS ARE PUBLIC.")
                .font(Theme.readout)
                .foregroundStyle(Theme.muted)

            ForEach(SupplyDrop.publishedOdds, id: \.rarity) { odds in
                HStack {
                    Text(odds.rarity.rawValue.uppercased())
                        .font(Theme.readout)
                        .foregroundStyle(Theme.text)
                    Spacer()
                    Text(String(format: "%.0f%%", odds.probability * 100))
                        .font(Theme.readout)
                        .foregroundStyle(Theme.muted)
                }
                .padding(10)
                .hairline()
            }

            TacticalButton(
                title: model.canClaimSupply ? "CLAIM TODAY" : (model.playedToday ? "ALREADY CLAIMED" : "PLAY TO EARN"),
                enabled: model.canClaimSupply
            ) {
                model.claimSupply()
            }

            if !model.statusLine.isEmpty {
                Text(model.statusLine.uppercased())
                    .font(Theme.readout)
                    .foregroundStyle(Theme.accent)
            }

            Text("OWNED  \(model.profile.ownedCosmetics.count)")
                .font(Theme.micro)
                .foregroundStyle(Theme.muted)

            Spacer()
        }
        .padding(20)
        .background(Theme.bg)
    }
}
