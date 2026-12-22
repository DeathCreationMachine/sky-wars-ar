import SwiftUI
import SkyWarsCore

struct ArmoryView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("ARMORY")
                    .font(Theme.header)
                    .foregroundStyle(Theme.text)
                Spacer()
                GhostButton(title: "BACK") { model.go(.home) }
            }

            HStack(alignment: .top, spacing: 16) {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(WeaponCatalog.all, id: \.id) { weapon in
                            Button {
                                model.selectWeapon(weapon.id)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(weapon.displayName.uppercased())
                                            .font(Theme.title)
                                            .foregroundStyle(Theme.text)
                                        Text(weapon.role.uppercased())
                                            .font(Theme.micro)
                                            .foregroundStyle(Theme.muted)
                                    }
                                    Spacer()
                                    if model.profile.selectedWeapon == weapon.id {
                                        Text("EQUIPPED")
                                            .font(Theme.micro)
                                            .foregroundStyle(Theme.accent)
                                    }
                                }
                                .padding(12)
                                .background(Theme.surface)
                                .hairline(model.profile.selectedWeapon == weapon.id ? Theme.accent : Theme.hairline)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxWidth: 340)

                VStack(alignment: .leading, spacing: 12) {
                    let stats = Gunsmith.resolve(
                        weaponID: model.profile.selectedWeapon,
                        upgrades: model.profile.upgrades(for: model.profile.selectedWeapon),
                        evenFooting: false
                    )
                    statLine("DAMAGE", String(format: "%.1f", stats.damage))
                    statLine("RPM", String(format: "%.0f", stats.roundsPerMinute))
                    statLine("MAG", "\(stats.magazineSize)")
                    statLine("SPREAD", String(format: "%.2f", stats.hipSpreadDegrees))
                    statLine("RANGE", String(format: "%.1f m", stats.rangeMeters))
                    statLine("CRIT", String(format: "%.2fx", stats.critMultiplier))

                    Spacer()

                    upgradeButton(.barrel, "BARREL")
                    upgradeButton(.core, "CORE")
                    upgradeButton(.optics, "OPTICS")

                    Text("CREDITS \(model.profile.credits)")
                        .font(Theme.readout)
                        .foregroundStyle(Theme.muted)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface)
                .hairline()
            }
        }
        .padding(20)
        .background(Theme.bg)
    }

    private func statLine(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(Theme.micro).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).font(Theme.readout).foregroundStyle(Theme.text)
        }
    }

    private func upgradeButton(_ track: UpgradeTrack, _ label: String) -> some View {
        let tier = model.profile.upgrades(for: model.profile.selectedWeapon).tier(for: track)
        let cost = Gunsmith.upgradeCost(currentTier: tier)
        return Button {
            model.upgrade(track)
        } label: {
            HStack {
                Text("\(label)  LV \(tier)")
                    .font(Theme.readout)
                    .foregroundStyle(Theme.text)
                Spacer()
                Text(tier >= GameTuning.maxUpgradeTier ? "MAX" : "\(cost) CR")
                    .font(Theme.micro)
                    .foregroundStyle(Theme.muted)
            }
            .padding(12)
            .background(Theme.bg)
            .hairline()
        }
        .buttonStyle(.plain)
        .disabled(tier >= GameTuning.maxUpgradeTier)
    }
}
