//
//  Visitors.swift
//  TesseractAx
//
//  A game inspired by Edwin A. Abbott's "Flatland" (1884): something from a higher
//  dimension passes through your world. You only see slices. Who is it?
//

import Foundation
import Observation

enum VisitorShape: String, CaseIterable, Identifiable {
    // Solids that visit Flatland. They travel along z.
    case sphere, cube, cone, cylinder, pyramid, tetrahedron, octahedron, prism
    // Four-dimensional bodies that visit us. They travel along w.
    case tesseract, fiveCell, sixteenCell, hypersphere

    var id: String { rawValue }
    var isFourDimensional: Bool { [.tesseract, .fiveCell, .sixteenCell, .hypersphere].contains(self) }

    var name: String {
        switch self {
        case .sphere: return "Sphere"
        case .cube: return "Cube"
        case .cone: return "Cone"
        case .cylinder: return "Cylinder"
        case .pyramid: return "Square pyramid"
        case .tetrahedron: return "Tetrahedron"
        case .octahedron: return "Octahedron"
        case .prism: return "Triangular prism"
        case .tesseract: return "Tesseract"
        case .fiveCell: return "5-cell"
        case .sixteenCell: return "16-cell"
        case .hypersphere: return "Hypersphere"
        }
    }

    var explanation: String {
        switch self {
        case .sphere: return "A point grows into a circle, fast at first, then slowly, and shrinks again. This is the visitor the Square meets in “Flatland”."
        case .cube: return "A square if it arrives face first, a triangle or even a hexagon if it arrives tilted. It never has more than six sides."
        case .cone: return "Cut straight across, a cone gives circles that grow steadily. Tilted, it gives ellipses and other curves."
        case .cylinder: return "Standing upright it is the same circle all the time. Lying down it is a rectangle that gets wider and narrower."
        case .pyramid: return "Straight cuts are squares that grow steadily. Tilted cuts have three, four or five sides."
        case .tetrahedron: return "Four triangles. Its slices are only ever triangles or four-sided figures."
        case .octahedron: return "Eight triangles. Its slices have four or six sides and are the same before and after the middle."
        case .prism: return "Upright it is the same triangle all the time. Lying down it is a rectangle."
        case .tesseract: return "The 4D cube, made of 8 cubes. Its slices are boxes, prisms, tetrahedra and more, with at most eight faces."
        case .fiveCell: return "The 4D relative of the tetrahedron, made of only 5 tetrahedra. No slice has more than five faces."
        case .sixteenCell: return "The 4D relative of the octahedron, made of 16 tetrahedra. Its slices can have many small faces."
        case .hypersphere: return "What the sphere is for Flatland, the hypersphere is for us: a ball that grows out of nothing, shrinks and is gone."
        }
    }

    static let roundRadius = 1.7

    /// Set for the bodies that are round in every direction.
    var isRound: Bool { self == .sphere || self == .hypersphere }

    /// Corner points and outline, centred on the origin, inside a ball of radius 2.
    var body: (points: [Vector4], outline: [(Int, Int)]) {
        func ring(_ radius: Double, z: Double, count: Int) -> [Vector4] {
            (0..<count).map { i in
                let angle = 2 * Double.pi * Double(i) / Double(count)
                return Vector4(radius * cos(angle), radius * sin(angle), z, 0)
            }
        }
        func loop(_ count: Int, from start: Int = 0) -> [(Int, Int)] {
            (0..<count).map { (start + $0, start + ($0 + 1) % count) }
        }
        let n = 48
        switch self {
        case .sphere, .hypersphere:
            // Great circles in the coordinate planes, only used for drawing.
            var points: [Vector4] = [], outline: [(Int, Int)] = []
            for plane in RotationPlane.allCases where self == .hypersphere || !plane.involvesW {
                outline += loop(n, from: points.count)
                for i in 0..<n {
                    let angle = 2 * Double.pi * Double(i) / Double(n)
                    var p = Vector4(repeating: 0)
                    p[plane.axes.0] = Self.roundRadius * cos(angle)
                    p[plane.axes.1] = Self.roundRadius * sin(angle)
                    points.append(p)
                }
            }
            return (points, outline)
        case .cube:
            let points = Tesseract.vertices.prefix(8).map { Vector4($0.x, $0.y, $0.z, 0) * 1.1 }
            return (points, Tesseract.edges.filter { $0.b < 8 }.map { ($0.a, $0.b) })
        case .cone:
            return (ring(1.4, z: -1, count: n) + [Vector4(0, 0, 1.6, 0)],
                    loop(n) + stride(from: 0, to: n, by: 6).map { ($0, n) })
        case .cylinder:
            return (ring(1.2, z: -1.3, count: n) + ring(1.2, z: 1.3, count: n),
                    loop(n) + loop(n, from: n) + stride(from: 0, to: n, by: 6).map { ($0, $0 + n) })
        case .pyramid:
            return (ring(1.7, z: -0.9, count: 4) + [Vector4(0, 0, 1.6, 0)], loop(4) + (0..<4).map { ($0, 4) })
        case .tetrahedron:
            let points = [Vector4(1, 1, 1, 0), Vector4(1, -1, -1, 0), Vector4(-1, 1, -1, 0), Vector4(-1, -1, 1, 0)]
            return (points.map { $0 * 1.1 }, [(0, 1), (0, 2), (0, 3), (1, 2), (1, 3), (2, 3)])
        case .octahedron:
            return (ring(1.8, z: 0, count: 4) + [Vector4(0, 0, 1.8, 0), Vector4(0, 0, -1.8, 0)],
                    loop(4) + (0..<4).flatMap { [($0, 4), ($0, 5)] })
        case .prism:
            return (ring(1.5, z: -1.1, count: 3) + ring(1.5, z: 1.1, count: 3),
                    loop(3) + loop(3, from: 3) + (0..<3).map { ($0, $0 + 3) })
        case .tesseract, .fiveCell, .sixteenCell:
            let polytope = polytope!
            return (polytope.vertices, polytope.edges)
        }
    }

    /// Full combinatorics for the 4D bodies with flat sides.
    var polytope: Polytope? {
        switch self {
        case .tesseract: return .tesseract
        case .fiveCell: return .fiveCell
        case .sixteenCell: return .sixteenCell
        default: return nil
        }
    }
}

/// One round of the game.
@Observable
final class VisitorGame {
    let level: PuzzleLevel
    let shape: VisitorShape
    let choices: [VisitorShape]
    /// How the visitor is turned while it travels through the world of the player.
    let orientation: Rotation4

    /// Where the world of the player currently cuts the visitor, −2 … 2.
    var position = -2.0
    private(set) var wrongGuesses: Set<VisitorShape> = []
    private(set) var isSolved = false

    @ObservationIgnored private var view = Rotation4.identity
    @ObservationIgnored private var lastFrame: Date?
    @ObservationIgnored private let points: [Vector4]
    @ObservationIgnored private let outline: [(Int, Int)]
    @ObservationIgnored var turns = true
    private(set) var revision = 0

    static let range = -2.0...2.0
    /// The levels up to this one take place in Flatland.
    static let flatlandLevels = 12

    var isFlatland: Bool { !shape.isFourDimensional }

    init(level: PuzzleLevel) {
        self.level = level
        var random = SeededRandom(seed: level.seed)
        let flat = level.size <= Self.flatlandLevels
        let family = VisitorShape.allCases.filter { $0.isFourDimensional != flat }
        // Go through all shapes before one is repeated.
        let index = flat ? (level.size - 1) % family.count
            : (level.size - Self.flatlandLevels - 1 + random.next(below: 2) * 2) % family.count
        let shape = family[index]
        self.shape = shape

        let others = random.shuffled(Array(family.indices)).map { family[$0] }.filter { $0 != shape }.prefix(3)
        let picked = [shape] + others
        choices = random.shuffled(Array(picked.indices)).map { picked[$0] }

        // The first visitors of each chapter arrive upright, later ones are tilted.
        var orientation = Rotation4.identity
        let stage = flat ? level.size : level.size - Self.flatlandLevels
        if stage > 4 {
            let planes: [RotationPlane] = flat ? [.xy, .xz, .yz] : [.xw, .yw, .zw, .xy, .xz]
            for plane in planes { orientation.rotate(plane, by: 0.25 + Double(random.next(below: 100)) / 100) }
        }
        self.orientation = orientation
        let body = shape.body
        points = body.points.map { orientation.apply($0) }
        outline = body.outline
    }

    var stars: Int { isSolved ? max(3 - wrongGuesses.count, 1) : 0 }

    func guess(_ choice: VisitorShape) {
        guard !isSolved, choices.contains(choice) else { return }
        if choice == shape {
            isSolved = true
        } else {
            wrongGuesses.insert(choice)
        }
    }

    // MARK: Slices

    /// The part of the visitor that lies in the world of the player.
    /// Empty for round bodies, see `roundSliceRadius`.
    func slice(at position: Double) -> CrossSection {
        if shape.isRound { return .empty }
        if let polytope = shape.polytope {
            return CrossSection(polytope: polytope, vertices: points, position: position)
        }
        return .flat(points: points, height: position)
    }

    static func roundSliceRadius(at position: Double) -> Double {
        max(VisitorShape.roundRadius * VisitorShape.roundRadius - position * position, 0).squareRoot()
    }

    // MARK: Drawing

    func drag(dx: Double, dy: Double) {
        guard !isFlatland || isSolved else { return } // Flatland has no "around".
        view.rotate(.xz, by: -dx * .pi)
        view.rotate(.yz, by: dy * .pi)
        view.orthonormalize()
        revision += 1
    }

    func scene(at date: Date) -> TesseractScene {
        _ = revision
        let elapsed = lastFrame.map { min(max(date.timeIntervalSince($0), 0), 0.05) } ?? 0
        lastFrame = date
        if turns && (isSolved || !isFlatland) { view.rotate(.xz, by: 0.35 * elapsed) }

        // Flatland is seen from straight above until the secret is revealed.
        var camera = view
        if isSolved || !isFlatland { camera.rotate(.yz, by: isFlatland ? -1.1 : 0.35) }

        var scene = TesseractScene()
        // The visitor's position along its direction of travel would change the apparent size
        // of the slice. As long as the player guesses, slices are shown in their true size.
        let project = { (p: Vector4) -> Projector.Point in
            var q = p
            if !self.isSolved {
                if self.isFlatland { q.z = 0 }
                q.w = 0
            }
            return Projector().project(camera.apply(q))
        }

        if isSolved {
            let corners = points.map(project)
            scene.lines = outline.map { edge in
                TesseractScene.Line(start: corners[edge.0], end: corners[edge.1],
                                    startW: points[edge.0].w / 2, endW: points[edge.1].w / 2, edge: -1)
            }
        }

        if shape.isRound {
            addRoundSlice(to: &scene, project: project)
        } else {
            scene.addSlice(slice(at: position), project: project)
        }
        return scene
    }

    private func addRoundSlice(to scene: inout TesseractScene, project: (Vector4) -> Projector.Point) {
        let radius = Self.roundSliceRadius(at: position)
        guard radius > 0 else { return }
        let n = 48
        // A circle in Flatland, a ball drawn as three rings in space.
        for plane in isFlatland ? [RotationPlane.xy] : [.xy, .xz, .yz] {
            let ring = (0..<n).map { i -> Projector.Point in
                let angle = 2 * Double.pi * Double(i) / Double(n)
                var p = isFlatland ? Vector4(0, 0, position, 0) : Vector4(0, 0, 0, position)
                p[plane.axes.0] += radius * cos(angle)
                p[plane.axes.1] += radius * sin(angle)
                return project(p)
            }
            for i in 0..<n {
                scene.sliceLines.append(.init(start: ring[i], end: ring[(i + 1) % n], startW: 0, endW: 0, edge: -1))
            }
            scene.slicePolygons.append(.init(points: ring, w: 0, depth: 0))
        }
    }
}
