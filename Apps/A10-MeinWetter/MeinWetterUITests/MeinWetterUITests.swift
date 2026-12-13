// Oberflächen-Tests für Mein Wetter (XCTest) – Grundgerüst aus Phase P8.

import XCTest

final class MeinWetterUITests: XCTestCase {
    @MainActor
    func testStartansichtZeigtAppNamen() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["app-name"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["app-name"].label, "Mein Wetter")
    }
}
