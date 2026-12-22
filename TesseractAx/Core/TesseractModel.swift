//
//  TesseractModel.swift
//  TesseractAx
//
//  State behind one tesseract on screen.
//

import Foundation
import Observation

/// Ready-made combinations of rotation planes.
enum RotationPreset: Int, CaseIterable, Identifiable {
    case insideOut, double, tumble, threeD

    var id: Int { rawValue }

    /// Radians per second for xy, xz, yz, xw, yw, zw.
    var velocities: [Double] {
        switch self {
        case .insideOut: return [0, 0.2, 0, 0.6, 0, 0]
        case .double: return [0.5, 0, 0, 0, 0, 0.5]
        case .tumble: return [0.15, 0.25, 0.1, 0.4, 0.3, 0.2]
        case .threeD: return [0, 0.5, 0, 0, 0, 0]
        }
    }

    var title: String {
        switch self {
        case .insideOut: return "Inside out"
        case .double: return "Double rotation"
        case .tumble: return "Tumble"
        case .threeD: return "3D only"
        }
    }
}

/// Settings the user changes are observed by SwiftUI. The orientation changes up to
/// 120 times per second and is deliberately *not* observed: only the canvas is
/// redrawn each frame, never the controls around it.
@Observable
final class TesseractModel {
    var isPlaying = true
    var speed = 1.0
    var velocities: [Double]
    var projection = ProjectionMode.perspective
    var style = RenderStyle.wireframe
    var zoom = 1.0
    var slicePosition: Double?
    /// 0 = point, 1 = line, 2 = square, 3 = cube, 4 = tesseract.
    var dimension = 4

    /// Changes whenever the picture has to be redrawn although time stands still.
    private(set) var revision = 0

    @ObservationIgnored private(set) var rotation: Rotation4
    @ObservationIgnored private(set) var shownDimension: Double
    @ObservationIgnored private var initialRotation: Rotation4
    @ObservationIgnored private var lastFrame: Date?
    @ObservationIgnored private var isDragging = false
    @ObservationIgnored private var dots: [TesseractScene.Dot] = []

    static let zoomRange = 0.5...3.0

    init(velocities: [Double] = RotationPreset.insideOut.velocities,
         rotation: Rotation4 = TesseractModel.tilted(.identity),
         dimension: Int = 4) {
        self.velocities = velocities
        self.rotation = rotation
        self.initialRotation = rotation
        self.dimension = dimension
        self.shownDimension = Double(dimension)
    }

    /// Adds a slight 3D tilt so that a cube is recognisable as a cube.
    static func tilted(_ rotation: Rotation4) -> Rotation4 {
        var result = rotation
        result.rotate(.xz, by: 0.45)
        result.rotate(.yz, by: 0.3)
        return result
    }

    /// Moves time forward to `date` and returns what has to be drawn.
    func scene(at date: Date) -> TesseractScene {
        _ = revision
        // After a pause or in the background the gap may be long: never jump.
        let elapsed = lastFrame.map { min(max(date.timeIntervalSince($0), 0), 0.05) } ?? 0
        lastFrame = date

        if isPlaying && !isDragging && elapsed > 0 {
            rotation.advance(velocities: velocities.map { $0 * speed }, time: elapsed)
        }
        let missing = Double(dimension) - shownDimension
        shownDimension += min(max(missing, -elapsed), elapsed)

        let scene = TesseractScene(rotation: rotation,
                                   projector: Projector(mode: projection),
                                   style: style,
                                   extents: Self.extents(dimension: shownDimension),
                                   slicePosition: slicePosition)
        dots = scene.dots
        return scene
    }

    /// The corner drawn closest to a point (normalised coordinates, y up), or nil if none is
    /// within `distance`. If two corners almost coincide, the one in front wins.
    func corner(x: Double, y: Double, within distance: Double, where isCandidate: (Int) -> Bool = { _ in true }) -> Int? {
        let hits = dots.indices.filter(isCandidate)
            .map { (index: $0, distance: hypot(dots[$0].point.x - x, dots[$0].point.y - y)) }
            .filter { $0.distance <= distance }
        guard let closest = hits.map(\.distance).min() else { return nil }
        return hits.filter { $0.distance <= closest + 0.02 }
            .max { dots[$0.index].point.depth < dots[$1.index].point.depth }?.index
    }

    /// Size along each axis while growing from a point (0) to a tesseract (4).
    static func extents(dimension: Double) -> Vector4 {
        var result = Vector4(repeating: 0)
        for axis in 0..<4 { result[axis] = min(max(dimension - Double(axis), 0), 1) }
        return result
    }

    /// Turns the object with a finger. `dx` and `dy` are fractions of the view size, y down.
    /// The point nearest to the viewer follows the finger.
    func drag(dx: Double, dy: Double, inFourthDimension: Bool) {
        isDragging = true
        rotation.rotate(inFourthDimension ? .xw : .xz, by: -dx * .pi)
        rotation.rotate(inFourthDimension ? .yw : .yz, by: dy * .pi)
        rotation.orthonormalize()
        revision += 1
    }

    func endDrag() {
        isDragging = false
    }

    func setZoom(_ value: Double) {
        zoom = min(max(value, Self.zoomRange.lowerBound), Self.zoomRange.upperBound)
    }

    /// Starts again from the given orientation, or from the first one.
    func reset(to newRotation: Rotation4? = nil) {
        if let newRotation { initialRotation = newRotation }
        rotation = initialRotation
        zoom = 1
        revision += 1
    }
}
