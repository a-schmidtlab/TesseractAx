//
//  PuzzleTests.swift
//  TesseractAxTests
//

import XCTest
@testable import TesseractAx

final class PuzzleTests: XCTestCase {
    private var everyLevel: [PuzzleLevel] {
        [PuzzleKind.lights, .path].flatMap { kind in (1...PuzzleLevel.count(kind)).map { .numbered(kind, $0) } }
            + (9_000..<9_600).map { .daily(day: $0) }.filter { $0.kind != .visitors }
    }

    /// Follows the hints to the end.
    private func solve(_ game: PuzzleGame) {
        for _ in 0..<40 where !game.isSolved {
            game.showHint()
            switch game.hint {
            case .corner(let corner): XCTAssertTrue(game.tap(corner))
            case .stepBack: game.undo()
            case nil: return XCTFail("no hint for \(game.level.title)")
            }
        }
    }

    func testEveryLevelIsSolvableInTheStatedNumberOfMoves() {
        for level in everyLevel {
            let game = PuzzleGame(level: level)
            XCTAssertFalse(game.isSolved)
            solve(game)
            XCTAssertTrue(game.isSolved, level.title)
            XCTAssertEqual(game.moves, game.best, level.title)
        }
    }

    func testLightsRuleIsItsOwnInverse() {
        for lit in stride(from: 0, to: 0x10000, by: 7) {
            let taps = PuzzleGame.solution(lit: lit)
            XCTAssertEqual(taps.reduce(lit) { $0 ^ PuzzleGame.toggled(by: $1) }, 0xFFFF)
        }
    }

    func testTapSwitchesFiveCorners() {
        let game = PuzzleGame(level: .numbered(.lights, 20))
        let before = game.lit
        game.tap(5)
        XCTAssertEqual((before ^ game.lit).nonzeroBitCount, 5)
        game.undo()
        XCTAssertEqual(game.lit, before)
        XCTAssertEqual(game.moves, 0)
    }

    func testPathOnlyAllowsEdgesAndNewCorners() {
        let game = PuzzleGame(level: .numbered(.path, 24))
        let start = game.history[0]
        XCTAssertFalse(game.tap(start), "already there")
        XCTAssertFalse(game.tap(start ^ 0b11), "not joined by an edge")
        XCTAssertTrue(game.tap(start ^ 1))
        XCTAssertEqual(game.walkedEdges.count, 1)
        XCTAssertTrue(game.tap(start), "tapping the previous corner steps back")
        XCTAssertEqual(game.moves, 0)
        game.undo()
        XCTAssertEqual(game.history, [start], "the start cannot be removed")
    }

    func testDeadEndIsRecognised() {
        // Path 24 uses all 16 corners. Walk greedily until stuck: the hint must then say "step back".
        for number in 17...24 {
            let game = PuzzleGame(level: .numbered(.path, number))
            while let next = Tesseract.neighbours(of: game.history.last!).first(where: { corner in
                game.open >> corner & 1 == 1 && !game.history.contains(corner)
            }) { game.tap(next) }
            guard !game.isSolved else { continue }
            game.showHint()
            XCTAssertEqual(game.hint, .stepBack)
        }
    }

    func testStars() {
        let perfect = PuzzleGame(level: .numbered(.lights, 5))
        PuzzleGame.solution(lit: perfect.lit).forEach { perfect.tap($0) }
        XCTAssertEqual(perfect.stars, 3)
        let helped = PuzzleGame(level: .numbered(.lights, 5))
        solve(helped)
        XCTAssertLessThan(helped.stars, 3)
    }

    func testProgressIsSavedAndUnlocksLevels() {
        let name = "PuzzleTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let progress = PuzzleProgress(defaults: defaults)
        XCTAssertTrue(progress.isUnlocked(.path, 3))
        XCTAssertFalse(progress.isUnlocked(.path, 4))

        let game = PuzzleGame(level: .numbered(.path, 1))
        solve(game)
        progress.record(game.level, stars: game.stars, today: 100)
        XCTAssertTrue(progress.isUnlocked(.path, 4))
        XCTAssertFalse(progress.isUnlocked(.lights, 4))

        for day in [98, 99, 100] {
            progress.record(.daily(day: day), stars: 1, today: day)
        }
        let reloaded = PuzzleProgress(defaults: defaults)
        XCTAssertEqual(reloaded.stars(.numbered(.path, 1)), game.stars)
        XCTAssertEqual(reloaded.streak(today: 100), 3)
        XCTAssertEqual(reloaded.streak(today: 101), 3)
        XCTAssertEqual(reloaded.streak(today: 102), 0)
    }

    func testDayNumberAdvancesByOne() {
        let day = PuzzleLevel.dayNumber(Date(timeIntervalSinceReferenceDate: 800_000_000))
        XCTAssertEqual(PuzzleLevel.dayNumber(Date(timeIntervalSinceReferenceDate: 800_000_000 + 86_400)), day + 1)
    }

    func testCornerUnderTheFinger() {
        let model = TesseractModel()
        let scene = model.scene(at: Date(timeIntervalSinceReferenceDate: 0))
        for (index, dot) in scene.dots.enumerated() {
            let found = model.corner(x: dot.point.x, y: dot.point.y, within: 0.1)!
            XCTAssertLessThan(hypot(scene.dots[found].point.x - dot.point.x, scene.dots[found].point.y - dot.point.y), 0.021)
            XCTAssertNotEqual(model.corner(x: dot.point.x, y: dot.point.y, within: 0.1) { $0 != index }, index)
        }
        XCTAssertNil(model.corner(x: 3, y: 3, within: 0.1))
    }
}
