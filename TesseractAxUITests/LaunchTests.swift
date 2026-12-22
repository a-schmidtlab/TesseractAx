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
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 20), "The tesseract must rotate on launch")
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

    func testTesseractKeepsRotatingAfterGestures() {
        let app = launch()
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
        keep("1-Explore")

        app.buttons["Settings"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5))
        keep("2-Settings")
        app.buttons["Done"].tap()

        app.buttons["Build"].firstMatch.tap()
        let add = app.buttons["Add a dimension"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        for _ in 0..<4 { add.tap() }
        XCTAssertTrue(app.buttons["Start again"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 4.5)
        keep("3-Build")

        app.buttons["Slices"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Let it pass through"].waitForExistence(timeout: 5))
        keep("4-Slices")

        app.buttons["Quiz"].firstMatch.tap()
        app.buttons["16"].tap()
        XCTAssertTrue(app.staticTexts["Correct!"].waitForExistence(timeout: 5))
        keep("5-Quiz")

        app.buttons["Learn"].firstMatch.tap()
        app.staticTexts["What a tesseract is made of"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Inner and outer cube"].waitForExistence(timeout: 5))
        keep("6-Learn")
    }
}
