import SwiftUI

struct VictoryView: View {
    @ObservedObject var model: AppModel

    private var summary: MatchSummary {
        model.lastSummary ?? MatchSummary(
            title: "VICTORY",
            subtitle: "CORE GUARDIAN DEFEATED • WAVE 5",
            didWin: true,
            waveReached: 5,
            dronesTagged: 24,
            crits: 9,
            accuracyPercent: 82,
            score: 1840,
            creditsEarned: 240,
            xpEarned: 320,
            mode: .soloWaves
        )
    }

    var body: some View {
        ZStack {
            SciFiBackdrop()

            VStack(spacing: 12) {
                // Victory / Tag Card Header
                VStack(spacing: 3) {
                    Text(summary.title)
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .tracking(2.0)
                        .foregroundStyle(
                            LinearGradient(
                                colors: summary.didWin ? [SkyTheme.cyanBright, SkyTheme.gold] : [.white, SkyTheme.textSecondary],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    Text(summary.subtitle)
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .tracking(1.1)
                        .foregroundStyle(SkyTheme.cyan)
                }
                .padding(.top, 10)

                // 2-Column Tag Card Summary
                HStack(spacing: 16) {
                    // Left: Equipped Blaster 3D Showcase + Operator Tag
                    VStack(spacing: 6) {
                        BlasterShowcaseView(
                            kind: .blaster(
                                modelName: model.equippedBlaster.modelName,
                                finishID: model.equippedFinishID
                            ),
                            interactiveRotation: false,
                            showPedestal: true
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        HStack(spacing: 8) {
                            Text(model.profile.displayName.uppercased())
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Text("•")
                                .foregroundStyle(SkyTheme.textSecondary)
                            Text(model.equippedBlaster.displayName.uppercased())
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(SkyTheme.cyan)
                        }
                    }
                    .padding(10)
                    .frame(width: 280)
                    .glassCard(cornerRadius: 16, highlight: SkyTheme.cyanStroke)

                    // Right: Tag Card Stats Grid + Rewards + CTAs
                    VStack(spacing: 10) {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                            TagStatTile(label: "ACCURACY", value: "\(summary.accuracyPercent)%", accent: SkyTheme.cyan)
                            TagStatTile(label: "CRITS", value: "\(summary.crits)", accent: SkyTheme.gold)
                            TagStatTile(label: "DRONES TAGGED", value: "\(summary.dronesTagged)", accent: SkyTheme.emerald)
                            TagStatTile(label: "WAVE REACHED", value: "WAVE \(summary.waveReached)", accent: .white)
                            TagStatTile(label: "SCORE", value: "\(summary.score)", accent: SkyTheme.cyanBright)
                            TagStatTile(label: "CREDITS EARNED", value: "+\(summary.creditsEarned) CR", accent: SkyTheme.amber)
                        }

                        // Rewards Banner
                        HStack {
                            Label("MATCH REWARD", systemImage: "trophy.fill")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(SkyTheme.gold)
                            Spacer()
                            Text("+\(summary.creditsEarned) CR   •   +\(summary.xpEarned) XP")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .glassCard(cornerRadius: 11, highlight: SkyTheme.amber.opacity(0.5))

                        // Action Buttons
                        HStack(spacing: 10) {
                            Button {
                                model.launchCombat(summary.mode)
                            } label: {
                                Label("PLAY AGAIN", systemImage: "arrow.counterclockwise")
                                    .font(.system(size: 13, weight: .black, design: .rounded))
                                    .foregroundStyle(SkyTheme.navyDeep)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 42)
                                    .background(RoundedRectangle(cornerRadius: 11).fill(SkyTheme.cyan))
                            }
                            .buttonStyle(.plain)

                            Button {
                                model.openTab(.armory)
                            } label: {
                                Label("ARMORY", systemImage: "scope")
                                    .font(.system(size: 13, weight: .black, design: .rounded))
                                    .foregroundStyle(.white)
                                    .frame(width: 126, height: 42)
                                    .glassCard(cornerRadius: 11, highlight: SkyTheme.cyanStroke)
                            }
                            .buttonStyle(.plain)

                            Button {
                                model.openTab(.home)
                            } label: {
                                Label("HOME", systemImage: "house.fill")
                                    .font(.system(size: 13, weight: .black, design: .rounded))
                                    .foregroundStyle(.white)
                                    .frame(width: 104, height: 42)
                                    .glassCard(cornerRadius: 11)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 14)
            }
        }
    }
}

private struct TagStatTile: View {
    let label: String
    let value: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .heavy, design: .rounded))
                .foregroundStyle(SkyTheme.textSecondary)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundStyle(accent)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 11, highlight: accent.opacity(0.32))
    }
}
