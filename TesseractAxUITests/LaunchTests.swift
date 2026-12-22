//
//  LaunchTests.swift
//  TesseractAxUITests
//

import XCTest

@MainActor
final class LaunchTests: XCTestCase {
    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["visitors-1"].waitForExistence(timeout: 20))
        return app
    }

    private func canvas(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)["tesseract-canvas"].firstMatch
    }

    private func isMoving(_ element: XCUIElement) -> Bool {
        let before = element.screenshot().pngRepresentation
        Thread.sleep(forTimeInterval: 0.7)
        return element.screenshot().pngRepresentation != before
    }

    private func keep(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testTesseractRotatesOnLaunch() {
        XCTAssertTrue(isMoving(canvas(launch())))
    }

    func testPlayVisitors() {
        let app = launch()
        keep("1-Play")
        app.buttons["visitors-1"].tap()
        let start = app.buttons["Let it pass through"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        Thread.sleep(forTimeInterval: 2)
        keep("2-Visitors")
        app.buttons["choice-sphere"].tap()
        XCTAssertTrue(app.buttons["Next level"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        keep("3-Visitors-solved")
        app.buttons["Next level"].tap()
        XCTAssertTrue(app.navigationBars["Visitors 2"].waitForExistence(timeout: 5))
    }

    func testPlayBoardGames() {
        let app = launch()
        for (game, name) in [("lights", "4-Lights"), ("path", "5-Path")] {
            let level = app.buttons["\(game)-3"]
            for _ in 0..<8 where !level.isHittable { app.swipeUp() }
            level.tap()
            let hint = app.buttons["Hint"]
            XCTAssertTrue(hint.waitForExistence(timeout: 5))
            hint.tap()

            // Tap around until a corner is hit and the move is counted.
            let moved = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Moves: 1 '")).firstMatch
            let board = canvas(app)
            search: for y in stride(from: 0.2, through: 0.8, by: 0.1) {
                for x in stride(from: 0.2, through: 0.8, by: 0.12) {
                    board.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
                    if moved.exists { break search }
                }
            }
            XCTAssertTrue(moved.exists, "tapping a corner must count as a move")
            app.buttons["Undo"].tap()
            app.buttons["Hint"].tap()
            keep(name)
            app.navigationBars.buttons.firstMatch.tap()
            XCTAssertTrue(app.navigationBars["Play"].waitForExistence(timeout: 5))
        }
    }

    func testTesseractKeepsRotatingAfterGestures() {
        let app = launch()
        app.buttons["Explore"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 5))
        let tesseract = canvas(app)
        XCTAssertTrue(isMoving(tesseract), "rotates after launch")
        tesseract.swipeLeft()
        XCTAssertTrue(isMoving(tesseract), "rotates after a drag")
        tesseract.pinch(withScale: 1.4, velocity: 1)
        XCTAssertTrue(isMoving(tesseract), "rotates after a pinch")
        app.buttons["Pause"].tap()
        XCTAssertTrue(app.buttons["Rotate"].waitForExistence(timeout: 5))
        XCTAssertFalse(isMoving(tesseract), "stands still when paused")
    }

    func testAllScreens() {
        let app = launch()
        app.buttons["Explore"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
        keep("6-Explore")

        app.buttons["Settings"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5))
        keep("7-Settings")
        app.buttons["Done"].tap()

        app.buttons["Build"].firstMatch.tap()
        let add = app.buttons["Add a dimension"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        for _ in 0..<4 { add.tap() }
        XCTAssertTrue(app.buttons["Start again"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 4.5)
        keep("8-Build")

        app.buttons["Slices"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Let it pass through"].waitForExistence(timeout: 5))
        keep("9-Slices")

        app.buttons["Learn"].firstMatch.tap()
        app.staticTexts["Quiz"].firstMatch.tap()
        XCTAssertTrue(app.buttons["16"].waitForExistence(timeout: 5))
        app.buttons["16"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 5))
        keep("a-Quiz")
        app.navigationBars.buttons.firstMatch.tap()

        app.staticTexts["What a tesseract is made of"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Inner and outer cube"].waitForExistence(timeout: 5))
        keep("b-Learn")
    }
}
