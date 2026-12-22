//
//  Geometry4DTests.swift
//  TesseractAxTests
//

import XCTest
@testable import TesseractAx

final class Geometry4DTests: XCTestCase {

    /// Reproducible random numbers (SplitMix64).
    private struct Random: RandomNumberGenerator {
        var state: UInt64 = 42
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    private var random = Random()

    private func randomRotation() -> Rotation4 {
        var rotation = Rotation4.identity
        for _ in 0..<2 {
            for plane in RotationPlane.allCases {
                rotation.rotate(plane, by: Double.random(in: -Double.pi...Double.pi, using: &random))
            }
        }
        return rotation
    }

    private func slice(_ rotation: Rotation4, at w: Double) -> CrossSection {
        CrossSection(vertices: Tesseract.vertices.map(rotation.apply), position: w)
    }

    /// Volume of a convex polyhedron lying in a space w = const.
    private func volume(_ section: CrossSection) -> Double {
        guard !section.isEmpty else { return 0 }
        let centre = section.points.reduce(Vector4(repeating: 0), +) / Double(section.points.count)
        var total = 0.0
        for face in section.faces {
            let a = section.points[face[0]] - centre
            for i in 1..<(face.count - 1) {
                let b = section.points[face[i]] - centre, c = section.points[face[i + 1]] - centre
                total += abs(a.x * (b.y * c.z - b.z * c.y) - a.y * (b.x * c.z - b.z * c.x)
                             + a.z * (b.x * c.y - b.y * c.x)) / 6
            }
        }
        return total
    }

    // MARK: Tesseract

    func testCounts() {
        XCTAssertEqual(Tesseract.vertices.count, 16)
        XCTAssertEqual(Tesseract.edges.count, 32)
        XCTAssertEqual(Tesseract.faces.count, 24)
        XCTAssertEqual(Tesseract.cells.count, 8)
        XCTAssertTrue(Tesseract.cells.allSatisfy { $0.faces.count == 6 })
    }

    func testAllEdgesHaveTheSameLengthAndFourMeetInEveryCorner() {
        for edge in Tesseract.edges {
            XCTAssertEqual((Tesseract.vertices[edge.a] - Tesseract.vertices[edge.b]).length, 2)
        }
        for vertex in 0..<16 {
            XCTAssertEqual(Tesseract.edges.filter { $0.a == vertex || $0.b == vertex }.count, 4)
        }
    }

    // MARK: Rotation

    func testQuarterTurnMapsFirstAxisToSecond() {
        for plane in RotationPlane.allCases {
            var rotation = Rotation4.identity
            rotation.rotate(plane, by: .pi / 2)
            var from = Vector4(repeating: 0), to = from
            from[plane.axes.0] = 1
            to[plane.axes.1] = 1
            XCTAssertEqual((rotation.apply(from) - to).length, 0, accuracy: 1e-12)
        }
    }

    func testRotationStaysOrthogonalAfterAnHourOfFrames() {
        var rotation = Rotation4.identity
        for _ in 0..<216_000 { rotation.advance(velocities: [0.3, -0.7, 0.2, 1.1, 0.5, -0.9], time: 1.0 / 60) }
        for i in 0..<4 {
            for j in 0..<4 {
                XCTAssertEqual(rotation.columns[i].dot(rotation.columns[j]), i == j ? 1 : 0, accuracy: 1e-12)
            }
        }
    }

    func testMotionDoesNotDependOnFrameRate() {
        let velocities = [0.3, -0.7, 0.2, 1.1, 0.5, -0.9]
        var slow = Rotation4.identity, fast = Rotation4.identity
        for _ in 0..<300 { slow.advance(velocities: velocities, time: 1.0 / 30) }
        for _ in 0..<1200 { fast.advance(velocities: velocities, time: 1.0 / 120) }
        for k in 0..<4 {
            XCTAssertEqual((slow.columns[k] - fast.columns[k]).length, 0, accuracy: 2e-3)
        }
    }

    func testAligningWithW() {
        for direction in [Vector4(1, 0, 0, 0), Vector4(1, 1, 0, 0), Vector4(1, 1, 1, 0), Vector4(1, 1, 1, 1)] {
            let image = Rotation4.aligningWithW(direction).apply(direction)
            XCTAssertEqual((image - Vector4(0, 0, 0, direction.length)).length, 0, accuracy: 1e-12)
        }
    }

    // MARK: Projection

    func testProjectionStaysInsideUnitCircle() {
        for mode in ProjectionMode.allCases {
            let projector = Projector(mode: mode)
            var largest = 0.0
            for _ in 0..<20_000 {
                let rotation = randomRotation()
                let p = projector.project(rotation.apply(Vector4(1, 1, 1, 1)))
                largest = max(largest, (p.x * p.x + p.y * p.y).squareRoot())
                XCTAssertLessThanOrEqual(abs(p.depth), 1 + 1e-9)
            }
            XCTAssertLessThanOrEqual(largest, 1 + 1e-9)
            XCTAssertGreaterThan(largest, 0.97, "the bound should be tight")
        }
    }

    func testParallelProjectionKeepsParallelEdgesParallel() {
        let rotation = randomRotation()
        let points = Tesseract.vertices.map { Projector(mode: .parallel).project(rotation.apply($0)) }
        for axis in 0..<4 {
            let directions = Tesseract.edges.filter { $0.axis == axis }
                .map { (points[$0.b].x - points[$0.a].x, points[$0.b].y - points[$0.a].y) }
            for d in directions {
                XCTAssertEqual(d.0, directions[0].0, accuracy: 1e-12)
                XCTAssertEqual(d.1, directions[0].1, accuracy: 1e-12)
            }
        }
    }

    func testCloserInWAppearsLarger() {
        let near = Projector().project(Vector4(1, 0, 0, 1)), far = Projector().project(Vector4(1, 0, 0, -1))
        XCTAssertEqual(near.x / far.x, 2, accuracy: 1e-12) // (3 + 1) / (3 − 1)
    }

    // MARK: Cross-section

    func testKnownSlices() {
        let cube = slice(.identity, at: 0.3)
        XCTAssertEqual(cube.name, "Cube")
        XCTAssertEqual(volume(cube), 8, accuracy: 1e-12)

        let corner = Rotation4.aligningWithW(Vector4(1, 1, 1, 1))
        XCTAssertEqual(slice(corner, at: 1.5).name, "Regular tetrahedron")
        XCTAssertEqual(slice(corner, at: 0.5).name, "Truncated tetrahedron")
        let octahedron = slice(corner, at: 0)
        XCTAssertEqual(octahedron.name, "Regular octahedron")
        XCTAssertEqual([octahedron.points.count, octahedron.edges.count, octahedron.faces.count], [6, 12, 8])

        XCTAssertEqual(slice(.aligningWithW(Vector4(1, 1, 0, 0)), at: 0.5).name, "Box")
        XCTAssertEqual(slice(.aligningWithW(Vector4(1, 1, 1, 0)), at: 0).name, "Hexagonal prism")
        XCTAssertEqual(slice(.aligningWithW(Vector4(1, 1, 1, 0)), at: 1.2).name, "Triangular prism")
        XCTAssertTrue(slice(corner, at: 2.01).isEmpty)
        XCTAssertTrue(slice(.identity, at: 1.01).isEmpty)
    }

    func testSliderReachesTheOctahedron() {
        let corner = Rotation4.aligningWithW(Vector4(1, 1, 1, 1))
        for position in [-0.02, -0.001, 0.004, 0.02] {
            XCTAssertEqual(slice(corner, at: CrossSection.snappedToCentre(position)).name, "Regular octahedron")
        }
        XCTAssertEqual(CrossSection.snappedToCentre(0.5), 0.5)
    }

    func testRandomSlicesAreClosedConvexPolyhedra() {
        for _ in 0..<5_000 {
            let rotation = randomRotation()
            let w = Double.random(in: -2...2, using: &random)
            let section = slice(rotation, at: w)
            guard !section.isEmpty else { continue }
            XCTAssertEqual(section.points.count - section.edges.count + section.faces.count, 2, "Euler")
            XCTAssertEqual(section.faces.reduce(0) { $0 + $1.count }, 2 * section.edges.count)
            for point in section.points { XCTAssertEqual(point.w, w, accuracy: 1e-12) }
        }
    }

    /// Cavalieri: the volumes of all slices add up to the 4D volume 2⁴ = 16.
    func testSliceVolumesAddUpToHypervolume() {
        for _ in 0..<20 {
            let rotation = randomRotation()
            let steps = 2_000
            let h = 4.0 / Double(steps)
            let sum = (0..<steps).reduce(0.0) { $0 + volume(slice(rotation, at: -2 + (Double($1) + 0.5) * h)) * h }
            XCTAssertEqual(sum, 16, accuracy: 1e-3)
        }
    }

    // MARK: Scene

    func testDimensionBuilderDropsCollapsedEdges() {
        let counts = [Vector4(0, 0, 0, 0), Vector4(1, 0, 0, 0), Vector4(1, 1, 0, 0), Vector4(1, 1, 1, 0), Vector4(1, 1, 1, 1)]
            .map { extents -> Int in
                let scene = TesseractScene(rotation: .identity, extents: extents)
                return Set(scene.lines.map { [$0.start.x, $0.start.y, $0.start.depth, $0.end.x, $0.end.y, $0.end.depth] }).count
            }
        XCTAssertEqual(counts, [0, 1, 4, 12, 32])
    }

    func testScenePerformance() {
        let rotation = randomRotation()
        measure {
            for _ in 0..<1_000 { _ = TesseractScene(rotation: rotation, style: .solid, slicePosition: 0.2) }
        }
    }
}
