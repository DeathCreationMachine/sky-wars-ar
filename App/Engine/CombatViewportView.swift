import Combine
import AVFoundation
import ARKit
import RealityKit
import SceneKit
import SkyWarsCore
import SwiftUI

struct CombatViewportView: View {
    @ObservedObject var controller: CombatSessionController

    var body: some View {
        #if targetEnvironment(simulator)
        SimulatorArenaView(controller: controller)
            .ignoresSafeArea()
        #else
        if LaunchModeArgs.isUITesting || !ARWorldTrackingConfiguration.isSupported {
            SimulatorArenaView(controller: controller)
                .ignoresSafeArea()
        } else {
            DeviceARCombatView(controller: controller)
                .ignoresSafeArea()
        }
        #endif
    }
}

// MARK: - Rich 3D SceneKit Arena (Simulator & Visual QA Showcase)

struct SimulatorArenaView: UIViewRepresentable {
    @ObservedObject var controller: CombatSessionController

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = UIColor(red: 0.14, green: 0.17, blue: 0.22, alpha: 1.0)
        view.antialiasingMode = .multisampling4X
        view.autoenablesDefaultLighting = false
        view.preferredFramesPerSecond = 60
        view.delegate = context.coordinator
        // Keep SceneKit drawing continuously; without this a freshly presented
        // SCNView can stay black until the first redraw request.
        view.rendersContinuously = true
        view.isPlaying = true

        let scene = context.coordinator.buildArenaScene()
        view.scene = scene
        view.pointOfView = context.coordinator.cameraNode
        context.coordinator.scnView = view

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleAimPan(_:)))
        view.addGestureRecognizer(pan)

        context.coordinator.bindCommands()
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.updateZoom(controller.isZoomed)
    }

    @MainActor
    final class Coordinator: NSObject, SCNSceneRendererDelegate {
        let controller: CombatSessionController
        weak var scnView: SCNView?

        private let scene = SCNScene()
        private let cameraRig = SCNNode()
        let cameraNode = SCNNode()
        private let blasterHolder = SCNNode()
        private let enemyRoot = SCNNode()
        private let vfxRoot = SCNNode()
        private var muzzleNode = SCNNode()
        private var muzzleLight = SCNNode()

        private var enemies: [(ActiveEnemy, SCNNode)] = []
        private var yaw: Float = 0
        private var pitch: Float = 0
        private var lastTime: TimeInterval = 0
        private var lastPanPoint: CGPoint = .zero
        private var bossShieldRings: SCNNode?

        init(controller: CombatSessionController) {
            self.controller = controller
            super.init()
        }

        func bindCommands() {
            Task { @MainActor in
                controller.onFireCommand = { [weak self] in self?.fireShot() }
                controller.onReloadCommand = { [weak self] in self?.animateReload() }
                controller.onEMPCommand = { [weak self] in self?.triggerEMPBlast() }
            }
        }

        func updateZoom(_ zoomed: Bool) {
            guard let cam = cameraNode.camera else { return }
            let targetFOV: CGFloat = zoomed ? 42 : 58
            if abs(cam.fieldOfView - targetFOV) > 0.5 {
                SCNTransaction.begin()
                SCNTransaction.animationDuration = 0.16
                cam.fieldOfView = targetFOV
                SCNTransaction.commit()
            }
        }

        func buildArenaScene() -> SCNScene {
            scene.background.contents = UIColor(red: 0.72, green: 0.77, blue: 0.83, alpha: 1.0)

            // Camera
            let cam = SCNCamera()
            cam.fieldOfView = 58
            cam.zNear = 0.05
            cam.zFar = 60
            cameraNode.camera = cam
            cameraRig.position = SCNVector3(0, 1.52, 0)
            cameraRig.addChildNode(cameraNode)
            scene.rootNode.addChildNode(cameraRig)

            // Bright architectural daylight room + subtle AR floor grid (matches mockups 1 & 2)
            buildModernRoomEnvironment()

            // Lighting
            let sun = SCNNode()
            sun.light = SCNLight()
            sun.light?.type = .directional
            sun.light?.color = UIColor(red: 1.0, green: 0.98, blue: 0.94, alpha: 1.0)
            sun.light?.intensity = 1250
            sun.eulerAngles = SCNVector3(-0.62, -0.55, 0)
            scene.rootNode.addChildNode(sun)

            let bounce = SCNNode()
            bounce.light = SCNLight()
            bounce.light?.type = .directional
            bounce.light?.color = UIColor(red: 0.65, green: 0.82, blue: 1.0, alpha: 1.0)
            bounce.light?.intensity = 520
            bounce.eulerAngles = SCNVector3(0.35, 1.2, 0)
            scene.rootNode.addChildNode(bounce)

            let ambient = SCNNode()
            ambient.light = SCNLight()
            ambient.light?.type = .ambient
            ambient.light?.color = UIColor(red: 0.66, green: 0.70, blue: 0.76, alpha: 1.0)
            ambient.light?.intensity = 680
            scene.rootNode.addChildNode(ambient)

            scene.rootNode.addChildNode(enemyRoot)
            scene.rootNode.addChildNode(vfxRoot)

            // First-person USDZ Blaster viewmodel in lower-right (matching mockup-1 & mockup-2)
            setupFirstPersonBlaster()

            // Spawn wave
            if controller.bossActive {
                spawnBossWave(kind: .coreGuardian)
                if LaunchModeArgs.isUITesting {
                    spawnShowcaseBeam(to: SCNVector3(0.0, 1.62, -3.45), withSparks: true)
                }
            } else {
                spawnDroneWave(wave: controller.wave)
                if LaunchModeArgs.isUITesting {
                    spawnShowcaseBeam(to: SCNVector3(0.55, 1.88, -3.35), withSparks: true)
                }
            }

            return scene
        }

        private func buildModernRoomEnvironment() {
            let room = SCNNode()

            // Warm oak-toned hardwood floor
            let floorGeom = SCNPlane(width: 14, height: 14)
            let floorMat = SCNMaterial()
            floorMat.diffuse.contents = UIColor(red: 0.56, green: 0.49, blue: 0.41, alpha: 1.0)
            floorMat.roughness.contents = 0.65
            floorGeom.materials = [floorMat]
            let floorNode = SCNNode(geometry: floorGeom)
            floorNode.eulerAngles.x = -.pi / 2
            room.addChildNode(floorNode)

            // Subtle woven living-room rug
            let rugGeom = SCNBox(width: 5.4, height: 0.02, length: 3.6, chamferRadius: 0.01)
            let rugMat = SCNMaterial()
            rugMat.diffuse.contents = UIColor(red: 0.44, green: 0.41, blue: 0.37, alpha: 1.0)
            rugMat.roughness.contents = 0.92
            rugGeom.materials = [rugMat]
            let rug = SCNNode(geometry: rugGeom)
            rug.position = SCNVector3(0, 0.01, -3.4)
            room.addChildNode(rug)

            // Warm neutral back wall
            let backWall = SCNNode(geometry: SCNPlane(width: 14, height: 4.5))
            let wallMat = SCNMaterial()
            wallMat.diffuse.contents = UIColor(red: 0.62, green: 0.59, blue: 0.55, alpha: 1.0)
            wallMat.roughness.contents = 0.85
            backWall.geometry?.materials = [wallMat]
            backWall.position = SCNVector3(0, 2.25, -5.8)
            room.addChildNode(backWall)

            // Left & right architectural walls
            let leftWall = SCNNode(geometry: SCNPlane(width: 14, height: 4.5))
            leftWall.geometry?.materials = [wallMat]
            leftWall.eulerAngles.y = .pi / 2
            leftWall.position = SCNVector3(-5.8, 2.25, 0)
            room.addChildNode(leftWall)

            // Bright daylight window on right wall (echoing mockup-1 sunlit room)
            let windowFrame = SCNNode(geometry: SCNBox(width: 0.14, height: 2.8, length: 3.8, chamferRadius: 0.02))
            let frameMat = SCNMaterial()
            frameMat.diffuse.contents = UIColor(red: 0.16, green: 0.18, blue: 0.21, alpha: 1.0)
            windowFrame.geometry?.materials = [frameMat]
            windowFrame.position = SCNVector3(4.9, 1.9, -3.4)
            room.addChildNode(windowFrame)

            let windowGlass = SCNNode(geometry: SCNPlane(width: 3.5, height: 2.55))
            let skyMat = SCNMaterial()
            skyMat.diffuse.contents = UIColor(red: 0.82, green: 0.91, blue: 0.97, alpha: 1.0)
            skyMat.emission.contents = UIColor(red: 0.55, green: 0.68, blue: 0.78, alpha: 1.0)
            windowGlass.geometry?.materials = [skyMat]
            windowGlass.eulerAngles.y = -.pi / 2
            windowGlass.position = SCNVector3(4.82, 1.9, -3.4)
            room.addChildNode(windowGlass)

            // Modern charcoal sofa & walnut coffee table silhouette for authentic indoor AR depth
            let sofaBase = SCNNode(geometry: SCNBox(width: 3.4, height: 0.58, length: 1.05, chamferRadius: 0.08))
            let sofaMat = SCNMaterial()
            sofaMat.diffuse.contents = UIColor(red: 0.34, green: 0.35, blue: 0.37, alpha: 1.0)
            sofaMat.roughness.contents = 0.88
            sofaBase.geometry?.materials = [sofaMat]
            sofaBase.position = SCNVector3(-0.9, 0.34, -4.6)
            room.addChildNode(sofaBase)

            let sofaBack = SCNNode(geometry: SCNBox(width: 3.4, height: 0.68, length: 0.26, chamferRadius: 0.07))
            sofaBack.geometry?.materials = [sofaMat]
            sofaBack.position = SCNVector3(-0.9, 0.78, -5.02)
            room.addChildNode(sofaBack)

            let tableTop = SCNNode(geometry: SCNBox(width: 1.55, height: 0.07, length: 0.82, chamferRadius: 0.02))
            let woodMat = SCNMaterial()
            woodMat.diffuse.contents = UIColor(red: 0.38, green: 0.26, blue: 0.17, alpha: 1.0)
            woodMat.roughness.contents = 0.52
            tableTop.geometry?.materials = [woodMat]
            tableTop.position = SCNVector3(-0.35, 0.48, -3.15)
            room.addChildNode(tableTop)

            for sx in [-0.68, 0.68] as [Float] {
                for sz in [-0.32, 0.32] as [Float] {
                    let leg = SCNNode(geometry: SCNBox(width: 0.05, height: 0.46, length: 0.05, chamferRadius: 0.005))
                    leg.geometry?.materials = [frameMat]
                    leg.position = SCNVector3(-0.35 + sx, 0.23, -3.15 + sz)
                    room.addChildNode(leg)
                }
            }

            scene.rootNode.addChildNode(room)
        }

        private func setupFirstPersonBlaster() {
            blasterHolder.position = SCNVector3(0.30, -0.24, -0.58)
            blasterHolder.eulerAngles = SCNVector3(0.05, -0.26, 0.04)
            cameraNode.addChildNode(blasterHolder)

            if let model = BlasterShowcaseView.loadUSDZNode(named: controller.weaponMeta.modelName, targetMaxExtent: 0.58) {
                if controller.finish.id != "finish_arctic" {
                    BlasterShowcaseView.applyFinishTint(to: model, finish: controller.finish)
                }
                // Rotate blaster so barrel aims cleanly forward-left toward center crosshair
                model.eulerAngles = SCNVector3(0, Float.pi, 0)
                blasterHolder.addChildNode(model)
            }

            muzzleNode.position = SCNVector3(-0.04, 0.03, -0.32)
            blasterHolder.addChildNode(muzzleNode)

            muzzleLight.light = SCNLight()
            muzzleLight.light?.type = .omni
            muzzleLight.light?.color = controller.weaponMeta.beamColor
            muzzleLight.light?.intensity = 0
            muzzleLight.light?.attenuationEndDistance = 2.5
            muzzleNode.addChildNode(muzzleLight)
        }

        private func spawnDroneWave(wave: Int) {
            enemyRoot.childNodes.forEach { $0.removeFromParentNode() }
            enemies.removeAll()

            // Stage 3 iconic drones in clear view matching mockup-1-ar-combat
            let specs: [(DroneArchetype, SIMD3<Float>, Float, Float)] = [
                (.scout, SIMD3(-1.35, 1.88, -3.55), -0.36, 0.35),
                (.shielder, SIMD3(0.55, 1.88, -3.35), 0.16, 0.25),
                (.swarmer, SIMD3(1.62, 1.66, -3.10), 0.48, 0.45),
            ]
            for (arch, pos, angle, speed) in specs {
                let modelName = GameCatalog.droneModelName(for: arch)
                guard let node = BlasterShowcaseView.loadUSDZNode(named: modelName, targetMaxExtent: arch == .shielder ? 0.86 : 0.68) else { continue }
                node.position = SCNVector3(pos.x, pos.y, pos.z)
                node.faceTargetSafely(SCNVector3(0, 1.52, 0))
                enemyRoot.addChildNode(node)

                let maxHP = arch == .shielder ? 110 : (arch == .scout ? 75 : 55)
                let enemy = ActiveEnemy(
                    id: UUID(),
                    archetype: arch,
                    bossKind: nil,
                    modelName: modelName,
                    displayName: GameCatalog.droneLabel(for: arch),
                    hp: maxHP,
                    maxHP: maxHP,
                    shieldHP: arch == .shielder ? 45 : 0,
                    maxShieldHP: arch == .shielder ? 45 : 0,
                    position: pos,
                    baseOrbitAngle: angle,
                    orbitRadius: length(SIMD2(pos.x, pos.z)),
                    orbitSpeed: speed,
                    baseHeight: pos.y,
                    fireCooldown: Float.random(in: 2.2...4.0)
                )
                enemies.append((enemy, node))
            }
        }

        private func spawnBossWave(kind: BossKind) {
            enemyRoot.childNodes.forEach { $0.removeFromParentNode() }
            enemies.removeAll()

            let modelName = GameCatalog.bossModelName(for: kind)
            guard let bossNode = BlasterShowcaseView.loadUSDZNode(named: modelName, targetMaxExtent: 1.48) else { return }
            let pos = SIMD3<Float>(-0.08, 1.66, -3.45)
            bossNode.position = SCNVector3(pos.x, pos.y, pos.z)
            // The Core Guardian model faces away from the player by default; turn its
            // detailed face (amber core + triangle nodes) toward the camera.
            bossNode.eulerAngles = SCNVector3(0, Float.pi, 0)
            enemyRoot.addChildNode(bossNode)

            // Holographic cyan + amber counter-rotating energy shield rings around boss (matching mockup-2)
            let ringHolder = SCNNode()
            let cyanRing = SCNTorus(ringRadius: 0.92, pipeRadius: 0.016)
            let cyanMat = SCNMaterial()
            cyanMat.diffuse.contents = UIColor(red: 0.14, green: 0.88, blue: 1.0, alpha: 0.9)
            cyanMat.emission.contents = UIColor(red: 0.14, green: 0.88, blue: 1.0, alpha: 1.0)
            cyanRing.materials = [cyanMat]
            let cyanNode = SCNNode(geometry: cyanRing)
            cyanNode.eulerAngles.x = .pi / 2
            ringHolder.addChildNode(cyanNode)

            let amberRing = SCNTorus(ringRadius: 1.02, pipeRadius: 0.013)
            let amberMat = SCNMaterial()
            amberMat.diffuse.contents = UIColor(red: 1.0, green: 0.65, blue: 0.14, alpha: 0.85)
            amberMat.emission.contents = UIColor(red: 1.0, green: 0.65, blue: 0.14, alpha: 1.0)
            amberRing.materials = [amberMat]
            let amberNode = SCNNode(geometry: amberRing)
            amberNode.eulerAngles = SCNVector3(.pi / 2 + 0.18, 0.2, 0.12)
            ringHolder.addChildNode(amberNode)
            bossNode.addChildNode(ringHolder)
            bossShieldRings = ringHolder

            if !LaunchModeArgs.isUITesting {
                cyanNode.runAction(.repeatForever(.rotateBy(x: 0, y: 0, z: .pi * 2, duration: 7)))
                amberNode.runAction(.repeatForever(.rotateBy(x: 0, y: 0, z: -.pi * 2, duration: 9)))
            }

            let bossHP = 600
            let boss = ActiveEnemy(
                id: UUID(),
                archetype: nil,
                bossKind: kind,
                modelName: modelName,
                displayName: GameCatalog.bossTitle(for: kind),
                hp: LaunchModeArgs.isUITesting ? 320 : bossHP,
                maxHP: bossHP,
                shieldHP: 120,
                maxShieldHP: 120,
                position: pos,
                baseOrbitAngle: 0,
                orbitRadius: 3.45,
                orbitSpeed: 0.22,
                baseHeight: pos.y,
                fireCooldown: 2.0
            )
            enemies.append((boss, bossNode))
            Task { @MainActor in
                controller.updateBossState(active: true, name: boss.displayName, hp: boss.hp, maxHP: boss.maxHP)
            }
        }

        private func spawnShowcaseBeam(to target: SCNVector3, withSparks: Bool) {
            let start = muzzleNode.worldPosition
            addBeam(from: start, to: target, color: controller.weaponMeta.beamColor, persistent: true)
            if withSparks {
                addSparkBurst(at: target, color: UIColor(red: 1.0, green: 0.72, blue: 0.24, alpha: 1.0), persistent: true)
                addSparkBurst(at: start, color: UIColor(red: 1.0, green: 0.78, blue: 0.28, alpha: 1.0), persistent: true)
            }
        }

        @objc func handleAimPan(_ gesture: UIPanGestureRecognizer) {
            let pt = gesture.location(in: gesture.view)
            switch gesture.state {
            case .began:
                lastPanPoint = pt
            case .changed:
                let dx = Float(pt.x - lastPanPoint.x) * 0.005
                let dy = Float(pt.y - lastPanPoint.y) * 0.004
                yaw = max(-1.1, min(1.1, yaw - dx))
                pitch = max(-0.45, min(0.45, pitch - dy))
                cameraNode.eulerAngles = SCNVector3(pitch, yaw, 0)
                lastPanPoint = pt
            default:
                break
            }
        }

        func fireShot() {
            // Recoil kick + muzzle flash
            let kick = SCNAction.moveBy(x: 0.01, y: 0.015, z: 0.045, duration: 0.045)
            let recover = kick.reversed()
            blasterHolder.runAction(.sequence([kick, recover]))

            muzzleLight.light?.intensity = 1600
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) { [weak self] in
                self?.muzzleLight.light?.intensity = 0
            }

            let start = muzzleNode.worldPosition
            let forward = cameraNode.worldFront
            var endPoint = SCNVector3(
                cameraNode.worldPosition.x + forward.x * 9.0,
                cameraNode.worldPosition.y + forward.y * 9.0,
                cameraNode.worldPosition.z + forward.z * 9.0
            )

            // Find closest enemy within aim cone
            var bestIdx: Int?
            var bestAngle: Float = controller.isZoomed ? 0.14 : 0.22
            let camPos = SIMD3<Float>(cameraNode.worldPosition.x, cameraNode.worldPosition.y, cameraNode.worldPosition.z)
            let camFwd = normalize(SIMD3<Float>(forward.x, forward.y, forward.z))

            for (idx, pair) in enemies.enumerated() {
                let ePos = SIMD3<Float>(pair.1.worldPosition.x, pair.1.worldPosition.y, pair.1.worldPosition.z)
                let toEnemy = normalize(ePos - camPos)
                let dotVal = max(-1, min(1, dot(camFwd, toEnemy)))
                let angle = acos(dotVal)
                let hitMargin: Float = pair.0.bossKind != nil ? 0.26 : bestAngle
                if angle < hitMargin {
                    bestAngle = angle
                    bestIdx = idx
                }
            }

            if let idx = bestIdx {
                let hitNode = enemies[idx].1
                endPoint = hitNode.worldPosition
                let isCrit = bestAngle < 0.07
                let baseDmg = Int(controller.weaponStats.damage * (isCrit ? controller.weaponStats.critMultiplier : 1.0))
                let hitShield = enemies[idx].0.shieldHP > 0
                if hitShield {
                    enemies[idx].0.shieldHP = max(0, enemies[idx].0.shieldHP - baseDmg)
                } else {
                    enemies[idx].0.hp = max(0, enemies[idx].0.hp - baseDmg)
                }
                let killed = enemies[idx].0.hp == 0

                addSparkBurst(at: endPoint, color: isCrit ? .systemYellow : controller.weaponMeta.beamColor, persistent: false)

                let proj = scnView?.projectPoint(endPoint) ?? SCNVector3(0.5, 0.5, 0)
                let bounds = scnView?.bounds.size ?? CGSize(width: 844, height: 390)
                let sx = bounds.width > 0 ? CGFloat(proj.x) / bounds.width : 0.5
                let sy = bounds.height > 0 ? CGFloat(proj.y) / bounds.height : 0.45

                if enemies[idx].0.bossKind != nil {
                    let b = enemies[idx].0
                    Task { @MainActor in
                        controller.updateBossState(active: !killed, name: b.displayName, hp: b.hp, maxHP: b.maxHP)
                    }
                }

                if killed {
                    addExplosionBurst(at: endPoint)
                    hitNode.removeFromParentNode()
                    let wasBoss = enemies[idx].0.bossKind != nil
                    enemies.remove(at: idx)
                    if enemies.isEmpty {
                        advanceWave(wasBoss: wasBoss)
                    }
                } else {
                    let flinch = SCNAction.scale(to: 1.08, duration: 0.05)
                    hitNode.runAction(.sequence([flinch, SCNAction.scale(to: 1.0, duration: 0.08)]))
                }

                Task { @MainActor in
                    controller.registerHit(damage: baseDmg, isCrit: isCrit, hitShield: hitShield, killed: killed, screenX: sx, screenY: sy)
                }
            }

            addBeam(from: start, to: endPoint, color: controller.weaponMeta.beamColor, persistent: false)
        }

        func triggerEMPBlast() {
            for idx in stride(from: enemies.count - 1, through: 0, by: -1) {
                enemies[idx].0.shieldHP = 0
                enemies[idx].0.hp = max(0, enemies[idx].0.hp - 65)
                addSparkBurst(at: enemies[idx].1.worldPosition, color: .cyan, persistent: false)
                if enemies[idx].0.hp == 0 {
                    addExplosionBurst(at: enemies[idx].1.worldPosition)
                    enemies[idx].1.removeFromParentNode()
                    let wasBoss = enemies[idx].0.bossKind != nil
                    enemies.remove(at: idx)
                    if enemies.isEmpty {
                        advanceWave(wasBoss: wasBoss)
                    }
                }
            }
        }

        func animateReload() {
            let tilt = SCNAction.rotateBy(x: -0.45, y: 0.15, z: 0.35, duration: 0.22)
            let hold = SCNAction.wait(duration: 0.45)
            let back = tilt.reversed()
            blasterHolder.runAction(.sequence([tilt, hold, back]))
        }

        private func advanceWave(wasBoss: Bool) {
            Task { @MainActor in
                let nextWave = controller.wave + 1
                controller.completeWave(nextWave: nextWave, bossCleared: wasBoss)
                if nextWave % 5 == 0 {
                    controller.announceWave("BOSS INCOMING • CORE GUARDIAN", isBoss: true)
                    spawnBossWave(kind: .coreGuardian)
                } else {
                    controller.announceWave("WAVE \(nextWave)", isBoss: false)
                    spawnDroneWave(wave: nextWave)
                }
            }
        }

        private func addBeam(from start: SCNVector3, to end: SCNVector3, color: UIColor, persistent: Bool) {
            let dx = end.x - start.x
            let dy = end.y - start.y
            let dz = end.z - start.z
            let dist = sqrt(dx * dx + dy * dy + dz * dz)
            guard dist > 0.05 else { return }

            let cyl = SCNCylinder(radius: 0.015, height: CGFloat(dist))
            let mat = SCNMaterial()
            mat.diffuse.contents = UIColor.white
            mat.emission.contents = color
            cyl.materials = [mat]

            let node = SCNNode(geometry: cyl)
            node.position = SCNVector3((start.x + end.x) * 0.5, (start.y + end.y) * 0.5, (start.z + end.z) * 0.5)
            node.look(at: end, up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 1, 0))
            vfxRoot.addChildNode(node)

            if !persistent {
                node.runAction(.sequence([.fadeOut(duration: 0.13), .removeFromParentNode()]))
            }
        }

        private func addSparkBurst(at point: SCNVector3, color: UIColor, persistent: Bool) {
            let count = persistent ? 14 : 10
            for i in 0..<count {
                let spark = SCNBox(width: 0.014, height: 0.014, length: 0.09, chamferRadius: 0.004)
                let mat = SCNMaterial()
                mat.diffuse.contents = UIColor.white
                mat.emission.contents = color
                spark.materials = [mat]
                let n = SCNNode(geometry: spark)
                let angle = Float(i) * (Float.pi * 2 / Float(count))
                let spread: Float = persistent ? 0.24 : 0.18
                n.position = SCNVector3(
                    point.x + cos(angle) * spread * Float.random(in: 0.4...1.0),
                    point.y + sin(angle) * spread * Float.random(in: 0.4...1.0),
                    point.z + Float.random(in: -0.08...0.08)
                )
                n.look(at: point)
                vfxRoot.addChildNode(n)
                if !persistent {
                    n.runAction(.sequence([
                        .moveBy(x: CGFloat(cos(angle) * 0.22), y: CGFloat(sin(angle) * 0.22), z: 0, duration: 0.18),
                        .fadeOut(duration: 0.12),
                        .removeFromParentNode()
                    ]))
                }
            }
        }

        private func addExplosionBurst(at point: SCNVector3) {
            let sphere = SCNSphere(radius: 0.18)
            let mat = SCNMaterial()
            mat.diffuse.contents = UIColor.systemOrange
            mat.emission.contents = UIColor(red: 1.0, green: 0.65, blue: 0.15, alpha: 1.0)
            sphere.materials = [mat]
            let flash = SCNNode(geometry: sphere)
            flash.position = point
            vfxRoot.addChildNode(flash)
            flash.runAction(.sequence([
                .group([.scale(to: 2.8, duration: 0.22), .fadeOut(duration: 0.24)]),
                .removeFromParentNode()
            ]))
            addSparkBurst(at: point, color: .systemOrange, persistent: false)
        }

        nonisolated func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
            Task { @MainActor [weak self] in
                self?.stepFrame(time: time)
            }
        }

        private func stepFrame(time: TimeInterval) {
            guard !LaunchModeArgs.isUITesting else { return }
            let dt = lastTime == 0 ? 0.016 : Float(min(0.05, time - lastTime))
            lastTime = time

            // Gentle drone bob & strafe
            var leftThreat = false
            var rightThreat = false
            let camFwd = SIMD3<Float>(cameraNode.worldFront.x, 0, cameraNode.worldFront.z)
            let camRight = SIMD3<Float>(cameraNode.worldRight.x, 0, cameraNode.worldRight.z)

            for idx in 0..<enemies.count {
                enemies[idx].0.baseOrbitAngle += enemies[idx].0.orbitSpeed * dt * 0.35
                let ang = enemies[idx].0.baseOrbitAngle
                let r = enemies[idx].0.orbitRadius
                let x = sin(ang) * r
                let z = -cos(ang) * r
                let y = enemies[idx].0.baseHeight + sin(Float(time) * 2.2 + Float(idx)) * 0.10
                enemies[idx].1.position = SCNVector3(x, y, z)
                enemies[idx].1.faceTargetSafely(SCNVector3(0, 1.52, 0))

                let toE = normalize(SIMD3<Float>(x, 0, z))
                if dot(toE, normalize(camFwd)) < 0.72 {
                    if dot(toE, normalize(camRight)) < 0 { leftThreat = true } else { rightThreat = true }
                }

                // Periodic enemy incoming plasma bolt
                enemies[idx].0.fireCooldown -= dt
                if enemies[idx].0.fireCooldown <= 0 {
                    enemies[idx].0.fireCooldown = Float.random(in: 2.8...4.6)
                    spawnEnemyBolt(from: enemies[idx].1.position)
                }
            }

            Task { @MainActor in
                if controller.offScreenLeftThreat != leftThreat { controller.offScreenLeftThreat = leftThreat }
                if controller.offScreenRightThreat != rightThreat { controller.offScreenRightThreat = rightThreat }
            }
        }

        private func spawnEnemyBolt(from origin: SCNVector3) {
            let bolt = SCNSphere(radius: 0.045)
            let mat = SCNMaterial()
            mat.diffuse.contents = UIColor(red: 1.0, green: 0.25, blue: 0.30, alpha: 1.0)
            mat.emission.contents = UIColor(red: 1.0, green: 0.20, blue: 0.25, alpha: 1.0)
            bolt.materials = [mat]
            let node = SCNNode(geometry: bolt)
            node.position = origin
            vfxRoot.addChildNode(node)
            let move = SCNAction.move(to: SCNVector3(0, 1.45, -0.35), duration: 0.75)
            node.runAction(.sequence([move, .removeFromParentNode()])) { [weak self] in
                Task { @MainActor in
                    self?.controller.registerPlayerHit(damage: 8)
                }
            }
        }
    }
}

// MARK: - Physical Device Live RealityKit ARView

#if !targetEnvironment(simulator)
struct DeviceARCombatView: UIViewRepresentable {
    @ObservedObject var controller: CombatSessionController

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        arView.environment.lighting.intensityExponent = 1.15
        arView.renderOptions.insert(.disableMotionBlur)

        let config = ARWorldTrackingConfiguration()
        config.environmentTexturing = .automatic
        config.planeDetection = [.horizontal]
        arView.session.run(config)

        let coaching = ARCoachingOverlayView()
        coaching.session = arView.session
        coaching.goal = .tracking
        coaching.activatesAutomatically = true
        coaching.translatesAutoresizingMaskIntoConstraints = false
        arView.addSubview(coaching)
        NSLayoutConstraint.activate([
            coaching.leadingAnchor.constraint(equalTo: arView.leadingAnchor),
            coaching.trailingAnchor.constraint(equalTo: arView.trailingAnchor),
            coaching.topAnchor.constraint(equalTo: arView.topAnchor),
            coaching.bottomAnchor.constraint(equalTo: arView.bottomAnchor),
        ])

        context.coordinator.attach(to: arView)
        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {}

    @MainActor
    final class Coordinator {
        let controller: CombatSessionController
        weak var arView: ARView?
        private let cameraAnchor = AnchorEntity(.camera)
        private let worldAnchor = AnchorEntity(world: .zero)
        private var blasterEntity: Entity?
        private var enemyEntities: [(ActiveEnemy, Entity)] = []
        private var updateSub: Cancellable?

        init(controller: CombatSessionController) {
            self.controller = controller
        }

        func attach(to arView: ARView) {
            self.arView = arView
            arView.scene.addAnchor(cameraAnchor)
            arView.scene.addAnchor(worldAnchor)

            if let url = AssetLocator.url(forResource: controller.weaponMeta.modelName, withExtension: "usdz"),
               let blaster = try? Entity.load(contentsOf: url) {
                blaster.scale = SIMD3<Float>(repeating: 0.55)
                blaster.position = SIMD3<Float>(0.18, -0.17, -0.44)
                blaster.orientation = simd_quatf(angle: .pi, axis: SIMD3<Float>(0, 1, 0))
                cameraAnchor.addChild(blaster)
                self.blasterEntity = blaster
            }

            spawnCurrentWave()

            Task { @MainActor in
                controller.onFireCommand = { [weak self] in self?.fireARShot() }
                controller.onEMPCommand = { [weak self] in self?.empAR() }
            }

            updateSub = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] event in
                let dt = Float(event.deltaTime)
                Task { @MainActor [weak self] in
                    self?.step(dt: dt)
                }
            }
        }

        private func spawnCurrentWave() {
            worldAnchor.children.removeAll()
            enemyEntities.removeAll()

            if controller.bossActive {
                if let url = AssetLocator.url(forResource: "boss_core_guardian", withExtension: "usdz"),
                   let boss = try? Entity.load(contentsOf: url) {
                    boss.scale = SIMD3<Float>(repeating: 0.85)
                    boss.position = SIMD3<Float>(0, 0.15, -2.6)
                    worldAnchor.addChild(boss)
                    let data = ActiveEnemy(
                        id: UUID(), archetype: nil, bossKind: .coreGuardian,
                        modelName: "boss_core_guardian", displayName: "CORE GUARDIAN",
                        hp: 600, maxHP: 600, shieldHP: 120, maxShieldHP: 120,
                        position: boss.position, baseOrbitAngle: 0, orbitRadius: 2.6,
                        orbitSpeed: 0.35, baseHeight: 0.15, fireCooldown: 2.4
                    )
                    enemyEntities.append((data, boss))
                }
            } else {
                let archetypes: [DroneArchetype] = [.scout, .shielder, .swarmer]
                for (i, arch) in archetypes.enumerated() {
                    let name = GameCatalog.droneModelName(for: arch)
                    guard let url = AssetLocator.url(forResource: name, withExtension: "usdz"),
                          let entity = try? Entity.load(contentsOf: url) else { continue }
                    let angle = Float(i - 1) * 0.55
                    let pos = SIMD3<Float>(sin(angle) * 2.2, 0.18 + Float(i) * 0.12, -cos(angle) * 2.2)
                    entity.scale = SIMD3<Float>(repeating: 0.85)
                    entity.position = pos
                    worldAnchor.addChild(entity)
                    let hp = arch == .shielder ? 110 : 70
                    let data = ActiveEnemy(
                        id: UUID(), archetype: arch, bossKind: nil,
                        modelName: name, displayName: GameCatalog.droneLabel(for: arch),
                        hp: hp, maxHP: hp, shieldHP: arch == .shielder ? 45 : 0, maxShieldHP: arch == .shielder ? 45 : 0,
                        position: pos, baseOrbitAngle: angle, orbitRadius: 2.2,
                        orbitSpeed: 0.45, baseHeight: pos.y, fireCooldown: Float.random(in: 2.4...4.2)
                    )
                    enemyEntities.append((data, entity))
                }
            }
        }

        private func step(dt: Float) {
            guard let arView else { return }
            let camTransform = arView.cameraTransform
            let camPos = camTransform.translation
            let camFwd = -SIMD3<Float>(camTransform.matrix.columns.2.x, camTransform.matrix.columns.2.y, camTransform.matrix.columns.2.z)
            let camRight = SIMD3<Float>(camTransform.matrix.columns.0.x, camTransform.matrix.columns.0.y, camTransform.matrix.columns.0.z)

            var leftThreat = false
            var rightThreat = false

            for i in 0..<enemyEntities.count {
                enemyEntities[i].0.baseOrbitAngle += enemyEntities[i].0.orbitSpeed * dt * 0.4
                let a = enemyEntities[i].0.baseOrbitAngle
                let r = enemyEntities[i].0.orbitRadius
                let pos = SIMD3<Float>(sin(a) * r, enemyEntities[i].0.baseHeight + sin(a * 3) * 0.12, -cos(a) * r)
                enemyEntities[i].1.position = pos
                enemyEntities[i].1.look(at: camPos, from: pos, relativeTo: nil)

                let toE = normalize(pos - camPos)
                if dot(toE, normalize(camFwd)) < 0.70 {
                    if dot(toE, normalize(camRight)) < 0 { leftThreat = true } else { rightThreat = true }
                }
                enemyEntities[i].0.fireCooldown -= dt
                if enemyEntities[i].0.fireCooldown <= 0 {
                    enemyEntities[i].0.fireCooldown = Float.random(in: 2.8...4.5)
                    Task { @MainActor in controller.registerPlayerHit(damage: 8) }
                }
            }

            Task { @MainActor in
                if controller.offScreenLeftThreat != leftThreat { controller.offScreenLeftThreat = leftThreat }
                if controller.offScreenRightThreat != rightThreat { controller.offScreenRightThreat = rightThreat }
            }
        }

        private func fireARShot() {
            guard let arView else { return }
            if let blaster = blasterEntity {
                var recoil = blaster.transform
                recoil.translation.z += 0.035
                blaster.move(to: recoil, relativeTo: blaster.parent, duration: 0.04)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    var rest = recoil
                    rest.translation.z -= 0.035
                    blaster.move(to: rest, relativeTo: blaster.parent, duration: 0.08)
                }
            }

            let cam = arView.cameraTransform
            let camPos = cam.translation
            let camFwd = normalize(-SIMD3<Float>(cam.matrix.columns.2.x, cam.matrix.columns.2.y, cam.matrix.columns.2.z))

            var bestIdx: Int?
            var bestAngle: Float = 0.24
            for (idx, pair) in enemyEntities.enumerated() {
                let toE = normalize(pair.1.position - camPos)
                let ang = acos(max(-1, min(1, dot(camFwd, toE))))
                if ang < bestAngle {
                    bestAngle = ang
                    bestIdx = idx
                }
            }

            let endWorld = bestIdx.map { enemyEntities[$0].1.position } ?? (camPos + camFwd * 4.5)
            spawnARBeam(from: camPos + camFwd * 0.45 + SIMD3<Float>(0.12, -0.10, 0), to: endWorld)

            if let idx = bestIdx {
                let isCrit = bestAngle < 0.08
                let dmg = Int(controller.weaponStats.damage * (isCrit ? controller.weaponStats.critMultiplier : 1.0))
                let hitShield = enemyEntities[idx].0.shieldHP > 0
                if hitShield {
                    enemyEntities[idx].0.shieldHP = max(0, enemyEntities[idx].0.shieldHP - dmg)
                } else {
                    enemyEntities[idx].0.hp = max(0, enemyEntities[idx].0.hp - dmg)
                }
                let killed = enemyEntities[idx].0.hp == 0
                if enemyEntities[idx].0.bossKind != nil {
                    let b = enemyEntities[idx].0
                    Task { @MainActor in controller.updateBossState(active: !killed, name: b.displayName, hp: b.hp, maxHP: b.maxHP) }
                }
                if killed {
                    let wasBoss = enemyEntities[idx].0.bossKind != nil
                    enemyEntities[idx].1.removeFromParent()
                    enemyEntities.remove(at: idx)
                    if enemyEntities.isEmpty {
                        Task { @MainActor in
                            let nextWave = controller.wave + 1
                            controller.completeWave(nextWave: nextWave, bossCleared: wasBoss)
                            controller.bossActive = (nextWave % 5 == 0)
                            self.spawnCurrentWave()
                        }
                    }
                }
                Task { @MainActor in
                    controller.registerHit(damage: dmg, isCrit: isCrit, hitShield: hitShield, killed: killed, screenX: 0.52, screenY: 0.42)
                }
            }
        }

        private func empAR() {
            for idx in stride(from: enemyEntities.count - 1, through: 0, by: -1) {
                enemyEntities[idx].0.shieldHP = 0
                enemyEntities[idx].0.hp = max(0, enemyEntities[idx].0.hp - 65)
                if enemyEntities[idx].0.hp == 0 {
                    enemyEntities[idx].1.removeFromParent()
                    enemyEntities.remove(at: idx)
                }
            }
            if enemyEntities.isEmpty {
                spawnCurrentWave()
            }
        }

        private func spawnARBeam(from start: SIMD3<Float>, to end: SIMD3<Float>) {
            let dist = length(end - start)
            guard dist > 0.05 else { return }
            let mesh = MeshResource.generateBox(size: SIMD3<Float>(0.016, 0.016, dist))
            var mat = UnlitMaterial(color: controller.weaponMeta.beamColor)
            mat.blending = .transparent(opacity: .init(floatLiteral: 0.92))
            let beam = ModelEntity(mesh: mesh, materials: [mat])
            beam.position = (start + end) * 0.5
            beam.look(at: end, from: beam.position, relativeTo: nil)
            worldAnchor.addChild(beam)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                beam.removeFromParent()
            }
        }
    }
}
#endif
