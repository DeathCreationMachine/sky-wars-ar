import SwiftUI

struct ProfileView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text("OPERATOR PROFILE")
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    model.showSettings = true
                } label: {
                    Label("SETTINGS", systemImage: "gearshape.fill")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .glassCard(cornerRadius: 16)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            HStack(spacing: 14) {
                // Left: Operator Stats
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [SkyTheme.cyan, SkyTheme.navyMid], startPoint: .top, endPoint: .bottom))
                                .frame(width: 52, height: 52)
                            Text("\(model.rankNumber)")
                                .font(.system(size: 22, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(model.profile.displayName.uppercased())
                                .font(.system(size: 18, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Text("RANK \(model.rankNumber) • \(model.rankTitle) • \(model.xp) XP")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(SkyTheme.cyan)
                        }
                    }

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ProfileStatBox(label: "BEST WAVE", value: "WAVE \(max(1, model.profile.soloBestWave))", accent: SkyTheme.cyan)
                        ProfileStatBox(label: "MATCHES", value: "\(model.profile.matchesPlayed)", accent: SkyTheme.emerald)
                        ProfileStatBox(label: "CREDITS", value: "\(model.profile.credits) CR", accent: SkyTheme.amber)
                        ProfileStatBox(label: "BLASTERS", value: "\(model.unlockedWeapons.count) / \(GameCatalog.blasters.count)", accent: SkyTheme.cyanBright)
                    }

                    Spacer(minLength: 0)
                }
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .glassCard(cornerRadius: 14)

                // Right: 3D Armored Supply Crate
                VStack(spacing: 8) {
                    Text("ARMORED SUPPLY CRATE")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(SkyTheme.amber)

                    BlasterShowcaseView(kind: .supplyCrate, interactiveRotation: true, showPedestal: true)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    Button {
                        model.openSupplyCrate()
                    } label: {
                        Label("OPEN SUPPLY CRATE", systemImage: "shippingbox.fill")
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundStyle(SkyTheme.navyDeep)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(RoundedRectangle(cornerRadius: 11).fill(SkyTheme.amber))
                    }
                    .buttonStyle(.plain)
                }
                .padding(14)
                .frame(width: 290)
                .glassCard(cornerRadius: 14, highlight: SkyTheme.amber.opacity(0.45))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
        }
    }
}

private struct ProfileStatBox: View {
    let label: String
    let value: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .foregroundStyle(SkyTheme.textSecondary)
            Text(value)
                .font(.system(size: 17, weight: .black, design: .rounded))
                .foregroundStyle(accent)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.06)))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(accent.opacity(0.28), lineWidth: 1))
    }
}
