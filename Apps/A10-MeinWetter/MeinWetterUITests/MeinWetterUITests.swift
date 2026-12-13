// Oberflächen-Tests für Mein Wetter (XCTest), Phasen P9 und P10.
// Die App startet mit „-Oberflaechentest“: erfundene Wetterdaten und Orte, kein Internet, kein Standort,
// leerer Speicher bei jedem Start.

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
    private func bereich(_ name: String, in app: XCUIApplication) {
        let knopf = app.buttons[name].firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "Bereich \(name) fehlt")
        knopf.tap()
    }

    /// Sucht „Muster“ und wählt den Treffer.
    @MainActor
    private func fuegeOrtHinzu(_ name: String, in app: XCUIApplication) {
        let feld = app.searchFields.firstMatch
        XCTAssertTrue(feld.waitForExistence(timeout: 5))
        feld.tap()
        feld.typeText("Muster")
        let treffer = app.buttons["treffer-\(name)"]
        XCTAssertTrue(treffer.waitForExistence(timeout: 5))
        treffer.tap()
    }

    @MainActor
    func testOhneOrtHinweisDannOrtHinzufuegenUndWetterSehen() throws {
        let app = starteApp()
        XCTAssertTrue(app.staticTexts["Noch kein Ort"].waitForExistence(timeout: 10))

        app.buttons["Ort hinzufügen"].firstMatch.tap()          // springt in den Bereich „Orte“
        app.buttons["ort-hinzufuegen-leer"].tap()
        fuegeOrtHinzu("Musterstadt", in: app)
        XCTAssertTrue(app.staticTexts["Musterstadt"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Wohnort"].exists)

        bereich("Wetter", in: app)
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["ort-name"].label, "Musterstadt")
        XCTAssertEqual(app.staticTexts["ort-temperatur"].label, "4°")
        XCTAssertTrue(app.staticTexts["stand"].label.hasPrefix("Stand: "))
        XCTAssertTrue(app.buttons["warnhinweis"].waitForExistence(timeout: 5) || app.otherElements["warnhinweis"].exists)
    }

    @MainActor
    func testWarnungenUndAlleDatenLoeschen() throws {
        let app = starteApp()
        bereich("Orte", in: app)
        app.buttons["ort-hinzufuegen"].firstMatch.tap()
        fuegeOrtHinzu("Musterdorf", in: app)
        XCTAssertTrue(app.staticTexts["Musterdorf"].waitForExistence(timeout: 5))

        bereich("Warnungen", in: app)
        XCTAssertTrue(app.staticTexts["Frost"].waitForExistence(timeout: 10))
        app.staticTexts["Frost"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Amtliche WARNUNG vor FROST"].waitForExistence(timeout: 5))

        bereich("Einstellungen", in: app)
        // Gemeinsamer Grundblock: Sicherung und Mitteilungen sind da, „Alle Daten löschen“ steht weiter unten.
        XCTAssertTrue(app.buttons["sicherung-erstellen"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.switches["mitteilungen-schalter"].exists)
        let loeschen = app.buttons["alle-daten-loeschen"]
        for _ in 0..<6 where !loeschen.isHittable { app.swipeUp() }
        loeschen.tap()
        let bestaetigen = app.buttons
            .matching(NSPredicate(format: "label == %@ AND identifier != %@", "Alle Daten löschen", "alle-daten-loeschen"))
            .firstMatch
        XCTAssertTrue(bestaetigen.waitForExistence(timeout: 5))
        bestaetigen.tap()
        XCTAssertTrue(app.staticTexts["Alle Daten wurden gelöscht."].waitForExistence(timeout: 5))

        bereich("Wetter", in: app)
        XCTAssertTrue(app.staticTexts["Noch kein Ort"].waitForExistence(timeout: 5))
    }
}
