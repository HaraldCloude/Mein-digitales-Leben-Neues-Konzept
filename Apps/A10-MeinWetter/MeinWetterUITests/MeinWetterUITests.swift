// Oberflächen-Tests für Mein Wetter (XCTest), Phase P9.
// Die App startet mit „-Oberflaechentest“: erfundene Wetterdaten, kein Internet.

import XCTest

final class MeinWetterUITests: XCTestCase {
    @MainActor
    private func starteApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-Oberflaechentest"]
        app.launch()
        return app
    }

    @MainActor
    func testWetterZeigtOrtTemperaturUndStand() throws {
        let app = starteApp()
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["ort-name"].label, "Berlin")
        XCTAssertEqual(app.staticTexts["ort-temperatur"].label, "4°")
        XCTAssertTrue(app.staticTexts["stand"].label.hasPrefix("Stand: "))
        XCTAssertTrue(app.staticTexts["7 Tage"].exists || app.staticTexts["7 TAGE"].exists)
    }

    @MainActor
    func testBereicheSindErreichbar() throws {
        let app = starteApp()
        for bereich in ["Orte", "Warnungen", "Einstellungen"] {
            let knopf = app.buttons[bereich].firstMatch
            XCTAssertTrue(knopf.waitForExistence(timeout: 10), "Bereich \(bereich) fehlt")
            knopf.tap()
            XCTAssertTrue(app.staticTexts["Dieser Bereich folgt in P10."].waitForExistence(timeout: 5))
        }
        app.buttons["Wetter"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 5))
    }
}
