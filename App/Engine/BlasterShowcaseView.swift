import SceneKit
import simd
import SwiftUI

enum ShowcaseModelKind: Equatable {
    case blaster(modelName: String, finishID: String)
    case supplyCrate
}

struct BlasterShowcaseView: UIViewRepresentable {
    let kind: ShowcaseModelKind
    var interactiveRotation: Bool = false
    var showPedestal: Bool = true

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = .multisampling4X
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false
        view.rendersContinuously = true
        view.isPlaying = true
        view.preferredFramesPerSecond = 60
        view.scene = buildScene(coordinator: context.coordinator)

        if interactiveRotation {
            let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
            view.addGestureRecognizer(pan)
        }
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        if context.coordinator.lastKind != kind || context.coordinator.lastShowPedestal != showPedestal {
            uiView.scene = buildScene(coordinator: context.coordinator)
        }
    }

    private func buildScene(coordinator: Coordinator) -> SCNScene {
        coordinator.lastKind = kind
        coordinator.lastShowPedestal = showPedestal

        let scene = SCNScene()
        scene.background.contents = UIColor.clear

        // Camera framed at a sleek 3/4 hero angle matching mockup-3-armory-home
        let cameraNode = SCNNode()
        let camera = SCNCamera()
        camera.fieldOfView = 34
        camera.zNear = 0.05
        camera.zFar = 40
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0.0, 0.24, 1.38)
        cameraNode.look(at: SCNVector3(0.0, 0.06, 0.0))
        scene.rootNode.addChildNode(cameraNode)

        // Studio 3-point + cyan holo under-glow lighting
        let keyLight = SCNNode()
        keyLight.light = SCNLight()
        keyLight.light?.type = .directional
        keyLight.light?.color = UIColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 1.0)
        keyLight.light?.intensity = 900
        keyLight.eulerAngles = SCNVector3(-0.55, 0.45, 0)
        scene.rootNode.addChildNode(keyLight)

        let fillLight = SCNNode()
        fillLight.light = SCNLight()
        fillLight.light?.type = .directional
        fillLight.light?.color = UIColor(red: 0.55, green: 0.78, blue: 1.0, alpha: 1.0)
        fillLight.light?.intensity = 550
        fillLight.eulerAngles = SCNVector3(-0.2, -1.1, 0)
        scene.rootNode.addChildNode(fillLight)

        let rimLight = SCNNode()
        rimLight.light = SCNLight()
        rimLight.light?.type = .omni
        rimLight.light?.color = UIColor(red: 0.14, green: 0.87, blue: 1.0, alpha: 1.0)
        rimLight.light?.intensity = 600
        rimLight.position = SCNVector3(0.0, -0.18, 0.32)
        scene.rootNode.addChildNode(rimLight)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(red: 0.24, green: 0.34, blue: 0.52, alpha: 1.0)
        ambient.light?.intensity = 300
        scene.rootNode.addChildNode(ambient)

        // Pedestal
        if showPedestal, let pedNode = Self.loadUSDZNode(named: "pedestal_holo", targetMaxExtent: 0.68) {
            pedNode.position = SCNVector3(0.0, -0.24, 0.0)
            let slowSpin = SCNAction.repeatForever(SCNAction.rotateBy(x: 0, y: CGFloat.pi * 2, z: 0, duration: 24))
            pedNode.runAction(slowSpin)
            scene.rootNode.addChildNode(pedNode)

            // Subtle glowing holo emitter ring plane
            let glowRing = SCNTorus(ringRadius: 0.23, pipeRadius: 0.005)
            let glowMat = SCNMaterial()
            glowMat.diffuse.contents = UIColor(red: 0.12, green: 0.86, blue: 1.0, alpha: 1.0)
            glowMat.emission.contents = UIColor(red: 0.12, green: 0.86, blue: 1.0, alpha: 1.0)
            glowRing.materials = [glowMat]
            let ringNode = SCNNode(geometry: glowRing)
            ringNode.position = SCNVector3(0.0, -0.18, 0.0)
            scene.rootNode.addChildNode(ringNode)
        }

        // Hero model pivot
        let heroPivot = SCNNode()
        heroPivot.position = SCNVector3(0.0, showPedestal ? 0.11 : 0.02, 0.0)
        scene.rootNode.addChildNode(heroPivot)
        coordinator.heroPivot = heroPivot

        switch kind {
        case .blaster(let modelName, let finishID):
            if let model = Self.loadUSDZNode(named: modelName, targetMaxExtent: 0.72) {
                let finish = GameCatalog.finish(for: finishID)
                if finishID != "finish_arctic" {
                    Self.applyFinishTint(to: model, finish: finish)
                }
                // Angle hero blaster cleanly in 3/4 profile like mockup-3-armory-home
                model.eulerAngles = SCNVector3(0.06, -0.78, 0.04)
                heroPivot.addChildNode(model)
            }
        case .supplyCrate:
            if let crate = Self.loadUSDZNode(named: "supply_crate", targetMaxExtent: 0.56) {
                crate.eulerAngles = SCNVector3(0.12, -0.62, 0.0)
                heroPivot.addChildNode(crate)
            }
        }

        // Smooth levitation + gentle yaw showcase animation
        if !LaunchModeArgs.isUITesting {
            let bobUp = SCNAction.moveBy(x: 0, y: 0.026, z: 0, duration: 1.7)
            bobUp.timingMode = .easeInEaseOut
            let bobDown = bobUp.reversed()
            heroPivot.runAction(SCNAction.repeatForever(SCNAction.sequence([bobUp, bobDown])))

            if !interactiveRotation {
                let swayLeft = SCNAction.rotateBy(x: 0, y: 0.28, z: 0, duration: 3.2)
                swayLeft.timingMode = .easeInEaseOut
                let swayRight = swayLeft.reversed()
                heroPivot.runAction(SCNAction.repeatForever(SCNAction.sequence([swayLeft, swayRight])))
            }
        }

        return scene
    }

    static func loadUSDZNode(named name: String, targetMaxExtent: Float) -> SCNNode? {
        guard let url = AssetLocator.url(forResource: name, withExtension: "usdz"),
              let loaded = try? SCNScene(url: url, options: nil) else {
            return nil
        }
        let container = SCNNode()
        for child in loaded.rootNode.childNodes {
            container.addChildNode(child.clone())
        }
        let (minVec, maxVec) = container.boundingBox
        let dx = maxVec.x - minVec.x
        let dy = maxVec.y - minVec.y
        let dz = maxVec.z - minVec.z
        let maxDim = max(dx, max(dy, dz))
        if maxDim > 0.0001 {
            let s = targetMaxExtent / maxDim
            container.scale = SCNVector3(s, s, s)
            let cx = (minVec.x + maxVec.x) * 0.5 * s
            let cy = (minVec.y + maxVec.y) * 0.5 * s
            let cz = (minVec.z + maxVec.z) * 0.5 * s
            container.position = SCNVector3(-cx, -cy, -cz)
        }
        let wrapper = SCNNode()
        wrapper.addChildNode(container)
        // Rebuild every imported USD material as a fresh, fully opaque SceneKit
        // material. Some exported UsdPreviewSurface graphs (for example the
        // Crystal Scout's HoloCrystal) arrive with import state that can make the
        // SceneKit renderer drop the whole frame on the Simulator, leaving combat
        // black. Copying the visible PBR values into clean materials keeps the
        // look while guaranteeing the arena draws.
        wrapper.normalizeImportedMaterials()
        return wrapper
    }

    static func applyFinishTint(to root: SCNNode, finish: WeaponFinish) {
        root.enumerateChildNodes { node, _ in
            guard let geom = node.geometry else { return }
            let cloned = geom.copy() as? SCNGeometry
            cloned?.materials = geom.materials.map { mat in
                let copy = mat.copy() as? SCNMaterial ?? mat
                if let diffuseColor = copy.diffuse.contents as? UIColor {
                    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                    diffuseColor.getRed(&r, green: &g, blue: &b, alpha: &a)
                    // Recolor bright white armor plates to selected finish primary
                    if r > 0.65 && g > 0.65 && b > 0.65 {
                        copy.diffuse.contents = finish.primaryUIColor
                    }
                }
                return copy
            }
            if let cloned { node.geometry = cloned }
        }
    }

    final class Coordinator: NSObject {
        weak var heroPivot: SCNNode?
        var lastKind: ShowcaseModelKind?
        var lastShowPedestal: Bool = true
        private var lastPanX: CGFloat = 0

        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            let translation = gesture.translation(in: gesture.view)
            switch gesture.state {
            case .began:
                lastPanX = translation.x
            case .changed:
                let delta = Float(translation.x - lastPanX) * 0.012
                heroPivot?.eulerAngles.y += delta
                lastPanX = translation.x
            default:
                break
            }
        }
    }
}

extension SCNNode {
    /// Replace USD-imported materials with clean opaque PBR materials that keep
    /// the original base color, emission, metalness and roughness.
    func normalizeImportedMaterials() {
        enumerateHierarchy { node, _ in
            guard let geometry = node.geometry else { return }
            let rebuilt = geometry.materials.map { source -> SCNMaterial in
                let material = SCNMaterial()
                material.lightingModel = .physicallyBased
                material.diffuse.contents = source.diffuse.contents
                material.emission.contents = source.emission.contents
                material.metalness.contents = source.metalness.contents
                material.roughness.contents = source.roughness.contents
                material.normal.contents = source.normal.contents
                material.transparency = 1.0
                material.blendMode = .replace
                material.isDoubleSided = true
                material.writesToDepthBuffer = true
                material.readsFromDepthBuffer = true
                return material
            }
            if !rebuilt.isEmpty {
                geometry.materials = rebuilt
            }
        }
    }

    /// Orient this node so its -Z axis faces `target`, using a safe up vector.
    /// Falls back to leaving the orientation unchanged when the direction is
    /// degenerate, so a zero-length or vertical direction can never produce a
    /// NaN transform (which would blank the SceneKit frame).
    func faceTargetSafely(_ target: SCNVector3) {
        let origin = worldPosition
        var dx = target.x - origin.x
        var dy = target.y - origin.y
        var dz = target.z - origin.z
        let len = sqrt(dx * dx + dy * dy + dz * dz)
        guard len > 0.0001, len.isFinite else { return }
        dx /= len; dy /= len; dz /= len
        // Desired forward is -Z, so the node's +Z axis points away from target.
        let fz = SIMD3<Float>(-dx, -dy, -dz)
        var up = SIMD3<Float>(0, 1, 0)
        if abs(fz.y) > 0.98 {
            up = SIMD3<Float>(0, 0, 1)
        }
        var rx = SIMD3<Float>(up.y * fz.z - up.z * fz.y, up.z * fz.x - up.x * fz.z, up.x * fz.y - up.y * fz.x)
        let rlen = sqrt(rx.x * rx.x + rx.y * rx.y + rx.z * rx.z)
        guard rlen > 0.0001 else { return }
        rx /= rlen
        let uy = SIMD3<Float>(fz.y * rx.z - fz.z * rx.y, fz.z * rx.x - fz.x * rx.z, fz.x * rx.y - fz.y * rx.x)
        let m = simd_float3x3(rx, uy, fz)
        var q = simd_quatf(m)
        q = q.normalized
        guard q.vector.x.isFinite, q.vector.y.isFinite, q.vector.z.isFinite, q.vector.w.isFinite else { return }
        // Convert world orientation into parent space.
        if let parent {
            // SCNQuaternion is SCNVector4 and has no inverse; use the simd quaternion.
            simdOrientation = simd_mul(parent.simdWorldOrientation.inverse, q)
        } else {
            simdOrientation = q
        }
    }
}
