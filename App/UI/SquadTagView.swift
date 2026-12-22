import SkyWarsCore
import SwiftUI

struct SquadTagView: View {
    @ObservedObject var model: AppModel
    @ObservedObject private var squad: MultipeerSession
    @State private var joinCode = ""
    @State private var format: SquadFormat = .freeForAll
    @State private var evenFooting = true

    init(model: AppModel) {
        self.model = model
        self.squad = model.squad
    }

    var body: some View {
        VStack(spacing: 10) {
            // Header
            HStack {
                Text("SQUAD TAG ARENA")
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Text("• SINGLE-PHONE PRACTICE OR LOCAL MULTIPEER")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(SkyTheme.emerald)
                Spacer()
                HUDPill(highlight: SkyTheme.cyanStroke) {
                    Text(squad.status)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(SkyTheme.cyanBright)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            // 2-Column Layout
            HStack(spacing: 14) {
                // Left Hero Card: Solo Practice Match (1 iPhone ready!)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("SOLO PRACTICE MATCH", systemImage: "bolt.shield.fill")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Spacer()
                        Text("1 PHONE READY")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .foregroundStyle(SkyTheme.navyDeep)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(SkyTheme.emerald))
                    }

                    Text("Drop straight into a 90-second Squad Tag arena against 3 AI Tactical Bots & Drones — zero second phone required.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(SkyTheme.textSecondary)

                    // Bot Roster Preview
                    HStack(spacing: 8) {
                        BotRosterChip(name: "NOVA-BOT", weapon: "Pulse Carbine", color: SkyTheme.cyan)
                        BotRosterChip(name: "VEGA-BOT", weapon: "Arc Scatter", color: SkyTheme.amber)
                        BotRosterChip(name: "ECHO-BOT", weapon: "Vortex SMG", color: SkyTheme.threatRed)
                    }

                    Spacer(minLength: 4)

                    Button {
                        model.launchCombat(.squadPractice)
                    } label: {
                        HStack {
                            Image(systemName: "play.fill")
                            Text("START SOLO PRACTICE")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .tracking(0.8)
                        }
                        .foregroundStyle(SkyTheme.navyDeep)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(LinearGradient(colors: [SkyTheme.cyanBright, SkyTheme.cyan], startPoint: .top, endPoint: .bottom))
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("squad-solo-practice")
                }
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .glassCard(cornerRadius: 14, highlight: SkyTheme.cyanStroke)

                // Right Card: Local Multipeer Host / Join
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("LOCAL MULTIPEER", systemImage: "wifi")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Spacer()
                        if !squad.snapshot.config.squadCode.isEmpty {
                            Text("CODE: \(squad.snapshot.config.squadCode)")
                                .font(.system(size: 11, weight: .black, design: .monospaced))
                                .foregroundStyle(SkyTheme.amber)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(SkyTheme.amber.opacity(0.18)))
                        }
                    }

                    // Mode & Even Footing Toggles
                    HStack(spacing: 8) {
                        Button {
                            format = .freeForAll
                            model.audio.play(.uiTap)
                        } label: {
                            Text("FREE FOR ALL")
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .foregroundStyle(format == .freeForAll ? SkyTheme.navyDeep : .white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 32)
                                .background(RoundedRectangle(cornerRadius: 8).fill(format == .freeForAll ? SkyTheme.cyan : Color.white.opacity(0.08)))
                        }
                        .buttonStyle(.plain)

                        Button {
                            format = .teams
                            model.audio.play(.uiTap)
                        } label: {
                            Text("3V3 TEAMS")
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .foregroundStyle(format == .teams ? SkyTheme.navyDeep : .white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 32)
                                .background(RoundedRectangle(cornerRadius: 8).fill(format == .teams ? SkyTheme.cyan : Color.white.opacity(0.08)))
                        }
                        .buttonStyle(.plain)
                    }

                    Toggle(isOn: $evenFooting) {
                        Text("Even Footing (Balanced Base Stats)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(SkyTheme.textSecondary)
                    }
                    .tint(SkyTheme.cyan)

                    // Host & Join Controls
                    HStack(spacing: 8) {
                        Button {
                            squad.host(format: format, evenFooting: evenFooting)
                            model.audio.play(.uiTap)
                        } label: {
                            Label("HOST SQUAD", systemImage: "antenna.radiowaves.left.and.right")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(RoundedRectangle(cornerRadius: 10).fill(SkyTheme.navyMid))
                                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(SkyTheme.cyanStroke, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        Button {
                            squad.browseNearby()
                            model.audio.play(.uiTap)
                        } label: {
                            Label("SCAN", systemImage: "dot.radiowaves.left.and.right")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(width: 92, height: 38)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.09)))
                                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(SkyTheme.cardStroke, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(spacing: 8) {
                        TextField("4-Letter Code", text: $joinCode)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 10)
                            .frame(height: 36)
                            .background(RoundedRectangle(cornerRadius: 9).fill(Color.black.opacity(0.32)))
                            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(SkyTheme.cardStroke, lineWidth: 1))

                        Button {
                            guard !joinCode.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                            squad.join(code: joinCode)
                            model.audio.play(.uiTap)
                        } label: {
                            Text("JOIN")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(SkyTheme.navyDeep)
                                .frame(width: 78, height: 36)
                                .background(RoundedRectangle(cornerRadius: 9).fill(SkyTheme.amber))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .glassCard(cornerRadius: 14)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
        }
    }
}

private struct BotRosterChip: View {
    let name: String
    let weapon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(name)
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
            }
            Text(weapon)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(SkyTheme.textSecondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.white.opacity(0.06)))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(color.opacity(0.35), lineWidth: 1))
    }
}
