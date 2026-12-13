// Oberflächen-Tests für Mein Leben (XCTest), Phase P9.

import XCTest

final class MeinLebenUITests: XCTestCase {
    @MainActor
    func testHeuteZeigtMeinWetter() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["app-A10"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["app-A02"].exists)   // nicht gebaute Apps nicht auf „Heute“
    }

    @MainActor
    func testAppsZeigtAlleSechzehnApps() throws {
        let app = XCUIApplication()
        app.launch()
        let apps = app.buttons["Apps"].firstMatch
        XCTAssertTrue(apps.waitForExistence(timeout: 10))
        apps.tap()
        XCTAssertTrue(app.buttons["app-A01"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["app-A10"].isEnabled)
        XCTAssertFalse(app.buttons["app-A02"].isEnabled)
        app.swipeUp()
        XCTAssertTrue(app.buttons["app-A16"].waitForExistence(timeout: 5))
    }
}
