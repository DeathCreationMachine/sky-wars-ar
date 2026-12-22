import SkyWarsCore
import SwiftUI

struct HomeView: View {
    @ObservedObject var model: AppModel

    private var upgrades: UpgradeTiers {
        model.profile.upgrades(for: model.profile.selectedWeapon)
    }

    var body: some View {
        VStack(spacing: 10) {
            // Top Header
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Sky Wars AR : Laser Tag")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Spacer()

                // Rank / XP Pill
                HStack(spacing: 8) {
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(SkyTheme.cyan)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("RANK \(model.rankNumber) • \(model.rankTitle)")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.16))
                                Capsule().fill(SkyTheme.cyan)
                                    .frame(width: max(6, geo.size.width * model.rankProgress))
                            }
                        }
                        .frame(width: 72, height: 4)
                    }
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .glassCard(cornerRadius: 20, highlight: SkyTheme.cyanStroke)

                // Credits Pill
                HStack(spacing: 5) {
                    Image(systemName: "bolt.circle.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(SkyTheme.amber)
                    Text("\(model.profile.credits) CR")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .glassCard(cornerRadius: 20, highlight: SkyTheme.amber.opacity(0.5))

                // Settings Gear
                Button {
                    model.audio.play(.uiTap)
                    model.showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .glassCard(cornerRadius: 18)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("home-settings")
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            // Main 3-Column Hero Stage (matches mockup-3-armory-home)
            HStack(spacing: 14) {
                // Left Column: Mode Cards
                VStack(spacing: 10) {
                    // Solo Waves Primary Card
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("SOLO WAVES")
                                .font(.system(size: 17, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("BEST W\(max(1, model.profile.soloBestWave))")
                                .font(.system(size: 10, weight: .heavy, design: .rounded))
                                .foregroundStyle(SkyTheme.cyan)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(SkyTheme.cyan.opacity(0.18)))
                        }
                        Text("Drone waves & boss battles in your room")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(SkyTheme.textSecondary)
                            .lineLimit(2)

                        Button {
                            model.launchCombat(.soloWaves)
                        } label: {
                            HStack {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 12, weight: .black))
                                Text("PLAY NOW")
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .tracking(0.8)
                            }
                            .foregroundStyle(SkyTheme.navyDeep)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(LinearGradient(colors: [SkyTheme.cyanBright, SkyTheme.cyan], startPoint: .top, endPoint: .bottom))
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("home-play-solo")
                    }
                    .padding(12)
                    .glassCard(cornerRadius: 14, highlight: SkyTheme.cyanStroke)

                    // Boss Rush Compact Card
                    Button {
                        model.launchCombat(.bossRush)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(SkyTheme.amber)
                                .frame(width: 34, height: 34)
                                .background(RoundedRectangle(cornerRadius: 9).fill(SkyTheme.amber.opacity(0.16)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("BOSS RUSH")
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("Core Guardian • Bastion • Valkyrie")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(SkyTheme.amber)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(SkyTheme.textSecondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .glassCard(cornerRadius: 13, highlight: SkyTheme.amber.opacity(0.45))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("home-boss-rush")

                    // Squad Tag Card (with Solo Practice badge)
                    Button {
                        model.openTab(.squad)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "person.3.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(SkyTheme.emerald)
                                .frame(width: 34, height: 34)
                                .background(RoundedRectangle(cornerRadius: 9).fill(SkyTheme.emerald.opacity(0.16)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("SQUAD TAG")
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("SOLO PRACTICE + LOCAL")
                                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                                    .foregroundStyle(SkyTheme.emerald)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(SkyTheme.textSecondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .glassCard(cornerRadius: 13, highlight: SkyTheme.emerald.opacity(0.42))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("home-squad-tag")
                }
                .frame(width: 236)

                // Center Stage: 3D Blaster on Holo Pedestal
                VStack(spacing: 4) {
                    BlasterShowcaseView(
                        kind: .blaster(
                            modelName: model.equippedBlaster.modelName,
                            finishID: model.equippedFinishID
                        ),
                        interactiveRotation: true,
                        showPedestal: true
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // Caption under the pedestal. Every piece keeps its natural
                    // one-line width (so the PWR badge can never be squeezed into a
                    // tall sliver); if the full line does not fit the center column,
                    // fall back to a tidy two-line layout.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) {
                            blasterNameCaption
                            powerBadgeCaption
                            captionDot
                            onDeviceCaption
                        }
                        VStack(spacing: 4) {
                            blasterNameCaption
                            HStack(spacing: 8) {
                                powerBadgeCaption
                                captionDot
                                onDeviceCaption
                            }
                        }
                    }
                    .padding(.bottom, 2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Right Column: 4 Quick Upgrade Tiles (Damage, Fire Rate, Shield, Ammo)
                VStack(spacing: 8) {
                    UpgradeTileButton(
                        title: "DAMAGE",
                        icon: "bolt.horizontal.fill",
                        level: upgrades.barrel + 1,
                        cost: Gunsmith.upgradeCost(currentTier: upgrades.barrel),
                        accent: SkyTheme.cyan
                    ) {
                        model.upgradeWeaponTrack(.barrel)
                    }

                    UpgradeTileButton(
                        title: "FIRE RATE",
                        icon: "flame.fill",
                        level: upgrades.core + 1,
                        cost: Gunsmith.upgradeCost(currentTier: upgrades.core),
                        accent: SkyTheme.amber
                    ) {
                        model.upgradeWeaponTrack(.core)
                    }

                    UpgradeTileButton(
                        title: "SHIELD",
                        icon: "shield.fill",
                        level: model.shieldLevel,
                        cost: 60 * model.shieldLevel,
                        accent: SkyTheme.emerald
                    ) {
                        model.upgradeShield()
                    }

                    UpgradeTileButton(
                        title: "AMMO",
                        icon: "scope",
                        level: upgrades.optics + 1,
                        cost: Gunsmith.upgradeCost(currentTier: upgrades.optics),
                        accent: SkyTheme.cyanBright
                    ) {
                        model.upgradeWeaponTrack(.optics)
                    }
                }
                .frame(width: 192)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
        }
    }

    private var blasterNameCaption: some View {
        Text(model.equippedBlaster.displayName.uppercased())
            .font(.system(size: 13, weight: .black, design: .rounded))
            .foregroundStyle(.white)
            .lineLimit(1)
            .fixedSize()
    }

    private var powerBadgeCaption: some View {
        Text("PWR \(model.equippedBlaster.powerRating)")
            .font(.system(size: 10, weight: .heavy, design: .rounded))
            .foregroundStyle(SkyTheme.cyan)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Capsule().fill(SkyTheme.cyan.opacity(0.18)))
    }

    private var captionDot: some View {
        Text("•")
            .foregroundStyle(SkyTheme.textSecondary)
            .fixedSize()
    }

    private var onDeviceCaption: some View {
        Label("100% On-Device AR", systemImage: "checkmark.shield.fill")
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(SkyTheme.textSecondary)
            .lineLimit(1)
            .fixedSize()
    }
}

private struct UpgradeTileButton: View {
    let title: String
    let icon: String
    let level: Int
    let cost: Int
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(accent.opacity(0.16)))
                    .overlay(Circle().strokeBorder(accent.opacity(0.45), lineWidth: 1))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("LV \(level)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(SkyTheme.textSecondary)
                }

                Spacer()

                Text("\(cost) CR")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundStyle(SkyTheme.amber)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(SkyTheme.amber.opacity(0.15)))
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .glassCard(cornerRadius: 12)
        }
        .buttonStyle(.plain)
    }
}
