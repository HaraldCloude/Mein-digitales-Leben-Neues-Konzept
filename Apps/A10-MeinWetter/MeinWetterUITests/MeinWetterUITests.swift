// Oberflächen-Tests für Mein Wetter (XCTest), Phasen P9 und P10.
// Die App startet mit „-Oberflaechentest“: erfundene Wetterdaten und Orte, kein Internet, kein Standort,
// leerer Speicher bei jedem Start.

import XCTest

final class MeinWetterUITests: XCTestCase {
    /// iPad quer: Seitenleiste und Inhalt stehen nebeneinander (hochkant liegt die Seitenleiste über dem Inhalt).
    override func setUp() async throws {
        #if os(iOS)
        await MainActor.run {
            if UIDevice.current.userInterfaceIdiom == .pad { XCUIDevice.shared.orientation = .landscapeLeft }
        }
        #endif
    }

    @MainActor
    private func starteApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-Oberflaechentest"]
        #if os(macOS)
        app.launchArguments += ["-ApplePersistenceIgnoreState", "YES"]   // Fenster nicht aus dem letzten Lauf wiederherstellen
        #endif
        app.launch()
        app.activate()   // Mac: Fenster nach vorn holen, damit Tastenkürzel und Klicks ankommen
        return app
    }

    /// Wechselt den Bereich: iPhone über die Tab-Leiste, iPad und Mac über das Tastenkürzel (⌘1–⌘4),
    /// weil die Seitenleiste je nach Drehung ein- oder ausgeblendet ist.
    @MainActor
    private func bereich(_ name: String, in app: XCUIApplication) {
        let reihenfolge = ["Wetter", "Orte", "Warnungen", "Einstellungen"]
        #if os(iOS)
        if UIDevice.current.userInterfaceIdiom == .phone {
            let knopf = app.buttons[name].firstMatch
            XCTAssertTrue(knopf.waitForExistence(timeout: 10), "Bereich \(name) fehlt")
            knopf.tap()
            return
        }
        #endif
        let nummer = (reihenfolge.firstIndex(of: name) ?? 0) + 1
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        app.typeKey(String(nummer), modifierFlags: .command)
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
        // iPad: Rückfrage als Sprechblase; iPhone und Mac: Dialog.
        let inSprechblase = app.popovers.buttons["Alle Daten löschen"].firstMatch
        let bestaetigen = inSprechblase.waitForExistence(timeout: 2) ? inSprechblase : app.buttons
            .matching(NSPredicate(format: "label == %@ AND identifier != %@", "Alle Daten löschen", "alle-daten-loeschen"))
            .firstMatch
        XCTAssertTrue(bestaetigen.waitForExistence(timeout: 5))
        bestaetigen.tap()
        let erledigt = app.staticTexts["Alle Daten wurden gelöscht."]
        if !erledigt.waitForExistence(timeout: 3) { app.swipeUp() }   // Hinweis steht unter dem Knopf, evtl. außerhalb
        XCTAssertTrue(erledigt.waitForExistence(timeout: 5))

        bereich("Wetter", in: app)
        XCTAssertTrue(app.staticTexts["Noch kein Ort"].waitForExistence(timeout: 5))
    }

    /// iPad mit Tastatur und Mac: Tastenkürzel (Phase P12). Auf dem iPhone übersprungen.
    @MainActor
    private func tastaturVorhanden() throws {
        #if os(iOS)
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Tastenkürzel nur auf iPad und Mac")
        #endif
    }

    @MainActor
    private func bildschirmfoto(_ name: String, von app: XCUIApplication) {
        let anhang = XCTAttachment(screenshot: app.screenshot())
        anhang.name = name
        anhang.lifetime = .keepAlways
        add(anhang)
    }

    @MainActor
    func testTastenkuerzelUndBreiteAnsicht() throws {
        try tastaturVorhanden()
        let app = XCUIApplication()
        app.launchArguments = ["-Oberflaechentest", "-Beispielorte"]
        #if os(macOS)
        app.launchArguments += ["-ApplePersistenceIgnoreState", "YES"]   // Fenster nicht aus dem letzten Lauf wiederherstellen
        #endif
        app.launch()
        app.activate()   // Mac: Fenster nach vorn holen, damit Tastenkürzel und Klicks ankommen
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
        bildschirmfoto("Wetter", von: app)

        app.typeKey("3", modifierFlags: .command)                     // Warnungen
        let frost = app.staticTexts["Frost"].firstMatch
        XCTAssertTrue(frost.waitForExistence(timeout: 10))
        frost.click()
        XCTAssertTrue(app.staticTexts["Amtliche WARNUNG vor FROST"].waitForExistence(timeout: 5))
        bildschirmfoto("Warnungen", von: app)

        app.typeKey(",", modifierFlags: .command)                     // Einstellungen
        XCTAssertTrue(app.buttons["sicherung-erstellen"].waitForExistence(timeout: 5))
        bildschirmfoto("Einstellungen", von: app)

        app.typeKey("1", modifierFlags: .command)                     // zurück zum Wetter
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 5))
        app.typeKey("r", modifierFlags: .command)                     // Aktualisieren
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
    }
}
