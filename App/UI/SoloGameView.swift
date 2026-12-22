import AVFoundation
import SwiftUI
import SkyWarsCore

struct SoloGameView: View {
    @ObservedObject var model: AppModel
    @StateObject private var controller: ARCombatController

    init(model: AppModel) {
        self.model = model
        _controller = StateObject(
            wrappedValue: ARCombatController(
                mode: .solo(endless: model.soloEndless),
                profile: model.profile,
                evenFooting: false
            )
        )
    }

    var body: some View {
        ZStack {
            ARViewContainer(controller: controller)
                .ignoresSafeArea()
            CombatHUD(
                controller: controller,
                squadHP: nil,
                ammoLabel: "\(controller.hudAmmo) / \(controller.hudMag)"
            ) {
                controller.detach()
                model.go(.home)
            }
        }
        .onAppear {
            AVCaptureDevice.requestAccess(for: .video) { _ in }
            controller.onFired = {
                model.audio.play(.fire)
                model.haptics.fire()
            }
            controller.onHostileHit = { crit in
                model.audio.play(crit ? .shieldBreak : .hit)
                model.haptics.tap(.light)
            }
            controller.onSoloFinished = { run, fired, hit in
                controller.detach()
                model.finishSolo(run: run, shotsFired: fired, shotsHit: hit)
            }
        }
        .onDisappear { controller.detach() }
        .statusBarHidden(true)
    }
}
