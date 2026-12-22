import SwiftUI
import SkyWarsCore

struct HomeView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                Text("SKY WARS AR : LASER TAG")
                    .font(Theme.header)
                    .foregroundStyle(Theme.text)
                Text("AR LASER TAG & DRONES")
                    .font(Theme.micro)
                    .foregroundStyle(Theme.muted)

                modeBlock(
                    title: "SOLO WAVES",
                    detail: "50-wave campaign in your room",
                    actionTitle: "PLAY"
                ) {
                    model.soloEndless = false
                    model.go(.solo)
                }

                GhostButton(title: "ENDLESS") {
                    model.soloEndless = true
                    model.go(.solo)
                }

                modeBlock(
                    title: "SQUAD TAG",
                    detail: "Local match, no backend",
                    actionTitle: "LOBBY"
                ) {
                    model.go(.lobby)
                }

                Spacer()

                HStack(spacing: 8) {
                    GhostButton(title: "ARMORY") { model.go(.armory) }
                    GhostButton(title: "SUPPLY") { model.go(.supply) }
                    GhostButton(title: "STORE") { model.go(.store) }
                    GhostButton(title: "SAFETY") { model.go(.safety) }
                }

                Text("CAMERA STAYS ON THIS DEVICE")
                    .font(Theme.micro)
                    .foregroundStyle(Theme.muted)
            }
            .padding(24)
            .frame(maxWidth: 360, alignment: .leading)

            Rectangle().fill(Theme.hairline).frame(width: 1)

            VStack(alignment: .leading, spacing: 12) {
                Text("LOADOUT")
                    .font(Theme.micro)
                    .foregroundStyle(Theme.muted)
                Text(WeaponCatalog.definition(for: model.profile.selectedWeapon).displayName.uppercased())
                    .font(Theme.title)
                    .foregroundStyle(Theme.text)
                Text(WeaponCatalog.definition(for: model.profile.selectedWeapon).role.uppercased())
                    .font(Theme.readout)
                    .foregroundStyle(Theme.muted)

                Spacer()

                upgradeRow(.barrel, label: "BARREL")
                upgradeRow(.core, label: "CORE")
                upgradeRow(.optics, label: "OPTICS")

                HStack {
                    Text("CREDITS")
                        .font(Theme.micro)
                        .foregroundStyle(Theme.muted)
                    Spacer()
                    Text("\(model.profile.credits)")
                        .font(Theme.readoutLarge)
                        .foregroundStyle(Theme.text)
                }
                .padding(.top, 8)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface)
        }
        .background(Theme.bg)
    }

    private func modeBlock(title: String, detail: String, actionTitle: String, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(Theme.title)
                .foregroundStyle(Theme.text)
            Text(detail)
                .font(Theme.body)
                .foregroundStyle(Theme.muted)
            TacticalButton(title: actionTitle, action: action)
        }
        .padding(14)
        .background(Theme.surface)
        .hairline()
    }

    private func upgradeRow(_ track: UpgradeTrack, label: String) -> some View {
        let tier = model.profile.upgrades(for: model.profile.selectedWeapon).tier(for: track)
        return HStack {
            Text(label)
                .font(Theme.readout)
                .foregroundStyle(Theme.text)
            Spacer()
            Text("LV \(tier)")
                .font(Theme.readout)
                .foregroundStyle(Theme.muted)
        }
        .padding(12)
        .background(Theme.bg)
        .hairline()
    }
}
