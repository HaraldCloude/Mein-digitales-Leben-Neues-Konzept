// Oberflächen-Tests für Mein Leben (XCTest), Phasen P9 und P10.
// Die App startet mit „-Oberflaechentest“: erfundene Termine statt Apple Kalender.

import XCTest

final class MeinLebenUITests: XCTestCase {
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

    /// Wechselt den Bereich: iPhone über die Tab-Leiste, iPad und Mac über das Tastenkürzel (⌘1–⌘3).
    @MainActor
    private func bereich(_ name: String, in app: XCUIApplication) {
        let reihenfolge = ["Heute", "Apps", "Einstellungen"]
        #if os(iOS)
        if UIDevice.current.userInterfaceIdiom == .phone {
            let knopf = app.buttons[name].firstMatch
            XCTAssertTrue(knopf.waitForExistence(timeout: 10), "Bereich \(name) fehlt")
            knopf.tap()
            return
        }
        #endif
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        app.typeKey(String((reihenfolge.firstIndex(of: name) ?? 0) + 1), modifierFlags: .command)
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
        bereich("Apps", in: app)
        XCTAssertTrue(app.buttons["app-A01"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["app-A10"].isEnabled)
        XCTAssertFalse(app.buttons["app-A02"].isEnabled)
        app.swipeUp()
        XCTAssertTrue(app.buttons["app-A16"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testEinstellungenZeigenFreigabeUndVersion() throws {
        let app = starteApp()
        bereich("Einstellungen", in: app)
        XCTAssertTrue(app.staticTexts["Freigaben"].waitForExistence(timeout: 5) || app.staticTexts["FREIGABEN"].exists)
        XCTAssertTrue(app.staticTexts["Über die App"].exists || app.staticTexts["ÜBER DIE APP"].exists)
        XCTAssertTrue(app.buttons["alle-daten-loeschen"].exists)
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
    func testTastenkuerzelUndZweiSpalten() throws {
        try tastaturVorhanden()
        let app = starteApp()
        let wetter = app.otherElements["kachel-Wetter"].firstMatch
        let termine = app.otherElements["kachel-Termine"].firstMatch
        XCTAssertTrue(wetter.waitForExistence(timeout: 10))
        // Zwei Spalten: Wetter und Termine stehen nebeneinander.
        XCTAssertEqual(wetter.frame.minY, termine.frame.minY, accuracy: 2)
        XCTAssertLessThan(wetter.frame.maxX, termine.frame.minX)
        bildschirmfoto("Heute", von: app)

        app.typeKey("2", modifierFlags: .command)                     // Apps
        XCTAssertTrue(app.buttons["app-A16"].waitForExistence(timeout: 5))
        bildschirmfoto("Apps", von: app)

        app.typeKey(",", modifierFlags: .command)                     // Einstellungen
        let loeschen = app.buttons["alle-daten-loeschen"]
        if !loeschen.waitForExistence(timeout: 5) { app.swipeUp() }   // steht weiter unten in der Liste
        XCTAssertTrue(loeschen.waitForExistence(timeout: 5))
        app.typeKey("1", modifierFlags: .command)
        XCTAssertTrue(wetter.waitForExistence(timeout: 5))
        app.typeKey("r", modifierFlags: .command)                     // Aktualisieren: Kacheln laden neu
        XCTAssertTrue(app.staticTexts["Zahnarzt"].waitForExistence(timeout: 5))
    }
}
