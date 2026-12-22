import SkyWarsCore
import SwiftUI

struct ArmoryView: View {
    @ObservedObject var model: AppModel
    @State private var inspectedWeapon: WeaponID

    init(model: AppModel) {
        self.model = model
        self._inspectedWeapon = State(initialValue: model.profile.selectedWeapon)
    }

    private var meta: BlasterMetadata {
        GameCatalog.blaster(for: inspectedWeapon)
    }

    private var isUnlocked: Bool {
        model.unlockedWeapons.contains(inspectedWeapon)
    }

    private var isEquipped: Bool {
        model.profile.selectedWeapon == inspectedWeapon
    }

    private var stats: ResolvedWeaponStats {
        Gunsmith.resolve(
            weaponID: inspectedWeapon,
            upgrades: model.profile.upgrades(for: inspectedWeapon),
            evenFooting: false
        )
    }

    var body: some View {
        VStack(spacing: 8) {
            // Header
            HStack {
                Text("ARMORY & GUNSMITH")
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Text("• DRAG TO ROTATE 360°")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(SkyTheme.cyan)
                Spacer()
                HStack(spacing: 5) {
                    Image(systemName: "bolt.circle.fill")
                        .foregroundStyle(SkyTheme.amber)
                    Text("\(model.profile.credits) CR")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .glassCard(cornerRadius: 18, highlight: SkyTheme.amber.opacity(0.45))
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            // Main Split: 3D Preview + Inspector
            HStack(spacing: 14) {
                // Left: 3D Blaster Turntable + Weapon Selector Strip
                VStack(spacing: 8) {
                    ZStack(alignment: .topLeading) {
                        BlasterShowcaseView(
                            kind: .blaster(
                                modelName: meta.modelName,
                                finishID: model.equippedFinishID
                            ),
                            interactiveRotation: true,
                            showPedestal: true
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(meta.displayName.uppercased())
                                .font(.system(size: 18, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Text(meta.subtitle)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(SkyTheme.cyan)
                        }
                        .padding(10)
                    }
                    .glassCard(cornerRadius: 14, highlight: SkyTheme.cyanStroke)

                    // 6-Blaster Selector Strip
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(GameCatalog.blasters) { blaster in
                                let selected = blaster.id == inspectedWeapon
                                let owned = model.unlockedWeapons.contains(blaster.id)
                                Button {
                                    inspectedWeapon = blaster.id
                                    model.audio.play(.uiTap)
                                    model.haptics.play(.uiTap)
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 4) {
                                            Text(blaster.displayName)
                                                .font(.system(size: 11, weight: .black, design: .rounded))
                                                .foregroundStyle(selected ? SkyTheme.navyDeep : .white)
                                                .lineLimit(1)
                                            if !owned {
                                                Image(systemName: "lock.fill")
                                                    .font(.system(size: 9))
                                                    .foregroundStyle(selected ? SkyTheme.navyDeep : SkyTheme.amber)
                                            }
                                        }
                                        Text(owned ? (model.profile.selectedWeapon == blaster.id ? "EQUIPPED" : "OWNED") : "\(blaster.unlockCost) CR")
                                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                                            .foregroundStyle(selected ? SkyTheme.navyDeep.opacity(0.85) : SkyTheme.textSecondary)
                                    }
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 7)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(selected ? SkyTheme.cyan : SkyTheme.navyPanel.opacity(0.85))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(selected ? SkyTheme.cyanBright : SkyTheme.cardStroke, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                // Right Panel: Finishes, Stat Bars, Equip/Unlock CTA
                VStack(alignment: .leading, spacing: 10) {
                    // Finish Swatches
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("FINISH")
                                .font(.system(size: 11, weight: .heavy, design: .rounded))
                                .foregroundStyle(SkyTheme.textSecondary)
                            Spacer()
                            Text(model.equippedFinish.name)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(SkyTheme.cyan)
                        }

                        HStack(spacing: 8) {
                            ForEach(GameCatalog.finishes) { finish in
                                let active = model.equippedFinishID == finish.id
                                let owned = model.unlockedFinishes.contains(finish.id)
                                Button {
                                    model.selectOrUnlockFinish(finish)
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(
                                                LinearGradient(
                                                    colors: [finish.primaryColor, finish.accentColor],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                            .frame(width: 30, height: 30)
                                        if !owned {
                                            Image(systemName: "lock.fill")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(.white)
                                                .shadow(radius: 2)
                                        }
                                    }
                                    .overlay(
                                        Circle()
                                            .strokeBorder(active ? SkyTheme.cyanBright : Color.white.opacity(0.25), lineWidth: active ? 2.5 : 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Divider().background(Color.white.opacity(0.14))

                    // Stat Comparison Bars
                    VStack(spacing: 7) {
                        StatBarRow(label: "DAMAGE", valueText: "\(Int(stats.damage.rounded()))", fraction: min(1.0, stats.damage / 70.0), color: SkyTheme.cyan)
                        StatBarRow(label: "FIRE RATE", valueText: "\(Int(stats.roundsPerMinute.rounded())) RPM", fraction: min(1.0, stats.roundsPerMinute / 650.0), color: SkyTheme.amber)
                        StatBarRow(label: "RANGE", valueText: "\(Int(stats.rangeMeters.rounded()))m", fraction: min(1.0, stats.rangeMeters / 35.0), color: SkyTheme.emerald)
                        StatBarRow(label: "AMMO", valueText: "\(stats.magazineSize) MAG", fraction: min(1.0, Double(stats.magazineSize) / 36.0), color: SkyTheme.cyanBright)
                    }

                    Spacer(minLength: 2)

                    // Action Button
                    Button {
                        model.selectOrUnlockWeapon(inspectedWeapon)
                    } label: {
                        HStack {
                            Image(systemName: isEquipped ? "checkmark.circle.fill" : (isUnlocked ? "bolt.fill" : "lock.open.fill"))
                            Text(isEquipped ? "EQUIPPED" : (isUnlocked ? "EQUIP BLASTER" : "UNLOCK • \(meta.unlockCost) CR"))
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .tracking(0.6)
                        }
                        .foregroundStyle(isEquipped ? .white : SkyTheme.navyDeep)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(isEquipped ? SkyTheme.emerald.opacity(0.32) : (isUnlocked ? SkyTheme.cyan : SkyTheme.amber))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(isEquipped ? SkyTheme.emerald : Color.clear, lineWidth: 1.2)
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(12)
                .frame(width: 266)
                .glassCard(cornerRadius: 14)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
        }
    }
}

private struct StatBarRow: View {
    let label: String
    let valueText: String
    let fraction: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label)
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundStyle(SkyTheme.textSecondary)
                Spacer()
                Text(valueText)
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.14))
                    Capsule().fill(color)
                        .frame(width: max(8, geo.size.width * fraction))
                }
            }
            .frame(height: 6)
        }
    }
}
