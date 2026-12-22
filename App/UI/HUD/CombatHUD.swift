import SwiftUI
import SkyWarsCore

struct CombatHUD: View {
    @ObservedObject var controller: ARCombatController
    var squadHP: Int?
    var ammoLabel: String
    var onExit: () -> Void

    var body: some View {
        GeometryReader { geo in
            ZStack {
                reticle
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)

                ForEach(controller.threatPips) { pip in
                    Rectangle()
                        .fill(Theme.alert)
                        .frame(width: 8, height: 8)
                        .position(pip.point)
                }

                ForEach(controller.humanLocks) { lock in
                    lockBox(lock)
                }

                ForEach(controller.popups) { popup in
                    Text(popup.text)
                        .font(Theme.readout)
                        .foregroundStyle(popup.crit ? Theme.accent : Theme.text)
                        .position(popup.point)
                }

                VStack {
                    topBar
                    Spacer()
                    bottomBar
                }
                .padding(16)

                if controller.hitVignette {
                    Rectangle()
                        .stroke(Theme.alert, lineWidth: 10)
                        .opacity(0.85)
                        .allowsHitTesting(false)
                }
            }
        }
        .allowsHitTesting(true)
    }

    private var topBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(controller.hudBossName ?? "WAVE \(controller.hudWave)")
                    .font(Theme.readout)
                    .foregroundStyle(Theme.text)
                if controller.usingDebugArena {
                    Text("DEBUG ARENA")
                        .font(Theme.micro)
                        .foregroundStyle(Theme.muted)
                }
            }
            Spacer()
            VStack(spacing: 6) {
                meter(
                    value: Double(squadHP ?? controller.hudHealth),
                    maxValue: Double(squadHP == nil ? GameTuning.soloMaxHealth : GameTuning.squadMaxHP),
                    color: (squadHP ?? controller.hudHealth) < 30 ? Theme.alert : Theme.accent
                )
                if squadHP == nil {
                    meter(
                        value: Double(controller.hudShield),
                        maxValue: Double(GameTuning.soloMaxShield),
                        color: Theme.muted
                    )
                }
            }
            .frame(width: 220)
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(ammoLabel)
                    .font(Theme.readoutLarge)
                    .foregroundStyle(Theme.text)
                Text(controller.hudReloading ? "RELOAD" : controller.weaponName.uppercased())
                    .font(Theme.micro)
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    private var bottomBar: some View {
        HStack(alignment: .bottom) {
            holdControl(title: "AIM", active: controller.aiming) { pressing in
                controller.setAiming(pressing)
            }
            Spacer()
            VStack(spacing: 8) {
                if !controller.lockHint.isEmpty {
                    Text(controller.lockHint)
                        .font(Theme.micro)
                        .foregroundStyle(controller.targetLocked ? Theme.accent : Theme.muted)
                }
                HStack(spacing: 8) {
                    GhostButton(title: "RELOAD") { controller.reload() }
                    GhostButton(title: "SWAP") { controller.cycleWeapon() }
                    GhostButton(title: "EXIT", action: onExit)
                }
            }
            Spacer()
            holdControl(title: "FIRE", active: false) { pressing in
                controller.setFiring(pressing)
            }
        }
    }

    private var reticle: some View {
        let size: CGFloat = controller.aiming ? 28 : 44
        return ZStack {
            Circle()
                .stroke(Theme.text.opacity(0.9), lineWidth: 1)
                .frame(width: size, height: size)
            Rectangle().fill(Theme.text).frame(width: 10, height: 1)
            Rectangle().fill(Theme.text).frame(width: 1, height: 10)
        }
        .animation(.easeOut(duration: GameTuning.adsMoveReticleSettle), value: controller.aiming)
    }

    private func meter(value: Double, maxValue: Double, color: Color) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(Theme.surface)
                Rectangle()
                    .fill(color)
                    .frame(width: geo.size.width * CGFloat(max(0, min(1, value / max(maxValue, 1)))))
            }
            .hairline()
        }
        .frame(height: 8)
    }

    private func lockBox(_ lock: HumanLock) -> some View {
        Rectangle()
            .stroke(controller.targetLocked ? Theme.accent : Theme.text, lineWidth: 1)
            .frame(width: lock.viewRect.width, height: lock.viewRect.height)
            .position(x: lock.viewRect.midX, y: lock.viewRect.midY)
    }

    private func holdControl(title: String, active: Bool, onPress: @escaping (Bool) -> Void) -> some View {
        Text(title)
            .font(Theme.readout)
            .foregroundStyle(active ? Theme.accentInk : Theme.text)
            .frame(width: 84, height: 84)
            .background(active ? Theme.accent : Theme.surface.opacity(0.72))
            .overlay(Circle().stroke(Theme.hairline, lineWidth: 1))
            .clipShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in onPress(true) }
                    .onEnded { _ in onPress(false) }
            )
    }
}
