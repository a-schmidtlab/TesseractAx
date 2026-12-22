//
//  TesseractScene.swift
//  TesseractAx
//
//  Turns an orientation into a flat, depth-sorted list of things to draw.
//

import Foundation

enum RenderStyle: Int, CaseIterable, Identifiable {
    case wireframe, solid
    var id: Int { rawValue }
}

/// Everything the canvas needs for one frame, in normalised coordinates
/// (unit circle, y up). Computed once per frame.
struct TesseractScene {
    struct Line {
        let start: Projector.Point
        let end: Projector.Point
        /// Position along the fourth axis, −1 (far) … 1 (near). Shown as colour.
        let startW: Double
        let endW: Double
        /// Index into `Tesseract.edges`; −1 for the edges of a slice.
        let edge: Int
        var depth: Double { (start.depth + end.depth) / 2 }
    }

    struct Polygon {
        let points: [Projector.Point]
        let w: Double
        let depth: Double
    }

    struct Dot {
        let point: Projector.Point
        let w: Double
    }

    var dots: [Dot] = []
    var lines: [Line] = []
    var polygons: [Polygon] = []
    var sliceLines: [Line] = []
    var slicePolygons: [Polygon] = []

    /// An empty scene.
    init() {}

    /// - Parameters:
    ///   - extents: Size along x, y, z, w (0…1). (1,1,1,0) is a cube, (1,1,0,0) a square.
    ///   - slicePosition: Adds the cross-section at this w coordinate.
    init(rotation: Rotation4,
         projector: Projector = Projector(),
         style: RenderStyle = .wireframe,
         extents: Vector4 = Vector4(1, 1, 1, 1),
         slicePosition: Double? = nil) {
        let vertices = Tesseract.vertices.map { rotation.apply($0 * extents) }
        let points = vertices.map(projector.project)
        let radius = Tesseract.circumradius

        dots = zip(points, vertices).map { Dot(point: $0, w: $1.w / radius) }

        // Edges and faces of zero length or area are left out (used by the dimension builder).
        let visible = (0..<4).map { extents[$0] > 1e-6 }

        for (index, edge) in Tesseract.edges.enumerated() where visible[edge.axis] {
            lines.append(Line(start: points[edge.a], end: points[edge.b],
                              startW: vertices[edge.a].w / radius, endW: vertices[edge.b].w / radius, edge: index))
        }
        lines.sort { $0.depth < $1.depth }

        if style == .solid {
            for face in Tesseract.faces where face.edges.allSatisfy({ visible[Tesseract.edges[$0].axis] }) {
                polygons.append(Self.polygon(face.vertices, points: points, vertices: vertices))
            }
            polygons.sort { $0.depth < $1.depth }
        }

        if let position = slicePosition {
            let slice = CrossSection(vertices: vertices, position: position)
            addSlice(slice, project: projector.project)
        }
    }

    mutating func addSlice(_ slice: CrossSection, project: (Vector4) -> Projector.Point) {
        let flat = slice.points.map(project)
        sliceLines = slice.edges.map { Line(start: flat[$0.0], end: flat[$0.1], startW: 0, endW: 0, edge: -1) }
        slicePolygons = slice.faces
            .map { Self.polygon($0, points: flat, vertices: slice.points) }
            .sorted { $0.depth < $1.depth }
    }

    private static func polygon(_ indices: [Int], points: [Projector.Point], vertices: [Vector4]) -> Polygon {
        let n = Double(indices.count)
        return Polygon(points: indices.map { points[$0] },
                       w: indices.reduce(0) { $0 + vertices[$1].w } / n / Tesseract.circumradius,
                       depth: indices.reduce(0) { $0 + points[$1].depth } / n)
    }
}

/// Colour and weight of the drawing. Colour tells the position along w,
/// opacity and line width tell the ordinary depth.
enum SceneStyle {
    typealias RGB = (red: Double, green: Double, blue: Double)

    private static let far: RGB = (0.55, 0.30, 1.00)   // purple, w = −2
    private static let near: RGB = (0.25, 0.95, 1.00)  // cyan, w = +2
    static let slice: RGB = (1.00, 0.62, 0.20)         // orange

    static func color(w: Double) -> RGB {
        let t = min(max((w + 1) / 2, 0), 1)
        return (far.red + (near.red - far.red) * t,
                far.green + (near.green - far.green) * t,
                far.blue + (near.blue - far.blue) * t)
    }

    /// 0 (far) … 1 (near)
    private static func nearness(_ depth: Double) -> Double { min(max((depth + 1) / 2, 0), 1) }

    static func opacity(depth: Double) -> Double { 0.35 + 0.65 * nearness(depth) }
    static func lineWidth(depth: Double) -> Double { 1.2 + 2.2 * nearness(depth) }
}
