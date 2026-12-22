//
//  CrossSection.swift
//  TesseractAx
//
//  The exact intersection of the rotated tesseract with the 3D space w = position.
//

import Foundation

/// A convex polyhedron: what a 3D being sees while the tesseract passes through its space.
struct CrossSection {
    /// Corner points (all have w = position).
    let points: [Vector4]
    /// Pairs of indices into `points`.
    let edges: [(Int, Int)]
    /// Polygons as cyclic lists of indices into `points`.
    let faces: [[Int]]

    static let empty = CrossSection(points: [], edges: [], faces: [])

    /// Lets a hand-moved slider hit the exact centre, where the most symmetrical slices are.
    static func snappedToCentre(_ position: Double) -> Double {
        abs(position) < 0.03 ? 0 : position
    }

    var isEmpty: Bool { faces.isEmpty }

    private init(points: [Vector4], edges: [(Int, Int)], faces: [[Int]]) {
        self.points = points
        self.edges = edges
        self.faces = faces
    }

    /// Slices the tesseract whose 16 rotated vertices are given.
    ///
    /// Each tesseract edge that crosses the slicing space yields a corner, each square
    /// yields an edge, and each cubic cell yields a polygon.
    init(vertices: [Vector4], position: Double) {
        let above = vertices.map { $0.w >= position }

        // 1. Corners. Corners that coincide (slice through a vertex) are merged.
        var points: [Vector4] = []
        var pointOfEdge = [Int?](repeating: nil, count: Tesseract.edges.count)
        for (index, edge) in Tesseract.edges.enumerated() where above[edge.a] != above[edge.b] {
            let p = vertices[edge.a], q = vertices[edge.b]
            let t = (position - p.w) / (q.w - p.w)
            let point = p + (q - p) * t
            if let known = points.firstIndex(where: { ($0 - point).length < 1e-6 }) {
                pointOfEdge[index] = known
            } else {
                pointOfEdge[index] = points.count
                points.append(point)
            }
        }

        // 2. Edges. A linear function changes sign on a square's outline either never or twice.
        var segmentOfFace = [(Int, Int)?](repeating: nil, count: Tesseract.faces.count)
        var edges: [(Int, Int)] = []
        for (index, face) in Tesseract.faces.enumerated() {
            let ends = face.edges.compactMap { pointOfEdge[$0] }
            guard ends.count == 2, ends[0] != ends[1] else { continue }
            let segment = (min(ends[0], ends[1]), max(ends[0], ends[1]))
            segmentOfFace[index] = segment
            if !edges.contains(where: { $0 == segment }) { edges.append(segment) }
        }

        // 3. Polygons. Inside one cube the segments form a single closed loop.
        var faces: [[Int]] = []
        for cell in Tesseract.cells {
            var open = cell.faces.compactMap { segmentOfFace[$0] }
            guard open.count >= 3 else { continue }
            let first = open.removeLast()
            var loop = [first.0, first.1]
            while let next = open.firstIndex(where: { $0.0 == loop.last! || $0.1 == loop.last! }) {
                let segment = open.remove(at: next)
                let point = segment.0 == loop.last! ? segment.1 : segment.0
                if point == loop[0] { break }
                loop.append(point)
            }
            if loop.count >= 3 { faces.append(loop) }
        }

        // Touching the tesseract in a corner, edge or square is not a solid slice.
        if faces.count < 4 {
            self = .empty
        } else {
            self.init(points: points, edges: edges, faces: faces)
        }
    }

    /// Common name of the solid, derived from its polygons.
    var name: String {
        let sizes = faces.map(\.count).sorted()
        let lengths = edges.map { (points[$0.0] - points[$0.1]).length }
        let regular = (lengths.max() ?? 0) - (lengths.min() ?? 0) < 1e-3
        switch sizes {
        case []: return "Nothing – the tesseract does not touch our space"
        case [3, 3, 3, 3]: return regular ? "Regular tetrahedron" : "Tetrahedron"
        case [3, 3, 3, 3, 3, 3, 3, 3]: return regular ? "Regular octahedron" : "Octahedron"
        case [3, 3, 3, 3, 6, 6, 6, 6]: return "Truncated tetrahedron"
        case [3, 3, 4, 4, 4]: return "Triangular prism"
        case [4, 4, 4, 4, 4, 4]: return isRightAngled ? (regular ? "Cube" : "Box") : "Parallelepiped"
        case [4, 4, 4, 4, 4, 4, 6, 6]: return "Hexagonal prism"
        default: return "Polyhedron with \(faces.count) faces"
        }
    }

    private var isRightAngled: Bool {
        faces.allSatisfy { face in
            let a = points[face[1]] - points[face[0]]
            let b = points[face[2]] - points[face[1]]
            return abs(a.dot(b)) < 1e-3 * a.length * b.length
        }
    }
}
