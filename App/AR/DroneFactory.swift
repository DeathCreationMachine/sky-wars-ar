import RealityKit
import simd
import UIKit
import SkyWarsCore

enum HostileKind {
    case drone(DroneArchetype)
    case boss(BossKind)
    case weakPoint
}

final class HostileNode {
    let id = UUID()
    let entity: Entity
    let kind: HostileKind
    var hp: Int
    var maxHP: Int
    var contactDamage: Int
    var fireInterval: TimeInterval
    var fireCooldown: TimeInterval
    var moveSpeed: Float
    var orbitAngle: Float
    var orbitRadius: Float
    var isWeakPoint: Bool
    weak var owner: HostileNode?

    init(
        entity: Entity,
        kind: HostileKind,
        hp: Int,
        contactDamage: Int,
        fireInterval: TimeInterval,
        moveSpeed: Float,
        orbitAngle: Float,
        orbitRadius: Float,
        isWeakPoint: Bool = false
    ) {
        self.entity = entity
        self.kind = kind
        self.hp = hp
        self.maxHP = hp
        self.contactDamage = contactDamage
        self.fireInterval = fireInterval
        self.fireCooldown = fireInterval
        self.moveSpeed = moveSpeed
        self.orbitAngle = orbitAngle
        self.orbitRadius = orbitRadius
        self.isWeakPoint = isWeakPoint
        entity.name = id.uuidString
    }
}

enum DroneFactory {
    static func make(_ blueprint: DroneBlueprint, angle: Float, radius: Float) -> HostileNode {
        let root = Entity()
        switch blueprint.archetype {
        case .scout:
            let hull = MeshKit.sphere(0.09, color: MeshKit.plate)
            let eye = MeshKit.sphere(0.03, color: MeshKit.signal, emissive: true)
            eye.position = SIMD3(0, 0, -0.08)
            root.addChild(hull)
            root.addChild(eye)
        case .shielder:
            let hull = MeshKit.box(SIMD3(0.18, 0.16, 0.16), color: MeshKit.armor)
            let shield = MeshKit.box(SIMD3(0.22, 0.20, 0.02), color: MeshKit.plate)
            shield.position = SIMD3(0, 0, -0.11)
            shield.name = "shield-face"
            root.addChild(hull)
            root.addChild(shield)
        case .sniper:
            let hull = MeshKit.box(SIMD3(0.10, 0.08, 0.24), color: MeshKit.dark)
            let lens = MeshKit.sphere(0.025, color: MeshKit.alert, emissive: true)
            lens.position = SIMD3(0, 0.02, -0.13)
            root.addChild(hull)
            root.addChild(lens)
        case .swarmer:
            root.addChild(MeshKit.sphere(0.055, color: MeshKit.plate))
        }

        root.generateCollisionShapes(recursive: true)
        return HostileNode(
            entity: root,
            kind: .drone(blueprint.archetype),
            hp: blueprint.maxHP,
            contactDamage: blueprint.contactDamage,
            fireInterval: blueprint.fireInterval,
            moveSpeed: Float(blueprint.moveSpeed),
            orbitAngle: angle,
            orbitRadius: radius
        )
    }
}

enum BossFactory {
    static func make(_ blueprint: BossBlueprint) -> (boss: HostileNode, weakPoints: [HostileNode], rings: [Entity]) {
        let root = Entity()
        let core = MeshKit.sphere(0.16, color: MeshKit.core, emissive: true)
        root.addChild(core)

        var rings: [Entity] = []
        for i in 0..<blueprint.ringCount {
            let ring = MeshKit.ring(radius: 0.28 + Float(i) * 0.08, thickness: 0.018, color: i % 2 == 0 ? MeshKit.signal : MeshKit.plate)
            ring.orientation = simd_quatf(angle: Float(i) * 0.4, axis: SIMD3(1, 0.2, 0))
            root.addChild(ring)
            rings.append(ring)
        }

        switch blueprint.kind {
        case .bastion:
            root.addChild(MeshKit.box(SIMD3(0.42, 0.42, 0.42), color: MeshKit.armor))
        case .twinOrbit:
            let twin = MeshKit.sphere(0.10, color: MeshKit.plate)
            twin.position = SIMD3(0.32, 0, 0)
            twin.name = "twin-core"
            root.addChild(twin)
        case .eclipse:
            let shroud = MeshKit.sphere(0.22, color: MeshKit.dark)
            shroud.name = "eclipse-shroud"
            root.addChild(shroud)
        case .apex:
            root.addChild(MeshKit.ring(radius: 0.52, thickness: 0.02, color: MeshKit.alert))
        case .coreGuardian:
            break
        }

        root.generateCollisionShapes(recursive: true)
        let boss = HostileNode(
            entity: root,
            kind: .boss(blueprint.kind),
            hp: blueprint.maxHP,
            contactDamage: blueprint.contactDamage,
            fireInterval: 1.4,
            moveSpeed: 0.35,
            orbitAngle: 0,
            orbitRadius: GameTuning.bossSpawnDistance
        )

        var weaks: [HostileNode] = []
        for i in 0..<blueprint.weakPointCount {
            let angle = Float(i) / Float(blueprint.weakPointCount) * Float.pi * 2
            let mark = MeshKit.box(SIMD3(0.05, 0.05, 0.02), color: MeshKit.alert)
            mark.model?.materials = [MeshKit.pbr(MeshKit.alert, metallic: 0.2, roughness: 0.25, emissive: MeshKit.alert, intensity: 1.6)]
            mark.position = SIMD3(cos(angle) * 0.20, sin(angle) * 0.20, -0.16)
            mark.generateCollisionShapes(recursive: true)
            root.addChild(mark)
            let node = HostileNode(
                entity: mark,
                kind: .weakPoint,
                hp: 1,
                contactDamage: 0,
                fireInterval: 99,
                moveSpeed: 0,
                orbitAngle: angle,
                orbitRadius: 0.2,
                isWeakPoint: true
            )
            node.owner = boss
            weaks.append(node)
        }

        return (boss, weaks, rings)
    }
}
