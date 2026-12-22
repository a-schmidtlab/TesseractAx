//
//  Geometry4D.swift
//  TesseractAx
//
//  Pure 4D geometry. No SwiftUI in here, so everything can be unit tested.
//

import Foundation

/// A point or direction in four-dimensional space (x, y, z, w).
/// Convention: x points right, y points up, z points towards the viewer,
/// w points towards the viewer of the 4D projection.
typealias Vector4 = SIMD4<Double>

extension SIMD4 where Scalar == Double {
    func dot(_ other: SIMD4<Double>) -> Double { (self * other).sum() }
    var length: Double { self.dot(self).squareRoot() }
}

/// The six coordinate planes of 4D space. In 4D a rotation happens *in a plane*,
/// not around an axis, and there are 4 · 3 / 2 = 6 independent ones.
enum RotationPlane: Int, CaseIterable, Identifiable {
    case xy, xz, yz, xw, yw, zw

    var id: Int { rawValue }

    /// Indices of the two coordinates that are mixed by this rotation.
    var axes: (Int, Int) {
        switch self {
        case .xy: return (0, 1)
        case .xz: return (0, 2)
        case .yz: return (1, 2)
        case .xw: return (0, 3)
        case .yw: return (1, 3)
        case .zw: return (2, 3)
        }
    }

    /// True if the rotation moves points along the fourth axis.
    var involvesW: Bool { axes.1 == 3 }

    var name: String {
        switch self {
        case .xy: return "XY"
        case .xz: return "XZ"
        case .yz: return "YZ"
        case .xw: return "XW"
        case .yw: return "YW"
        case .zw: return "ZW"
        }
    }
}

/// An orientation in 4D space: an orthogonal 4×4 matrix with determinant +1,
/// stored by columns (the images of the four basis vectors).
///
/// The orientation is accumulated step by step instead of being rebuilt from six
/// angles. That way every slider and every drag always turns the object in the
/// plane the viewer sees, and pausing or changing a speed never makes it jump.
struct Rotation4: Equatable {
    private(set) var columns: [Vector4]

    static let identity = Rotation4(columns: [
        Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1),
    ])

    private init(columns: [Vector4]) {
        self.columns = columns
    }

    func apply(_ v: Vector4) -> Vector4 {
        columns[0] * v.x + columns[1] * v.y + columns[2] * v.z + columns[3] * v.w
    }

    /// Applies a further rotation by `angle` (radians) in `plane`.
    mutating func rotate(_ plane: RotationPlane, by angle: Double) {
        guard angle != 0 else { return }
        let (i, j) = plane.axes
        let c = cos(angle), s = sin(angle)
        for k in 0..<4 {
            let a = columns[k][i], b = columns[k][j]
            columns[k][i] = a * c - b * s
            columns[k][j] = a * s + b * c
        }
    }

    /// Advances the orientation by angular velocities (radians per second,
    /// indexed by `RotationPlane.rawValue`) over `time` seconds.
    ///
    /// Rotations in different planes do not commute. Applying them forwards and
    /// backwards with half the angle each cancels the leading error, so the motion
    /// does not depend on the frame rate or on the order of the planes.
    mutating func advance(velocities: [Double], time: Double) {
        let planes = RotationPlane.allCases
        for plane in planes { rotate(plane, by: velocities[plane.rawValue] * time / 2) }
        for plane in planes.reversed() { rotate(plane, by: velocities[plane.rawValue] * time / 2) }
        orthonormalize()
    }

    /// Removes accumulated rounding errors (Gram–Schmidt).
    mutating func orthonormalize() {
        for k in 0..<4 {
            var v = columns[k]
            for m in 0..<k { v -= columns[m] * v.dot(columns[m]) }
            columns[k] = v / v.length
        }
    }

    /// The rotation that turns `direction` onto the w axis.
    static func aligningWithW(_ direction: Vector4) -> Rotation4 {
        var rotation = Rotation4.identity
        for plane in [RotationPlane.xw, .yw, .zw] {
            let v = rotation.apply(direction)
            rotation.rotate(plane, by: atan2(v[plane.axes.0], v.w))
        }
        return rotation
    }
}

/// Combinatorics of the tesseract: 16 vertices, 32 edges, 24 square faces, 8 cubic cells.
///
/// Vertex `i` is described by four bits: bit `a` says whether coordinate `a` is +1 or −1.
/// Two vertices share an edge exactly if they differ in one bit.
enum Tesseract {
    struct Edge {
        let a: Int, b: Int
        /// The axis this edge runs along (0 = x … 3 = w).
        let axis: Int
    }

    struct Face {
        /// Vertices in cyclic order.
        let vertices: [Int]
        /// Indices into `Tesseract.edges`, also in cyclic order.
        let edges: [Int]
    }

    struct Cell {
        let axis: Int
        let positive: Bool
        /// Indices into `Tesseract.faces`.
        let faces: [Int]
    }

    static let vertices: [Vector4] = (0..<16).map { i in
        Vector4(i & 1 == 0 ? -1 : 1, i & 2 == 0 ? -1 : 1, i & 4 == 0 ? -1 : 1, i & 8 == 0 ? -1 : 1)
    }

    static let edges: [Edge] = (0..<4).flatMap { axis in
        (0..<16).filter { $0 & (1 << axis) == 0 }.map { Edge(a: $0, b: $0 | (1 << axis), axis: axis) }
    }

    static let faces: [Face] = {
        func edgeIndex(_ p: Int, _ q: Int) -> Int {
            edges.firstIndex { $0.a == min(p, q) && $0.b == max(p, q) }!
        }
        var result: [Face] = []
        for a in 0..<4 {
            for b in (a + 1)..<4 {
                for base in 0..<16 where base & (1 << a) == 0 && base & (1 << b) == 0 {
                    let v = [base, base | 1 << a, base | 1 << a | 1 << b, base | 1 << b]
                    result.append(Face(vertices: v, edges: (0..<4).map { edgeIndex(v[$0], v[($0 + 1) % 4]) }))
                }
            }
        }
        return result
    }()

    static let cells: [Cell] = (0..<4).flatMap { axis in
        [false, true].map { positive in
            let members = faces.indices.filter { f in
                faces[f].vertices.allSatisfy { ($0 & (1 << axis) != 0) == positive }
            }
            return Cell(axis: axis, positive: positive, faces: Array(members))
        }
    }

    /// Distance of every vertex from the centre: √(1+1+1+1).
    static let circumradius = 2.0
}

/// How 4D points are flattened onto the screen.
enum ProjectionMode: Int, CaseIterable, Identifiable {
    case perspective, parallel
    var id: Int { rawValue }
}

/// Projects 4D → 3D → 2D. The result is normalised: the whole object always stays
/// inside the unit circle, whatever its orientation.
struct Projector {
    var mode: ProjectionMode = .perspective

    /// Distance of the 4D eye from the origin along w. Must exceed the circumradius.
    static let eyeW = 3.0
    /// Distance of the 3D eye from the origin along z.
    static let eyeZ = 8.0

    struct Point {
        var x: Double
        var y: Double
        /// 3D depth in −1 (far) … 1 (near).
        var depth: Double
    }

    /// Largest radius a sphere of radius `r` can reach after a central projection
    /// from distance `d` (onto the plane through the centre).
    static func projectedRadius(_ r: Double, from d: Double) -> Double {
        d * r / (d * d - r * r).squareRoot()
    }

    private static let radius3D = projectedRadius(Tesseract.circumradius, from: eyeW)
    private static let radius2D = projectedRadius(radius3D, from: eyeZ)

    func project(_ v: Vector4) -> Point {
        switch mode {
        case .perspective:
            // Central projection from (0, 0, 0, eyeW) onto the space w = 0 …
            let k4 = Self.eyeW / (Self.eyeW - v.w)
            let z = v.z * k4
            // … followed by an ordinary camera looking along −z.
            let k3 = Self.eyeZ / (Self.eyeZ - z)
            let k = k4 * k3 / Self.radius2D
            return Point(x: v.x * k, y: v.y * k, depth: z / Self.radius3D)
        case .parallel:
            // Orthogonal projection: simply forget w, then z. Parallel edges stay parallel.
            let r = Tesseract.circumradius
            return Point(x: v.x / r, y: v.y / r, depth: v.z / r)
        }
    }
}

/// How many corners, edges, squares … an n-dimensional cube has.
enum CubeCounts {
    /// C(n, k) · 2ⁿ⁻ᵏ: choose the k directions the element spans, then for each
    /// remaining direction one of the two sides.
    static func elements(ofDimension k: Int, inCube n: Int) -> Int {
        guard k >= 0, k <= n else { return 0 }
        let binomial = (0..<k).reduce(1) { $0 * (n - $1) / ($1 + 1) }
        return binomial << (n - k)
    }
}
