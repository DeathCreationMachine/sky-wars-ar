import AVFoundation
import SwiftUI
import SkyWarsCore

struct SquadGameView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var session: MultipeerSession
    @StateObject private var controller: ARCombatController
    @State private var selectedTarget = "debug-foe"

    init(model: AppModel) {
        self.model = model
        self.session = model.squad
        _controller = StateObject(
            wrappedValue: ARCombatController(
                mode: .squad,
                profile: model.profile,
                evenFooting: model.squad.snapshot.config.evenFooting
            )
        )
    }

    var body: some View {
        ZStack {
            ARViewContainer(controller: controller)
                .ignoresSafeArea()
            CombatHUD(
                controller: controller,
                squadHP: controller.hudHealth,
                ammoLabel: "\(controller.hudAmmo) / \(controller.hudMag)"
            ) {
                controller.detach()
                session.stop()
                model.go(.home)
            }

            VStack {
                Spacer()
                GhostButton(title: "TARGET  \(selectedTarget.uppercased())") {
                    cycleTarget()
                }
                .padding(.bottom, 118)
            }
        }
        .onAppear {
            AVCaptureDevice.requestAccess(for: .video) { _ in }
            if session.snapshot.phase == .lobby {
                session.debugBeginActive()
            }
            if let first = opponents.first {
                selectedTarget = first.id
            }
            controller.onFired = {
                model.audio.play(.fire)
                model.haptics.fire()
            }
            controller.onSquadFire = { locked, confidence in
                guard locked else { return }
                let stats = Gunsmith.resolve(
                    weaponID: model.profile.selectedWeapon,
                    upgrades: model.profile.upgrades(for: model.profile.selectedWeapon),
                    evenFooting: session.snapshot.config.evenFooting
                )
                session.sendHit(
                    targetID: selectedTarget,
                    damage: Int(stats.damage.rounded()),
                    locked: true,
                    confidence: confidence
                )
                model.audio.play(.hit)
            }
            session.onTagged = { damage in
                controller.applyLocalSquadDamage(max(damage, 1))
                model.audio.play(.tagged)
                model.haptics.hit()
            }
            if let me = session.snapshot.players.first(where: { $0.id == session.localPlayerID }) {
                controller.hudHealth = me.hp
            }
        }
        .onChange(of: session.snapshot.phase) { _, phase in
            if phase == .result {
                finish()
            }
        }
        .onChange(of: session.snapshot.players) { _, players in
            if let me = players.first(where: { $0.id == session.localPlayerID }) {
                controller.hudHealth = me.hp
            }
        }
        .onDisappear { controller.detach() }
        .statusBarHidden(true)
    }

    private var opponents: [SquadPlayer] {
        session.snapshot.players.filter { $0.id != session.localPlayerID }
    }

    private func cycleTarget() {
        let ids = opponents.map(\.id)
        guard !ids.isEmpty else { return }
        if let index = ids.firstIndex(of: selectedTarget) {
            selectedTarget = ids[(index + 1) % ids.count]
        } else {
            selectedTarget = ids[0]
        }
    }

    private func finish() {
        let me = session.snapshot.players.first { $0.id == session.localPlayerID }
        let card = TagCard(
            matchID: session.snapshot.config.squadCode,
            mode: session.snapshot.config.format == .teams ? .squadTeams : .squadFFA,
            localPlayerID: session.localPlayerID,
            kills: me?.kills ?? 0,
            deaths: me?.deaths ?? 0,
            tags: me?.tags ?? 0,
            shotsFired: controller.shotsFired,
            shotsHit: controller.shotsHit,
            wavesCleared: 0,
            score: (me?.kills ?? 0) * 100,
            events: [],
            winnerIDs: session.snapshot.winnerIDs,
            evenFooting: session.snapshot.config.evenFooting
        )
        controller.detach()
        session.stop()
        model.finishSquad(card: card, credits: GameTuning.creditsPerSquadMatch)
    }
}
