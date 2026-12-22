import RealityKit
import simd
import UIKit
import SkyWarsCore

final class BlasterRig {
    let root = Entity()
    private let body = Entity()
    private let muzzle = Entity()
    private var flash: ModelEntity?
    private var recoil: Float = 0
    private var adsBlend: Float = 0
    private var reloadBlend: Float = 0

    init() {
        root.name = "blaster-rig"
        build()
        root.addChild(body)
        muzzle.position = SIMD3(0, 0.02, -0.28)
        body.addChild(muzzle)
        root.position = SIMD3(0.16, -0.14, -0.42)
    }

    func apply(weapon: WeaponID) {
        Array(body.children).forEach { $0.removeFromParent() }
        body.addChild(muzzle)
        switch weapon {
        case .pulseSidearm:
            assemble(length: 0.22, barrel: 0.012, bulk: 0.045)
        case .arcCarbine:
            assemble(length: 0.34, barrel: 0.014, bulk: 0.05)
        case .scatterRig:
            assemble(length: 0.30, barrel: 0.022, bulk: 0.06)
        case .railLance:
            assemble(length: 0.42, barrel: 0.010, bulk: 0.042)
        case .novaLauncher:
            assemble(length: 0.32, barrel: 0.028, bulk: 0.07)
        case .ionSMG:
            assemble(length: 0.26, barrel: 0.013, bulk: 0.048)
        }
    }

    func tick(dt: Float, aiming: Bool, reloading: Bool) {
        adsBlend += ((aiming ? 1 : 0) - adsBlend) * min(1, dt * 10)
        reloadBlend += ((reloading ? 1 : 0) - reloadBlend) * min(1, dt * 8)
        recoil = max(0, recoil - dt * 0.18)

        let hip = SIMD3<Float>(0.16, -0.14, -0.42)
        let ads = SIMD3<Float>(0.02, -0.10, -0.36)
        var pos = hip + (ads - hip) * adsBlend
        pos.z += recoil
        pos.y -= reloadBlend * 0.08
        root.position = pos
        root.orientation = simd_quatf(angle: reloadBlend * 0.45, axis: SIMD3(1, 0, 0))
    }

    func kick(reducedFlashes: Bool) {
        recoil = GameTuning.recoilKick * 2.4
        showFlash(reduced: reducedFlashes)
    }

    func muzzleWorldPosition(relativeTo camera: Entity) -> SIMD3<Float> {
        muzzle.position(relativeTo: nil)
    }

    private func showFlash(reduced: Bool) {
        flash?.removeFromParent()
        guard !reduced else { return }
        let spark = MeshKit.sphere(0.018, color: MeshKit.signal, emissive: true)
        spark.position = SIMD3(0, 0, -0.02)
        muzzle.addChild(spark)
        flash = spark
        DispatchQueue.main.asyncAfter(deadline: .now() + GameTuning.muzzleFlashSeconds) { [weak self] in
            self?.flash?.removeFromParent()
            self?.flash = nil
        }
    }

    private func build() {
        apply(weapon: .pulseSidearm)
    }

    private func assemble(length: Float, barrel: Float, bulk: Float) {
        let receiver = MeshKit.box(SIMD3(bulk, bulk * 0.72, length), color: MeshKit.plate)
        receiver.position = SIMD3(0, 0.01, -length * 0.15)
        body.addChild(receiver)

        let barrelMesh = MeshKit.cylinder(height: length * 0.55, radius: barrel, color: MeshKit.dark)
        barrelMesh.orientation = simd_quatf(angle: .pi / 2, axis: SIMD3(1, 0, 0))
        barrelMesh.position = SIMD3(0, 0.02, -length * 0.55)
        body.addChild(barrelMesh)

        let grip = MeshKit.box(SIMD3(0.028, 0.09, 0.04), color: MeshKit.armor)
        grip.position = SIMD3(0, -0.06, 0.02)
        grip.orientation = simd_quatf(angle: 0.25, axis: SIMD3(1, 0, 0))
        body.addChild(grip)

        let strip = MeshKit.box(SIMD3(0.006, 0.008, length * 0.45), color: MeshKit.signal)
        strip.model?.materials = [MeshKit.pbr(MeshKit.signal, metallic: 0.2, roughness: 0.3, emissive: MeshKit.signal, intensity: 0.8)]
        strip.position = SIMD3(bulk * 0.42, 0.02, -length * 0.2)
        body.addChild(strip)

        muzzle.position = SIMD3(0, 0.02, -length * 0.82)
    }
}
