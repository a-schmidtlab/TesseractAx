//
//  LaunchTests.swift
//  TesseractAxUITests
//

import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testAllTabsOpen() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()

        let pause = app.buttons["Pause"], rotate = app.buttons["Rotate"]
        XCTAssertTrue(pause.waitForExistence(timeout: 5) || rotate.exists)

        for tab in ["Build", "Slices", "Quiz", "Learn", "Explore"] {
            app.buttons[tab].firstMatch.tap()
            XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 2))
        }
    }
}
