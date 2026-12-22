import ARKit
import Combine
import Foundation
import SkyWarsCore
import RealityKit
import simd
import UIKit

struct DamagePopup: Identifiable, Equatable {
    let id = UUID()
    var text: String
    var point: CGPoint
    var crit: Bool
}

struct ThreatPip: Identifiable, Equatable {
    let id: UUID
    var point: CGPoint
}

@MainActor
final class ARCombatController: NSObject, ObservableObject, ARSessionDelegate {
    @Published var hudWave = 1
    @Published var hudBossName: String?
    @Published var hudHealth = GameTuning.soloMaxHealth
    @Published var hudShield = GameTuning.soloMaxShield
    @Published var hudAmmo = 12
    @Published var hudMag = 12
    @Published var hudReloading = false
    @Published var aiming = false
    @Published var spread: Double = 1.8
    @Published var popups: [DamagePopup] = []
    @Published var threatPips: [ThreatPip] = []
    @Published var humanLocks: [HumanLock] = []
    @Published var targetLocked = false
    @Published var lockHint = ""
    @Published var hitVignette = false
    @Published var usingDebugArena = false
    @Published var weaponName = "Pulse Sidearm"
    @Published var soloFinished = false

    let mode: CombatMode
    private(set) var run = SoloRunState(endless: false)
    private(set) var shotsFired = 0
    private(set) var shotsHit = 0

    var onSoloFinished: ((SoloRunState, Int, Int) -> Void)?
    var onSquadFire: ((Bool, Double) -> Void)?
    var onPlayerTagged: (() -> Void)?
    var onFired: (() -> Void)?
    var onHostileHit: ((Bool) -> Void)?

    private weak var arView: ARView?
    private let cameraAnchor = AnchorEntity(.camera)
    private let worldAnchor = AnchorEntity(world: .zero)
    private let blaster = BlasterRig()
    private var hostiles: [HostileNode] = []
    private var weakPoints: [HostileNode] = []
    private var bossRings: [Entity] = []
    private var magazine: MagazineState
    private var loadout: Loadout
    private var displayLink: CADisplayLink?
    private var lastTick: CFTimeInterval = 0
    private var timeSinceHit: TimeInterval = 99
    private var detector = HumanTargetDetector()
    private var fireHeld = false
    private var weaponIndex = 0
    private let weapons = WeaponID.allCases
    private var reducedFlashes = false
    private var evenFooting = false
    private var squadActive = false
    private var debugLocks: [HumanLock] = []

    enum CombatMode {
        case solo(endless: Bool)
        case squad
    }

    init(mode: CombatMode, profile: PlayerProfile, evenFooting: Bool) {
        self.mode = mode
        self.evenFooting = evenFooting
        let weapon = profile.selectedWeapon
        self.loadout = Loadout(
            weaponID: weapon,
            upgrades: profile.upgrades(for: weapon),
            evenFooting: evenFooting
        )
        self.magazine = MagazineState(stats: loadout.stats)
        self.reducedFlashes = profile.safety.reducedFlashes
        if case .solo(let endless) = mode {
            self.run = SoloRunState(endless: endless)
        }
        super.init()
        weaponIndex = weapons.firstIndex(of: weapon) ?? 0
        weaponName = WeaponCatalog.definition(for: weapon).displayName
        hudAmmo = magazine.ammoInMag
        hudMag = magazine.magazineSize
        spread = loadout.stats.hipSpreadDegrees
    }

    func attach(to view: ARView) {
        arView = view
        view.session.delegate = self
        view.session.delegateQueue = .main
        view.scene.addAnchor(cameraAnchor)
        view.scene.addAnchor(worldAnchor)
        cameraAnchor.addChild(blaster.root)
        blaster.apply(weapon: loadout.weaponID)

        let debug = DebugLaunch.forceDebugArena || !ARWorldTrackingConfiguration.isSupported
        usingDebugArena = debug
        if debug {
            view.cameraMode = .nonAR
            view.environment.background = .color(UIColor(white: 0.07, alpha: 1))
            addDebugRoom()
        } else {
            let config = ARWorldTrackingConfiguration()
            config.worldAlignment = .gravity
            config.environmentTexturing = .automatic
            view.session.run(config, options: [.resetTracking, .removeExistingAnchors])
        }

        if case .solo = mode {
            startNextWave()
        } else {
            squadActive = true
            hudHealth = GameTuning.squadMaxHP
            hudShield = 0
            if debug {
                seedDebugHuman()
            }
        }

        lastTick = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(step))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func detach() {
        displayLink?.invalidate()
        displayLink = nil
        arView?.session.pause()
    }

    func setAiming(_ value: Bool) {
        aiming = value
        spread = CombatMath.spreadDegrees(weapon: loadout.stats, aimingDownSights: value)
    }

    func setFiring(_ value: Bool) {
        fireHeld = value
        if value { fireOnce() }
    }

    func reload() {
        magazine.beginReload(stats: loadout.stats)
        hudReloading = true
    }

    func cycleWeapon() {
        weaponIndex = (weaponIndex + 1) % weapons.count
        let id = weapons[weaponIndex]
        loadout.weaponID = id
        magazine = MagazineState(stats: loadout.stats)
        blaster.apply(weapon: id)
        weaponName = WeaponCatalog.definition(for: id).displayName
        hudAmmo = magazine.ammoInMag
        hudMag = magazine.magazineSize
    }

    func applyLocalSquadDamage(_ amount: Int) {
        hudHealth = max(0, hudHealth - amount)
        flashHit()
        onPlayerTagged?()
    }

    /// ARKit delivers this on session.delegateQueue, which is set to .main in attach(to:).
    /// Declared nonisolated so the ARSessionDelegate conformance does not cross actor isolation;
    /// the body runs synchronously on the main actor, so the ARFrame is never held across a hop.
    nonisolated func session(_ session: ARSession, didUpdate frame: ARFrame) {
        MainActor.assumeIsolated {
            handleFrameUpdate(frame)
        }
    }

    private func handleFrameUpdate(_ frame: ARFrame) {
        guard case .squad = mode, let view = arView, !usingDebugArena else { return }
        let orientation = view.window?.windowScene?.interfaceOrientation ?? .landscapeRight
        let locks = detector.detect(
            frame: frame,
            viewSize: view.bounds.size,
            orientation: orientation,
            now: CACurrentMediaTime()
        )
        if !locks.isEmpty {
            humanLocks = locks
            refreshLockState()
        }
    }

    @objc private func step() {
        let now = CACurrentMediaTime()
        let dt = Float(min(0.05, now - lastTick))
        lastTick = now
        tick(dt: dt)
    }

    private func tick(dt: Float) {
        magazine.tick(dt: TimeInterval(dt), stats: loadout.stats)
        hudAmmo = magazine.ammoInMag
        hudMag = magazine.magazineSize
        hudReloading = magazine.isReloading
        blaster.tick(dt: dt, aiming: aiming, reloading: magazine.isReloading)

        if fireHeld { fireOnce() }

        if case .solo = mode {
            timeSinceHit += TimeInterval(dt)
            var vitals = VitalPool(
                health: hudHealth,
                shield: hudShield,
                maxHealth: GameTuning.soloMaxHealth,
                maxShield: GameTuning.soloMaxShield
            )
            vitals.regenShield(deltaSeconds: TimeInterval(dt), timeSinceHit: timeSinceHit)
            hudShield = vitals.shield
            updateHostiles(dt: dt)
            updateThreatPips()
            if run.remainingHostiles == 0 && !run.isDefeated && !run.isCampaignClear && !soloFinished {
                startNextWave()
            }
            if (run.isDefeated || run.isCampaignClear) && !soloFinished {
                soloFinished = true
                onSoloFinished?(run, shotsFired, shotsHit)
            }
        } else if usingDebugArena {
            animateDebugLock(dt: dt)
            refreshLockState()
        } else {
            refreshLockState()
        }

        hudWave = max(run.wave, 1)
    }

    private func fireOnce() {
        guard magazine.tryFire(stats: loadout.stats) else { return }
        shotsFired += 1
        blaster.kick(reducedFlashes: reducedFlashes)
        spawnTracer()
        onFired?()

        switch mode {
        case .solo:
            resolveSoloShot()
        case .squad:
            refreshLockState()
            onSquadFire?(targetLocked, targetLocked ? 0.9 : 0.1)
            if targetLocked { shotsHit += 1 }
        }
    }

    private func resolveSoloShot() {
        guard let view = arView else { return }
        let center = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
        guard let ray = view.ray(through: center) else { return }
        let hits = view.scene.raycast(
            from: ray.origin,
            to: ray.origin + ray.direction * Float(loadout.stats.rangeMeters),
            query: .nearest,
            mask: .all,
            relativeTo: nil
        )
        guard let hit = hits.first else { return }
        let hitName = hit.entity.name
        let parentName = hit.entity.parent?.name

        if let weak = weakPoints.first(where: { $0.entity.name == hitName }), let boss = weak.owner {
            applyDamage(to: boss, amountQueryWeak: true, distance: Double(hit.distance), point: center, shielderFace: false)
            shotsHit += 1
            return
        }

        if let node = hostiles.first(where: { $0.entity.name == hitName || $0.entity.name == parentName }) {
            let shielder: Bool
            if case .drone(.shielder) = node.kind { shielder = true } else { shielder = false }
            let face = hit.entity.name == "shield-face" || parentName == node.entity.name && hit.entity.name == "shield-face"
            applyDamage(to: node, amountQueryWeak: false, distance: Double(hit.distance), point: center, shielderFace: shielder && face)
            shotsHit += 1
        }
    }

    private func applyDamage(
        to node: HostileNode,
        amountQueryWeak: Bool,
        distance: Double,
        point: CGPoint,
        shielderFace: Bool
    ) {
        let isShielder: Bool
        if case .drone(.shielder) = node.kind { isShielder = true } else { isShielder = false }
        var pellets = loadout.stats.pelletCount
        if pellets > 1 {
            pellets = max(1, aiming ? pellets - 1 : pellets / 2 + 1)
        }
        let result = CombatMath.resolveHit(
            HitQuery(
                weapon: loadout.stats,
                aimingDownSights: aiming,
                distanceMeters: distance,
                hitWeakPoint: amountQueryWeak,
                targetIsShielder: isShielder,
                hitShieldFace: shielderFace,
                pelletsHit: pellets
            )
        )
        guard result.appliedDamage > 0 else { return }
        node.hp -= result.appliedDamage
        popups.append(DamagePopup(text: "\(result.appliedDamage)", point: point, crit: result.didCrit))
        onHostileHit?(result.didCrit)
        if popups.count > 8 { popups.removeFirst() }

        if node.hp <= 0 {
            node.entity.removeFromParent()
            hostiles.removeAll { $0.id == node.id }
            weakPoints.removeAll { $0.owner?.id == node.id }
            let score = node.isWeakPoint ? 0 : (isBoss(node) ? 120 : 10)
            run.registerHostileDown(scoreValue: score)
            hudBossName = hostiles.contains(where: isBoss) ? hudBossName : nil
        }
        hudHealth = run.vitals.health
        hudShield = run.vitals.shield
    }

    private func startNextWave() {
        clearHostiles()
        let plan = run.beginNextWave()
        hudWave = plan.wave
        hudBossName = plan.boss?.kind.displayName
        let count = max(plan.drones.count, 1)
        for (index, blueprint) in plan.drones.enumerated() {
            let angle = Float(index) / Float(count) * Float.pi * 2
            let radius = Float.random(in: GameTuning.droneSpawnRadiusMin...GameTuning.droneSpawnRadiusMax)
            let node = DroneFactory.make(blueprint, angle: angle, radius: radius)
            place(node, angle: angle, radius: radius, height: Float.random(in: -0.1...0.45))
            hostiles.append(node)
        }
        if let bossPlan = plan.boss {
            let built = BossFactory.make(bossPlan)
            place(built.boss, angle: 0, radius: GameTuning.bossSpawnDistance, height: 0.15)
            hostiles.append(built.boss)
            weakPoints.append(contentsOf: built.weakPoints)
            bossRings = built.rings
        }
    }

    private func updateHostiles(dt: Float) {
        guard let camera = arView?.cameraTransform.translation else { return }
        for ring in bossRings {
            ring.orientation *= simd_quatf(angle: dt * 0.8, axis: SIMD3(0, 1, 0))
        }
        for node in hostiles {
            node.orbitAngle += node.moveSpeed * dt * 0.35
            let x = camera.x + cos(node.orbitAngle) * node.orbitRadius
            let z = camera.z + sin(node.orbitAngle) * node.orbitRadius
            let y = camera.y + (isBoss(node) ? 0.05 : 0.12)
            node.entity.position = SIMD3(x, y, z)
            node.entity.look(at: camera, from: node.entity.position, relativeTo: nil)

            node.fireCooldown -= TimeInterval(dt)
            if node.fireCooldown <= 0 {
                node.fireCooldown = node.fireInterval
                run.applyIncomingDamage(node.contactDamage)
                hudHealth = run.vitals.health
                hudShield = run.vitals.shield
                timeSinceHit = 0
                flashHit()
            }
        }
    }

    private func updateThreatPips() {
        guard let view = arView else { return }
        var pips: [ThreatPip] = []
        for node in hostiles {
            guard let projected = view.project(node.entity.position) else {
                pips.append(ThreatPip(id: node.id, point: CGPoint(x: 24, y: view.bounds.midY)))
                continue
            }
            let inset = view.bounds.insetBy(dx: 28, dy: 28)
            if !inset.contains(projected) {
                let clamped = CGPoint(
                    x: min(max(projected.x, 24), view.bounds.width - 24),
                    y: min(max(projected.y, 24), view.bounds.height - 24)
                )
                pips.append(ThreatPip(id: node.id, point: clamped))
            }
        }
        threatPips = pips
    }

    private func refreshLockState() {
        guard let view = arView else { return }
        let reticle = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
        let locks = usingDebugArena ? debugLocks : humanLocks
        if let lock = locks.first(where: { HumanTargetDetector.reticleOverlaps($0, reticle: reticle, viewSize: view.bounds.size) }) {
            targetLocked = true
            lockHint = "TARGET LOCKED"
            _ = lock
        } else if locks.isEmpty {
            targetLocked = false
            lockHint = "NO TARGET"
        } else {
            targetLocked = false
            lockHint = "CHANGE ANGLE"
        }
        if usingDebugArena {
            humanLocks = debugLocks
        }
    }

    private func spawnTracer() {
        guard let view = arView else { return }
        let start = blaster.muzzleWorldPosition(relativeTo: cameraAnchor)
        var end = start + SIMD3(0, 0, -4)
        if let ray = view.ray(through: CGPoint(x: view.bounds.midX, y: view.bounds.midY)) {
            end = ray.origin + ray.direction * 4
        }
        let beam = MeshKit.box(SIMD3(0.006, 0.006, 0.9), color: MeshKit.signal)
        beam.model?.materials = [MeshKit.unlit(MeshKit.signal)]
        let mid = (start + end) / 2
        beam.position = mid
        beam.look(at: end, from: mid, relativeTo: nil)
        worldAnchor.addChild(beam)
        DispatchQueue.main.asyncAfter(deadline: .now() + GameTuning.tracerSeconds) {
            beam.removeFromParent()
        }
    }

    private func flashHit() {
        hitVignette = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            self?.hitVignette = false
        }
    }

    private func place(_ node: HostileNode, angle: Float, radius: Float, height: Float) {
        let camera = arView?.cameraTransform.translation ?? .zero
        node.entity.position = SIMD3(
            camera.x + cos(angle) * radius,
            camera.y + height,
            camera.z + sin(angle) * radius
        )
        worldAnchor.addChild(node.entity)
    }

    private func clearHostiles() {
        hostiles.forEach { $0.entity.removeFromParent() }
        hostiles.removeAll()
        weakPoints.removeAll()
        bossRings.removeAll()
    }

    private func isBoss(_ node: HostileNode) -> Bool {
        if case .boss = node.kind { return true }
        return false
    }

    private func addDebugRoom() {
        let floor = ModelEntity(
            mesh: .generatePlane(width: 6, depth: 6),
            materials: [MeshKit.pbr(UIColor(white: 0.12, alpha: 1), metallic: 0.05, roughness: 0.9)]
        )
        floor.position = SIMD3(0, -1.1, -1.5)
        worldAnchor.addChild(floor)
    }

    private func seedDebugHuman() {
        debugLocks = [
            HumanLock(id: "debug-lock", viewRect: CGRect(x: 280, y: 90, width: 140, height: 220), confidence: 0.92)
        ]
        humanLocks = debugLocks
    }

    private func animateDebugLock(dt: Float) {
        guard var lock = debugLocks.first, let view = arView else { return }
        lock.viewRect.origin.x += CGFloat(sin(CACurrentMediaTime()) * 18 * Double(dt))
        lock.viewRect.origin.x = min(max(lock.viewRect.origin.x, 40), view.bounds.width - lock.viewRect.width - 40)
        debugLocks = [lock]
    }
}
