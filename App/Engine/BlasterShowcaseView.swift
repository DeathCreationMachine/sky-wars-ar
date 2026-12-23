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
        // Pin the camera explicitly so the hero blaster is framed identically on
        // Home, Armory and Victory.
        view.pointOfView = context.coordinator.cameraNode

        if interactiveRotation {
            let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
            view.addGestureRecognizer(pan)
        }
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        if context.coordinator.lastKind != kind || context.coordinator.lastShowPedestal != showPedestal {
            uiView.scene = buildScene(coordinator: context.coordinator)
            uiView.pointOfView = context.coordinator.cameraNode
        }
        if uiView.pointOfView !== context.coordinator.cameraNode, context.coordinator.cameraNode != nil {
            uiView.pointOfView = context.coordinator.cameraNode
        }
        uiView.setNeedsDisplay()
    }

    /// Give the SCNView an explicit size from SwiftUI's proposal so the stage can
    /// never collapse to an empty drawable inside flexible stacks.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: SCNView, context: Context) -> CGSize? {
        var w = proposal.width ?? 320
        var h = proposal.height ?? 240
        if !w.isFinite || w <= 0 { w = 320 }
        if !h.isFinite || h <= 0 { h = 240 }
        return CGSize(width: w, height: h)
    }

    private func buildScene(coordinator: Coordinator) -> SCNScene {
        coordinator.lastKind = kind
        coordinator.lastShowPedestal = showPedestal

        let scene = SCNScene()
        scene.background.contents = UIColor.clear
        // Image-based studio lighting gives the PBR metals real reflections and
        // shading, so the blaster reads as dark metal instead of flat white.
        if let env = SceneTextures.image(named: "env_studio") {
            scene.lightingEnvironment.contents = env
            // Kept moderate: the studio map is bright, and at higher values the
            // dark metallic panels pick up a milky sheen.
            scene.lightingEnvironment.intensity = 0.6
        }

        // Camera framed at a sleek 3/4 hero angle matching mockup-3-armory-home
        let cameraNode = SCNNode()
        let camera = SCNCamera()
        camera.fieldOfView = 34
        camera.zNear = 0.05
        camera.zFar = 40
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0.0, 0.22, 1.30)
        cameraNode.look(at: SCNVector3(0.0, 0.04, 0.0))
        scene.rootNode.addChildNode(cameraNode)
        coordinator.cameraNode = cameraNode

        // Neutral studio 3-point lighting with a subtle cyan holo rim from the
        // pedestal. The key and fill are near-white so the Pulse Carbine keeps
        // its own dark-metallic slate / gunmetal panels; cyan is only a soft
        // accent on the lower edges, never a wash over the whole rifle.
        let keyLight = SCNNode()
        keyLight.light = SCNLight()
        keyLight.light?.type = .directional
        keyLight.light?.color = UIColor(red: 1.0, green: 0.99, blue: 0.97, alpha: 1.0)
        keyLight.light?.intensity = 720
        keyLight.eulerAngles = SCNVector3(-0.55, 0.45, 0)
        scene.rootNode.addChildNode(keyLight)

        let fillLight = SCNNode()
        fillLight.light = SCNLight()
        fillLight.light?.type = .directional
        fillLight.light?.color = UIColor(red: 0.90, green: 0.93, blue: 0.97, alpha: 1.0)
        fillLight.light?.intensity = 260
        fillLight.eulerAngles = SCNVector3(-0.2, -1.1, 0)
        scene.rootNode.addChildNode(fillLight)

        let rimLight = SCNNode()
        rimLight.light = SCNLight()
        rimLight.light?.type = .omni
        rimLight.light?.color = UIColor(red: 0.14, green: 0.87, blue: 1.0, alpha: 1.0)
        rimLight.light?.intensity = 70
        rimLight.light?.attenuationStartDistance = 0.05
        rimLight.light?.attenuationEndDistance = 0.7
        rimLight.position = SCNVector3(0.0, -0.20, 0.30)
        scene.rootNode.addChildNode(rimLight)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(red: 0.50, green: 0.52, blue: 0.56, alpha: 1.0)
        ambient.light?.intensity = 160
        scene.rootNode.addChildNode(ambient)

        // Pedestal
        if showPedestal, let pedNode = Self.loadUSDZNode(named: "pedestal_holo", targetMaxExtent: 0.68) {
            pedNode.position = SCNVector3(0.0, -0.25, 0.0)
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
                if finishID == "finish_arctic" {
                    // "Arctic Ceramic" is the default factory look. In the pitch the
                    // Pulse Carbine is a dark-metallic slate / gunmetal rifle with
                    // thin cyan energy strips, so the showcase restores those body
                    // colours by material name instead of leaving pale panels that
                    // read as a solid cyan rifle on the bright holo stage.
                    Self.applyShowcaseFactoryFinish(to: model)
                } else {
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
        // Rebuild imported USD materials as clean PBR materials BEFORE measuring,
        // and measure in container space so scaled / rotated child nodes (the
        // pedestal's rotated rings) cannot inflate the bounds.
        container.normalizeImportedMaterials()
        let wrapper = SCNNode()
        wrapper.addChildNode(container)
        let (minVec, maxVec) = container.boundingBox
        let dx = maxVec.x - minVec.x
        let dy = maxVec.y - minVec.y
        let dz = maxVec.z - minVec.z
        let maxDim = max(dx, max(dy, dz))
        if maxDim > 0.0001, maxDim.isFinite {
            let s = targetMaxExtent / maxDim
            container.scale = SCNVector3(s, s, s)
            let cx = (minVec.x + maxVec.x) * 0.5 * s
            let cy = (minVec.y + maxVec.y) * 0.5 * s
            let cz = (minVec.z + maxVec.z) * 0.5 * s
            container.position = SCNVector3(-cx, -cy, -cz)
        }
        return wrapper
    }

    /// Factory body colours for the showcase rifle (dark metallic slate body,
    /// gunmetal grip, silver / slate panels). Cyan and amber stay only on the
    /// emissive accent strips.
    static func applyShowcaseFactoryFinish(to root: SCNNode) {
        let body: [String: (UIColor, CGFloat, CGFloat)] = [
            // name: (diffuse, metalness, roughness)
            "GraphiteFrame": (UIColor(red: 0.11, green: 0.12, blue: 0.15, alpha: 1), 0.70, 0.38),
            "TacticalPoly": (UIColor(red: 0.08, green: 0.09, blue: 0.11, alpha: 1), 0.20, 0.55),
            "SlatePanel": (UIColor(red: 0.24, green: 0.27, blue: 0.32, alpha: 1), 0.65, 0.36),
            "SilverPanel": (UIColor(red: 0.46, green: 0.49, blue: 0.54, alpha: 1), 0.60, 0.32),
            "LightPanel": (UIColor(red: 0.56, green: 0.59, blue: 0.64, alpha: 1), 0.45, 0.34),
            "BrushedSteel": (UIColor(red: 0.42, green: 0.46, blue: 0.52, alpha: 1), 0.85, 0.26),
        ]
        root.enumerateHierarchy { node, _ in
            guard let geom = node.geometry else { return }
            var changed = false
            let mats = geom.materials.map { mat -> SCNMaterial in
                guard let name = mat.name, let spec = body[name] else { return mat }
                let copy = mat.copy() as? SCNMaterial ?? mat
                copy.lightingModel = .physicallyBased
                copy.diffuse.contents = spec.0
                copy.metalness.contents = NSNumber(value: Double(spec.1))
                copy.roughness.contents = NSNumber(value: Double(spec.2))
                copy.emission.contents = UIColor.black
                changed = true
                return copy
            }
            if changed { geom.materials = mats }
        }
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
        weak var cameraNode: SCNNode?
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
    /// Replace USD-imported materials with clean PBR materials that keep the
    /// original base color, emission, metalness and roughness.
    ///
    /// Blender writes emission as `emissiveColor * emissionStrength`, so glow
    /// materials arrive with HDR emissive values (e.g. 4.8). Copied straight into
    /// SceneKit those blow out to flat white/cyan and wipe out all shading, which
    /// made every model look like an unlit toy. Compress values above 1 with a
    /// Reinhard curve so glows stay coloured and surfaces keep their shading.
    func normalizeImportedMaterials() {
        enumerateHierarchy { node, _ in
            guard let geometry = node.geometry else { return }
            let rebuilt = geometry.materials.map { source -> SCNMaterial in
                let material = SCNMaterial()
                material.lightingModel = .physicallyBased
                material.diffuse.contents = source.diffuse.contents
                if let emission = source.emission.contents as? UIColor {
                    material.emission.contents = SceneTextures.compressHDR(emission)
                } else if let image = source.emission.contents, !(image is UIColor) {
                    material.emission.contents = image
                } else {
                    material.emission.contents = UIColor.black
                }
                // Subtle glows: the pitch shows thin cyan accent strips, not a
                // rifle flooded with cyan light.
                material.emission.intensity = 0.6
                material.metalness.contents = source.metalness.contents ?? NSNumber(value: 0.2)
                material.roughness.contents = source.roughness.contents ?? NSNumber(value: 0.4)
                material.transparency = 1.0
                material.blendMode = .replace
                material.isDoubleSided = false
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

/// Bundle texture lookup + colour helpers shared by the SceneKit screens.
enum SceneTextures {
    private static var cache: [String: UIImage] = [:]

    static func image(named name: String) -> UIImage? {
        if let hit = cache[name] { return hit }
        guard let url = AssetLocator.url(forResource: name, withExtension: "png"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache[name] = image
        return image
    }

    /// Reinhard tone compression for HDR colours (components may exceed 1).
    static func compressHDR(_ color: UIColor) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard color.getRed(&r, green: &g, blue: &b, alpha: &a) else { return color }
        func curve(_ v: CGFloat) -> CGFloat {
            let x = max(0, v)
            // Keep real glows coloured but below clipping (HDR bloom is off).
            return x <= 0.6 ? x : 0.6 + 0.32 * (1 - exp(-(x - 0.6) * 0.9))
        }
        return UIColor(red: curve(r), green: curve(g), blue: curve(b), alpha: 1)
    }

    /// Physically based material using a bundled texture, tinted by `tint`.
    static func textured(_ name: String, tint: UIColor = .white, roughness: CGFloat = 0.7, metalness: CGFloat = 0.0, repeatUV: CGFloat = 1) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        if let img = image(named: name) {
            m.diffuse.contents = img
            m.diffuse.wrapS = .repeat
            m.diffuse.wrapT = .repeat
            m.diffuse.contentsTransform = SCNMatrix4MakeScale(Float(repeatUV), Float(repeatUV), 1)
        }
        m.multiply.contents = tint
        m.roughness.contents = NSNumber(value: Double(roughness))
        m.metalness.contents = NSNumber(value: Double(metalness))
        return m
    }
}
