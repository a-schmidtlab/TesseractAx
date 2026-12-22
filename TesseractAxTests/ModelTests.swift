//
//  ModelTests.swift
//  TesseractAxTests
//

import XCTest
@testable import TesseractAx

final class ModelTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 0)

    func testTesseractRotatesAfterLaunch() {
        let model = TesseractModel()
        let before = model.rotation
        for frame in 0...60 { _ = model.scene(at: start.addingTimeInterval(Double(frame) / 60)) }
        XCTAssertNotEqual(model.rotation, before)
        // One second of 0.6 rad/s in the XW plane must show up in the w coordinate.
        XCTAssertGreaterThan(abs(model.rotation.columns[0].w), 0.3)
    }

    func testPauseStopsRotationAndResumeDoesNotJump() {
        let model = TesseractModel()
        _ = model.scene(at: start)
        model.isPlaying = false
        let before = model.rotation
        _ = model.scene(at: start.addingTimeInterval(1))
        XCTAssertEqual(model.rotation, before)

        model.isPlaying = true
        _ = model.scene(at: start.addingTimeInterval(3600))
        for k in 0..<4 { XCTAssertLessThan((model.rotation.columns[k] - before.columns[k]).length, 0.05) }
    }

    func testNearestPointFollowsTheFinger() {
        let near3D = Vector4(0, 0, 1, 0), near4D = Vector4(0, 0, 0, 1)
        for (fourth, point) in [(false, near3D), (true, near4D)] {
            let model = TesseractModel(rotation: .identity)
            model.drag(dx: 0.1, dy: 0, inFourthDimension: fourth)
            XCTAssertGreaterThan(model.rotation.apply(point).x, 0)
            model.reset()
            model.drag(dx: 0, dy: 0.1, inFourthDimension: fourth) // finger moves down
            XCTAssertLessThan(model.rotation.apply(point).y, 0)
        }
    }

    func testRotatingIn3DDoesNotChangeTheSlice() {
        let base = Rotation4.aligningWithW(Vector4(1, 1, 1, 0))
        let model = TesseractModel(velocities: RotationPreset.threeD.velocities, rotation: TesseractModel.tilted(base))
        for frame in 0...100 { _ = model.scene(at: start.addingTimeInterval(Double(frame) / 60)) }
        model.drag(dx: 0.2, dy: -0.3, inFourthDimension: false)
        for vertex in Tesseract.vertices {
            XCTAssertEqual(model.rotation.apply(vertex).w, base.apply(vertex).w, accuracy: 1e-12)
        }
    }

    func testDimensionGrowsSmoothly() {
        let model = TesseractModel(dimension: 0)
        model.dimension = 2
        for frame in 0...60 { _ = model.scene(at: start.addingTimeInterval(Double(frame) / 60)) }
        XCTAssertEqual(model.shownDimension, 1, accuracy: 1e-6)
        for frame in 61...180 { _ = model.scene(at: start.addingTimeInterval(Double(frame) / 60)) }
        XCTAssertEqual(model.shownDimension, 2, accuracy: 1e-9)
        XCTAssertEqual(TesseractModel.extents(dimension: 2.5), Vector4(1, 1, 0.5, 0))
    }

    func testQuizIsConsistent() {
        for question in QuizQuestion.all {
            XCTAssertEqual(question.answers.count, 4)
            XCTAssertEqual(Set(question.answers).count, 4)
            XCTAssertTrue(question.answers.indices.contains(question.correct))
        }
        XCTAssertEqual(QuizQuestion.all[0].answers[QuizQuestion.all[0].correct], "\(Tesseract.vertices.count)")
        XCTAssertEqual(QuizQuestion.all[1].answers[QuizQuestion.all[1].correct], "\(Tesseract.cells.count) cubes")
        XCTAssertEqual(QuizQuestion.all[3].answers[QuizQuestion.all[3].correct], "\(RotationPlane.allCases.count)")
        XCTAssertEqual(QuizQuestion.all[8].answers[QuizQuestion.all[8].correct], "\(Tesseract.faces.count)")
    }
}
