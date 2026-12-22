import RealityKit
import simd
import UIKit

enum MeshKit {
    static let armor = UIColor(white: 0.16, alpha: 1)
    static let plate = UIColor(white: 0.28, alpha: 1)
    static let dark = UIColor(white: 0.08, alpha: 1)
    static let signal = UIColor(red: 0.89, green: 0.63, blue: 0.03, alpha: 1)
    static let alert = UIColor(red: 0.89, green: 0.24, blue: 0.24, alpha: 1)
    static let core = UIColor(red: 0.95, green: 0.78, blue: 0.28, alpha: 1)

    static func pbr(_ color: UIColor, metallic: Float = 0.72, roughness: Float = 0.38, emissive: UIColor? = nil, intensity: Float = 0) -> PhysicallyBasedMaterial {
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: color)
        material.metallic = .init(floatLiteral: metallic)
        material.roughness = .init(floatLiteral: roughness)
        if let emissive {
            material.emissiveColor = .init(color: emissive)
            material.emissiveIntensity = intensity
        }
        return material
    }

    static func unlit(_ color: UIColor) -> UnlitMaterial {
        UnlitMaterial(color: color)
    }

    static func box(_ size: SIMD3<Float>, color: UIColor, metallic: Float = 0.7) -> ModelEntity {
        ModelEntity(
            mesh: .generateBox(size: size, cornerRadius: 0.004),
            materials: [pbr(color, metallic: metallic)]
        )
    }

    static func sphere(_ radius: Float, color: UIColor, emissive: Bool = false) -> ModelEntity {
        ModelEntity(
            mesh: .generateSphere(radius: radius),
            materials: [pbr(color, metallic: 0.55, roughness: 0.28, emissive: emissive ? color : nil, intensity: emissive ? 1.4 : 0)]
        )
    }

    static func cylinder(height: Float, radius: Float, color: UIColor) -> ModelEntity {
        ModelEntity(
            mesh: .generateCylinder(height: height, radius: radius),
            materials: [pbr(color, metallic: 0.8, roughness: 0.3)]
        )
    }

    static func ring(radius: Float, thickness: Float, color: UIColor, segments: Int = 18) -> Entity {
        let root = Entity()
        for i in 0..<segments {
            let angle = Float(i) / Float(segments) * Float.pi * 2
            let segment = box(SIMD3(thickness * 1.8, thickness, thickness), color: color, metallic: 0.85)
            segment.position = SIMD3(cos(angle) * radius, 0, sin(angle) * radius)
            segment.orientation = simd_quatf(angle: -angle, axis: SIMD3(0, 1, 0))
            root.addChild(segment)
        }
        return root
    }
}
