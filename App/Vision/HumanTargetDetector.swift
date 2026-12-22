import ARKit
import CoreGraphics
import Foundation
import SkyWarsCore
import Vision

struct HumanLock: Identifiable, Equatable {
    var id: String
    var viewRect: CGRect
    var confidence: Float
}

final class HumanTargetDetector {
    private let request: VNDetectHumanRectanglesRequest = {
        let request = VNDetectHumanRectanglesRequest()
        request.upperBodyOnly = false
        return request
    }()

    private var lastRun: TimeInterval = 0

    func detect(
        frame: ARFrame,
        viewSize: CGSize,
        orientation: UIInterfaceOrientation,
        now: TimeInterval
    ) -> [HumanLock] {
        let minDelta = 1.0 / GameTuning.visionDetectHz
        guard now - lastRun >= minDelta else { return [] }
        lastRun = now

        let handler = VNImageRequestHandler(
            cvPixelBuffer: frame.capturedImage,
            orientation: cgOrientation(for: orientation),
            options: [:]
        )
        do {
            try handler.perform([request])
        } catch {
            return []
        }

        let observations = request.results ?? []
        let transform = frame.displayTransform(for: orientation, viewportSize: viewSize)
        return observations.compactMap { observation in
            let box = observation.boundingBox
            let imageRect = CGRect(
                x: box.minX,
                y: 1 - box.maxY,
                width: box.width,
                height: box.height
            )
            let p1 = CGPoint(x: imageRect.minX, y: imageRect.minY).applying(transform)
            let p2 = CGPoint(x: imageRect.maxX, y: imageRect.maxY).applying(transform)
            let viewRect = CGRect(
                x: min(p1.x, p2.x) * viewSize.width,
                y: min(p1.y, p2.y) * viewSize.height,
                width: abs(p2.x - p1.x) * viewSize.width,
                height: abs(p2.y - p1.y) * viewSize.height
            )
            let stableID = "\(Int(viewRect.midX / 12))-\(Int(viewRect.midY / 12))"
            return HumanLock(id: stableID, viewRect: viewRect, confidence: observation.confidence)
        }
    }

    static func reticleOverlaps(_ lock: HumanLock, reticle: CGPoint, viewSize: CGSize) -> Bool {
        let expanded = lock.viewRect.insetBy(dx: -12, dy: -12)
        if expanded.contains(reticle) { return true }
        let nx = abs(lock.viewRect.midX - reticle.x) / max(viewSize.width, 1)
        let ny = abs(lock.viewRect.midY - reticle.y) / max(viewSize.height, 1)
        return nx < GameTuning.targetLockOverlap && ny < GameTuning.targetLockOverlap
    }

    private func cgOrientation(for orientation: UIInterfaceOrientation) -> CGImagePropertyOrientation {
        switch orientation {
        case .landscapeLeft: return .up
        case .landscapeRight: return .down
        case .portraitUpsideDown: return .left
        default: return .right
        }
    }
}
