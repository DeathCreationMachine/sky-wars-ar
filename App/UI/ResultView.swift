import SwiftUI
import SkyWarsCore

struct ResultView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        let card = model.lastCard
        VStack(alignment: .leading, spacing: 16) {
            Text("TAG CARD")
                .font(Theme.header)
                .foregroundStyle(Theme.text)
            Text((card?.didWin == true ? "MATCH COMPLETE" : "RUN ENDED").uppercased())
                .font(Theme.micro)
                .foregroundStyle(Theme.muted)

            HStack(spacing: 12) {
                metric("SCORE", "\(card?.score ?? 0)")
                metric("K / D", "\(card?.kills ?? 0) / \(card?.deaths ?? 0)")
                metric("ACC", String(format: "%.0f%%", (card?.accuracy ?? 0) * 100))
                metric("WAVE", "\(card?.wavesCleared ?? 0)")
            }

            Text("MODE  \(card?.mode.rawValue.uppercased() ?? "-")")
                .font(Theme.readout)
                .foregroundStyle(Theme.muted)

            Spacer()

            HStack(spacing: 8) {
                TacticalButton(title: "HOME") { model.go(.home) }
                GhostButton(title: "ARMORY") { model.go(.armory) }
                GhostButton(title: "SUPPLY") { model.go(.supply) }
            }
        }
        .padding(24)
        .background(Theme.bg)
    }

    private func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(Theme.micro)
                .foregroundStyle(Theme.muted)
            Text(value)
                .font(Theme.readoutLarge)
                .foregroundStyle(Theme.text)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface)
        .hairline()
    }
}
