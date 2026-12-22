import SwiftUI

struct CombatScreenView: View {
    @ObservedObject var model: AppModel
    @StateObject private var controller: CombatSessionController

    init(model: AppModel, mode: CombatLaunchMode, initialBossWave: Bool) {
        self.model = model
        self._controller = StateObject(wrappedValue: CombatSessionController(model: model, mode: mode, initialBossWave: initialBossWave))
    }

    var body: some View {
        ZStack {
            // 3D Live ARView (device) or Rich 3D SceneKit Arena (Simulator / Visual QA)
            CombatViewportView(controller: controller)

            // Damage Vignette & EMP Flash
            if controller.damageFlashOpacity > 0.01 {
                RoundedRectangle(cornerRadius: 0)
                    .stroke(SkyTheme.threatRed.opacity(controller.damageFlashOpacity), lineWidth: 28)
                    .blur(radius: 10)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            if controller.empFlashOpacity > 0.01 {
                SkyTheme.cyan.opacity(controller.empFlashOpacity)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            // Floating 3D-Projected Damage Numbers
            GeometryReader { geo in
                ForEach(controller.damagePopups) { popup in
                    Text(popup.text)
                        .font(.system(size: popup.isCrit ? 19 : 15, weight: .black, design: .rounded))
                        .foregroundStyle(popup.isCrit ? SkyTheme.gold : .white)
                        .shadow(color: .black.opacity(0.9), radius: 3, x: 0, y: 1)
                        .position(
                            x: geo.size.width * popup.xFraction,
                            y: geo.size.height * popup.yFraction
                        )
                }
            }
            .allowsHitTesting(false)

            // Dynamic Center Tactical Reticle
            TacticalReticleView(
                hitMarker: controller.hitMarker,
                isZoomed: controller.isZoomed
            )
            .allowsHitTesting(false)

            // Off-Screen Red Edge Threat Indicators (Light Wars AR style)
            HStack {
                if controller.offScreenLeftThreat {
                    EdgeThreatArrow(direction: .left)
                        .padding(.leading, 14)
                }
                Spacer()
                if controller.offScreenRightThreat {
                    EdgeThreatArrow(direction: .right)
                        .padding(.trailing, 14)
                }
            }
            .allowsHitTesting(false)

            // Wave Announcement Banner
            if let banner = controller.waveBannerText {
                VStack {
                    Text(banner)
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .tracking(1.4)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.black.opacity(0.72)))
                        .overlay(Capsule().strokeBorder(SkyTheme.cyan, lineWidth: 1.4))
                        .padding(.top, 64)
                    Spacer()
                }
                .allowsHitTesting(false)
            }

            // Safe-Area Anchored HUD Controls
            VStack {
                // TOP STATUS BAR
                HStack(alignment: .top, spacing: 12) {
                    // Top-Left: Pause + Wave + Score
                    HStack(spacing: 10) {
                        Button {
                            controller.isPaused = true
                        } label: {
                            Image(systemName: "pause.fill")
                                .font(.system(size: 14, weight: .black))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(Circle().fill(Color.black.opacity(0.55)))
                                .overlay(Circle().strokeBorder(Color.white.opacity(0.28), lineWidth: 1.1))
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("WAVE \(controller.wave)")
                                .font(.system(size: 20, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.85), radius: 4, x: 0, y: 1)

                            if controller.bossActive {
                                // Compact player shield bar beneath WAVE 5 (matching mockup-2)
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(Color.black.opacity(0.55))
                                        Capsule().fill(SkyTheme.cyan)
                                            .frame(width: max(4, geo.size.width * shieldFraction))
                                    }
                                }
                                .frame(width: 112, height: 6)
                            } else {
                                Text("SCORE \(controller.score)")
                                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                                    .foregroundStyle(SkyTheme.cyanBright)
                                    .shadow(color: .black.opacity(0.85), radius: 3)
                            }
                        }
                    }

                    Spacer()

                    // Top-Center: Boss Health Bar OR Player Shield/HP Bar
                    if controller.bossActive {
                        VStack(spacing: 4) {
                            HStack(spacing: 8) {
                                Text(controller.bossName)
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .tracking(1.2)
                                    .foregroundStyle(.white)
                                    .shadow(color: .black.opacity(0.85), radius: 3)
                                HStack(spacing: 4) {
                                    ForEach(1...3, id: \.self) { pip in
                                        Circle()
                                            .fill(pip <= controller.bossPhase ? SkyTheme.amber : Color.white.opacity(0.25))
                                            .frame(width: 6, height: 6)
                                    }
                                }
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.black.opacity(0.62))
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(LinearGradient(colors: [SkyTheme.cyan, SkyTheme.cyanBright], startPoint: .leading, endPoint: .trailing))
                                        .frame(width: max(6, geo.size.width * bossFraction))
                                }
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .strokeBorder(Color.white.opacity(0.5), lineWidth: 1)
                                )
                            }
                            .frame(width: 290, height: 11)
                        }
                    } else if controller.mode == .squadPractice || controller.mode == .squadMultipeer {
                        HUDPill(highlight: SkyTheme.emerald.opacity(0.6)) {
                            HStack(spacing: 8) {
                                Text("\(controller.squadTimeRemaining)s")
                                    .font(.system(size: 13, weight: .black, design: .rounded))
                                    .foregroundStyle(SkyTheme.amber)
                                Text(controller.squadLeaderLine)
                                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                        }
                    } else {
                        // Chamfered Cyan Shield/HP Bar (matching mockup-1)
                        VStack(spacing: 3) {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.black.opacity(0.56))
                                    Capsule()
                                        .fill(LinearGradient(colors: [SkyTheme.cyan, SkyTheme.cyanBright], startPoint: .leading, endPoint: .trailing))
                                        .frame(width: max(8, geo.size.width * shieldFraction))
                                }
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.45), lineWidth: 1.2))
                            }
                            .frame(width: 250, height: 14)
                        }
                        .padding(.top, 4)
                    }

                    Spacer()

                    // Top-Right: Ammo Readout (matching mockup-1 & mockup-2)
                    VStack(alignment: .trailing, spacing: 1) {
                        HStack(spacing: 5) {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 15, weight: .black))
                                .foregroundStyle(controller.isReloading ? SkyTheme.amber : .white)
                            Text("\(controller.ammo) / \(controller.maxAmmo)")
                                .font(.system(size: 20, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .shadow(color: .black.opacity(0.88), radius: 4, x: 0, y: 1)

                        Text(controller.isReloading ? "RELOADING" : "AMMO")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .tracking(1.0)
                            .foregroundStyle(controller.isReloading ? SkyTheme.amber : Color.white.opacity(0.88))
                            .shadow(color: .black.opacity(0.88), radius: 3)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)

                Spacer()

                // BOTTOM CONTROLS (Light Wars AR + Mockups 1 & 2)
                HStack(alignment: .bottom) {
                    // Bottom-Left: Round AIM / ZOOM Button
                    Button {
                        controller.toggleZoom()
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: "scope")
                                .font(.system(size: 24, weight: .bold))
                            Text(controller.isZoomed ? "ZOOM" : "AIM")
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .tracking(0.8)
                        }
                        .foregroundStyle(controller.isZoomed ? SkyTheme.cyanBright : .white)
                        .frame(width: 78, height: 78)
                        .background(Circle().fill(Color.black.opacity(0.45)))
                        .overlay(
                            Circle()
                                .strokeBorder(controller.isZoomed ? SkyTheme.cyan : Color.white.opacity(0.75), lineWidth: 2)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("hud-aim")

                    Spacer()

                    // Bottom-Right: EMP + Reload + Large Round FIRE + Thin Vertical Ammo Bar
                    HStack(alignment: .bottom, spacing: 10) {
                        VStack(spacing: 8) {
                            // Compact Round EMP Button
                            Button {
                                controller.triggerEMP()
                            } label: {
                                VStack(spacing: 1) {
                                    Image(systemName: "sparkles")
                                        .font(.system(size: 15, weight: .black))
                                    Text("EMP")
                                        .font(.system(size: 9, weight: .black, design: .rounded))
                                }
                                .foregroundStyle(controller.empCharge >= 1.0 ? SkyTheme.cyanBright : Color.white.opacity(0.5))
                                .frame(width: 48, height: 48)
                                .background(Circle().fill(Color.black.opacity(0.56)))
                                .overlay(
                                    Circle()
                                        .strokeBorder(controller.empCharge >= 1.0 ? SkyTheme.cyan : Color.white.opacity(0.28), lineWidth: 1.6)
                                )
                            }
                            .buttonStyle(.plain)

                            // Compact Round Reload Button
                            Button {
                                controller.triggerReload()
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 16, weight: .black))
                                    .foregroundStyle(.white)
                                    .frame(width: 44, height: 44)
                                    .background(Circle().fill(Color.black.opacity(0.56)))
                                    .overlay(Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1.2))
                            }
                            .buttonStyle(.plain)
                        }

                        // Large Round Golden-Ringed FIRE Button
                        Button {
                            controller.triggerFire()
                        } label: {
                            VStack(spacing: 3) {
                                Image(systemName: "burst.fill")
                                    .font(.system(size: 26, weight: .bold))
                                    .foregroundStyle(SkyTheme.gold)
                                Text("FIRE")
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                                    .tracking(1.0)
                                    .foregroundStyle(.white)
                            }
                            .frame(width: 86, height: 86)
                            .background(Circle().fill(Color.black.opacity(0.52)))
                            .overlay(
                                Circle()
                                    .strokeBorder(
                                        LinearGradient(colors: [SkyTheme.gold, SkyTheme.amber], startPoint: .top, endPoint: .bottom),
                                        lineWidth: 2.6
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("hud-fire")

                        // Thin Vertical Ammo Bar (Light Wars AR signature)
                        VStack(spacing: 4) {
                            GeometryReader { geo in
                                ZStack(alignment: .bottom) {
                                    Capsule().fill(Color.black.opacity(0.58))
                                    Capsule()
                                        .fill(ammoFraction > 0.25 ? SkyTheme.cyan : SkyTheme.threatRed)
                                        .frame(height: max(6, geo.size.height * ammoFraction))
                                }
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.45), lineWidth: 1))
                            }
                            .frame(width: 9, height: 86)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 12)
            }

            // Pause Overlay
            if controller.isPaused {
                Color.black.opacity(0.68).ignoresSafeArea()
                VStack(spacing: 14) {
                    Text("PAUSED")
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundStyle(.white)

                    HStack(spacing: 12) {
                        Button {
                            controller.isPaused = false
                        } label: {
                            Text("RESUME")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .foregroundStyle(SkyTheme.navyDeep)
                                .frame(width: 126, height: 42)
                                .background(RoundedRectangle(cornerRadius: 11).fill(SkyTheme.cyan))
                        }
                        .buttonStyle(.plain)

                        Button {
                            controller.cleanup()
                            model.finishMatch(
                                mode: controller.mode,
                                didWin: controller.kills >= 3,
                                waveReached: controller.wave,
                                dronesTagged: max(1, controller.kills),
                                crits: controller.crits,
                                shotsFired: max(1, controller.shotsFired),
                                shotsHit: controller.shotsHit,
                                score: controller.score,
                                subtitle: "EXFILTRATED • WAVE \(controller.wave)"
                            )
                        } label: {
                            Text("END MATCH")
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(width: 126, height: 42)
                                .glassCard(cornerRadius: 11, highlight: SkyTheme.threatRed.opacity(0.7))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(24)
                .glassCard(cornerRadius: 18, highlight: SkyTheme.cyanStroke)
            }
        }
        .onAppear {
            controller.onMatchFinished = { didWin, subtitle in
                model.finishMatch(
                    mode: controller.mode,
                    didWin: didWin,
                    waveReached: controller.wave,
                    dronesTagged: controller.kills,
                    crits: controller.crits,
                    shotsFired: controller.shotsFired,
                    shotsHit: controller.shotsHit,
                    score: controller.score,
                    subtitle: subtitle
                )
            }
        }
        .onDisappear {
            controller.cleanup()
        }
    }

    private var shieldFraction: Double {
        Double(controller.playerShield) / Double(max(1, controller.maxShield))
    }

    private var bossFraction: Double {
        Double(controller.bossHP) / Double(max(1, controller.bossMaxHP))
    }

    private var ammoFraction: Double {
        Double(controller.ammo) / Double(max(1, controller.maxAmmo))
    }
}

private struct TacticalReticleView: View {
    let hitMarker: HitMarkerKind
    let isZoomed: Bool

    private var ringColor: Color {
        switch hitMarker {
        case .none: return .white.opacity(0.92)
        case .normal: return SkyTheme.cyanBright
        case .crit: return SkyTheme.gold
        case .shield: return SkyTheme.cyan
        }
    }

    var body: some View {
        let size: CGFloat = isZoomed ? 40 : 52
        ZStack {
            Circle()
                .strokeBorder(ringColor, lineWidth: hitMarker == .none ? 1.8 : 2.4)
                .frame(width: size, height: size)
                .shadow(color: .black.opacity(0.75), radius: 2)

            Circle()
                .fill(ringColor)
                .frame(width: 4, height: 4)

            // 4 Crosshair ticks
            ForEach(0..<4, id: \.self) { i in
                Capsule()
                    .fill(ringColor)
                    .frame(width: 2, height: 9)
                    .offset(y: -(size / 2 + 2))
                    .rotationEffect(.degrees(Double(i) * 90))
                    .shadow(color: .black.opacity(0.75), radius: 1)
            }

            if hitMarker != .none {
                ForEach(0..<4, id: \.self) { i in
                    Capsule()
                        .fill(hitMarker == .crit ? SkyTheme.gold : SkyTheme.cyanBright)
                        .frame(width: 2.4, height: 10)
                        .offset(y: -14)
                        .rotationEffect(.degrees(45 + Double(i) * 90))
                }
            }
        }
    }
}

private struct EdgeThreatArrow: View {
    enum Direction { case left, right }
    let direction: Direction

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: direction == .left ? "chevron.left.2" : "chevron.right.2")
                .font(.system(size: 16, weight: .black))
                .foregroundStyle(SkyTheme.threatRed)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 12)
        .background(Capsule().fill(SkyTheme.threatRed.opacity(0.20)))
        .overlay(Capsule().strokeBorder(SkyTheme.threatRed.opacity(0.75), lineWidth: 1.2))
    }
}
