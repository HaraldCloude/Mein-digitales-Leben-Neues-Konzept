// Oberflächen-Tests für Mein Leben (XCTest), Phasen P9 und P10.
// Die App startet mit „-Oberflaechentest“: erfundene Termine statt Apple Kalender.

import XCTest

final class MeinLebenUITests: XCTestCase {
    @MainActor
    private func starteApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-Oberflaechentest"]
        app.launch()
        return app
    }

    @MainActor
    func testHeuteZeigtKachelnUndMeinWetter() throws {
        let app = starteApp()
        XCTAssertTrue(app.staticTexts["Wetter"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Mein Wetter öffnen"].exists)
        XCTAssertTrue(app.staticTexts["Zahnarzt"].exists)               // Termin aus dem Beispielkalender
        XCTAssertTrue(app.staticTexts["Geburtstag Musterfrau"].exists)
        XCTAssertTrue(app.staticTexts["Tägliche Aufgaben"].exists)
        XCTAssertTrue(app.staticTexts["Nachrichten"].exists)
        app.swipeUp()
        XCTAssertTrue(app.buttons["app-A10"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["app-A02"].exists)   // nicht gebaute Apps nicht auf „Heute“
    }

    @MainActor
    func testAppsZeigtAlleSechzehnApps() throws {
        let app = starteApp()
        let apps = app.buttons["Apps"].firstMatch
        XCTAssertTrue(apps.waitForExistence(timeout: 10))
        apps.tap()
        XCTAssertTrue(app.buttons["app-A01"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["app-A10"].isEnabled)
        XCTAssertFalse(app.buttons["app-A02"].isEnabled)
        app.swipeUp()
        XCTAssertTrue(app.buttons["app-A16"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testEinstellungenZeigenFreigabeUndVersion() throws {
        let app = starteApp()
        let knopf = app.buttons["Einstellungen"].firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10))
        knopf.tap()
        XCTAssertTrue(app.staticTexts["Freigaben"].waitForExistence(timeout: 5) || app.staticTexts["FREIGABEN"].exists)
        XCTAssertTrue(app.staticTexts["Über die App"].exists || app.staticTexts["ÜBER DIE APP"].exists)
        XCTAssertTrue(app.buttons["alle-daten-loeschen"].exists)
    }
}
