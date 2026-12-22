//
//  VisitorTests.swift
//  TesseractAxTests
//

import XCTest
@testable import TesseractAx

final class VisitorTests: XCTestCase {
    private var levels: [PuzzleLevel] {
        (1...PuzzleLevel.count(.visitors)).map { .numbered(.visitors, $0) }
            + (9_000..<9_300).map { .daily(day: $0) }.filter { $0.kind == .visitors }
    }

    func testPolytopeCounts() {
        for (body, counts) in [(Polytope.tesseract, [16, 32, 24, 8]), (.fiveCell, [5, 10, 10, 5]), (.sixteenCell, [8, 24, 32, 16])] {
            XCTAssertEqual([body.vertices.count, body.edges.count, body.faces.count, body.cells.count], counts)
            let lengths = body.edges.map { (body.vertices[$0.0] - body.vertices[$0.1]).length }
            XCTAssertEqual(lengths.min()!, lengths.max()!, accuracy: 1e-12, "regular")
        }
    }

    func testLevelsAreFair() {
        for level in levels {
            let game = VisitorGame(level: level)
            XCTAssertEqual(Set(game.choices).count, 4)
            XCTAssertTrue(game.choices.contains(game.shape))
            XCTAssertTrue(game.choices.allSatisfy { $0.isFourDimensional == game.shape.isFourDimensional })
        }
        XCTAssertEqual(Set((1...8).map { VisitorGame(level: .numbered(.visitors, $0)).shape }).count, 8)
        XCTAssertEqual(Set((13...24).map { VisitorGame(level: .numbered(.visitors, $0)).shape }).count, 4)
    }

    func testVisitorAppearsAndVanishes() {
        for level in levels {
            let game = VisitorGame(level: level)
            let visible = stride(from: -2.0, through: 2.0, by: 0.05).filter {
                game.shape.isRound ? VisitorGame.roundSliceRadius(at: $0) > 0 : !game.slice(at: $0).isEmpty
            }
            XCTAssertGreaterThan(visible.count, 20, "\(level.title) \(game.shape)")
            XCTAssertLessThan(visible.count, 81, "\(level.title) \(game.shape)")
            for position in visible where !game.shape.isRound && game.shape.isFourDimensional {
                let slice = game.slice(at: position)
                XCTAssertEqual(slice.points.count - slice.edges.count + slice.faces.count, 2, "\(game.shape) at \(position)")
            }
        }
    }

    /// The hints in the explanations have to be true.
    func testFaceLimitsOfTheExplanations() {
        for level in levels {
            let game = VisitorGame(level: level)
            for position in stride(from: -1.99, to: 2.0, by: 0.013) {
                let slice = game.slice(at: position)
                guard !slice.isEmpty else { continue }
                let sides = slice.points.count
                switch game.shape {
                case .cube: XCTAssertLessThanOrEqual(sides, 6)
                case .tetrahedron: XCTAssertTrue([3, 4].contains(sides))
                case .octahedron: XCTAssertTrue([4, 6].contains(sides), "\(sides)")
                case .pyramid: XCTAssertTrue((3...5).contains(sides))
                case .tesseract: XCTAssertLessThanOrEqual(slice.faces.count, 8)
                case .fiveCell: XCTAssertLessThanOrEqual(slice.faces.count, 5)
                default: break
                }
            }
        }
    }

    func testFlatSliceAreaMatchesVolume() {
        // Cavalieri again: the areas of all slices of a cube with edge 2.2 add up to its volume.
        for number in [2, 10] {
            let game = VisitorGame(level: .numbered(.visitors, number))
            XCTAssertEqual(game.shape, .cube)
            let h = 0.001
            let volume = stride(from: -2 + h / 2, to: 2.0, by: h).reduce(0.0) { sum, z in
                let p = game.slice(at: z).points
                let area = p.indices.reduce(0.0) { $0 + p[$1].x * p[($1 + 1) % p.count].y - p[($1 + 1) % p.count].x * p[$1].y } / 2
                return sum + abs(area) * h
            }
            XCTAssertEqual(volume, 2.2 * 2.2 * 2.2, accuracy: 0.02)
        }
    }

    func testGuessing() {
        let game = VisitorGame(level: .numbered(.visitors, 1))
        game.guess(game.choices.first { $0 != game.shape }!)
        XCTAssertFalse(game.isSolved)
        XCTAssertEqual(game.stars, 0)
        game.guess(game.shape)
        XCTAssertTrue(game.isSolved)
        XCTAssertEqual(game.stars, 2)
    }

    func testSceneHidesTheVisitorUntilSolved() {
        for level in levels.prefix(24) {
            let game = VisitorGame(level: level)
            game.position = 0.1
            XCTAssertTrue(game.scene(at: Date()).lines.isEmpty)
            XCTAssertFalse(game.scene(at: Date()).sliceLines.isEmpty)
            game.guess(game.shape)
            XCTAssertFalse(game.scene(at: Date()).lines.isEmpty)
        }
    }
}
