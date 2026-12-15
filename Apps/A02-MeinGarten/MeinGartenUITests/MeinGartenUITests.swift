// Oberflächen-Tests für Mein Garten (XCTest), Etappe MG1.
// Die App startet mit „-Oberflaechentest“: leerer Arbeitsspeicher; „-Beispielgarten“ legt erfundene Daten an.

import XCTest

final class MeinGartenUITests: XCTestCase {
    /// iPad quer: Seitenleiste und Inhalt stehen nebeneinander.
    override func setUp() async throws {
        continueAfterFailure = false
        #if os(iOS)
        await MainActor.run {
            if UIDevice.current.userInterfaceIdiom == .pad { XCUIDevice.shared.orientation = .landscapeLeft }
        }
        #endif
    }

    @MainActor
    private func starteApp(beispiel: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-Oberflaechentest"] + (beispiel ? ["-Beispielgarten"] : [])
        #if os(macOS)
        app.launchArguments += ["-ApplePersistenceIgnoreState", "YES"]
        #endif
        app.launch()
        app.activate()
        return app
    }

    /// Wechselt den Bereich: iPhone über die Tab-Leiste, iPad und Mac über das Tastenkürzel (⌘1–⌘4).
    @MainActor
    private func bereich(_ name: String, in app: XCUIApplication) {
        let reihenfolge = ["Arbeiten", "Beete", "Pflanzen", "Einstellungen"]
        #if os(iOS)
        if UIDevice.current.userInterfaceIdiom == .phone {
            let knopf = app.tabBars.buttons[name].firstMatch
            XCTAssertTrue(knopf.waitForExistence(timeout: 10), "Bereich \(name) fehlt")
            knopf.tap()
            return
        }
        #endif
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        app.typeKey(String((reihenfolge.firstIndex(of: name) ?? 0) + 1), modifierFlags: .command)
    }

    @MainActor
    private func tippe(_ kennung: String, in app: XCUIApplication) {
        let knopf = app.buttons[kennung].firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "\(kennung) fehlt")
        knopf.tap()
    }

    @MainActor
    private func schreibe(_ text: String, in feld: String, app: XCUIApplication) {
        let element = app.textFields[feld].firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: 10), "\(feld) fehlt")
        element.tap()
        element.typeText(text)
    }

    /// Text irgendwo auf der Seite; Beschriftung und Wert einer Zeile sind für VoiceOver zusammengefasst.
    @MainActor
    private func zeigt(_ text: String, in app: XCUIApplication) {
        let element = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text)).firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: 5), "„\(text)“ fehlt")
    }

    @MainActor
    private func bildschirmfoto(_ name: String, von app: XCUIApplication) {
        let anhang = XCTAttachment(screenshot: app.screenshot())
        anhang.name = name
        anhang.lifetime = .keepAlways
        add(anhang)
    }

    @MainActor
    func testBeetUndPflanzeAnlegenDannBeetLoeschen() throws {
        let app = starteApp()
        bereich("Beete", in: app)
        tippe("beet-anlegen-leer", in: app)
        XCTAssertTrue(app.buttons["sichern"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["sichern"].firstMatch.isEnabled)      // ohne Namen kein Sichern
        schreibe("Testbeet", in: "feld-name", app: app)
        schreibe("2,5", in: "feld-groesse", app: app)
        tippe("sichern", in: app)

        tippe("beet-Testbeet", in: app)
        zeigt("2,5 m²", in: app)
        tippe("pflanze-in-beet", in: app)
        schreibe("Gurke", in: "feld-name", app: app)
        tippe("sichern", in: app)
        XCTAssertTrue(app.buttons["pflanze-Gurke"].firstMatch.waitForExistence(timeout: 5))

        tippe("beet-loeschen", in: app)
        tippe("Löschen", in: app)
        XCTAssertTrue(app.staticTexts["Noch kein Beet"].waitForExistence(timeout: 5))

        bereich("Pflanzen", in: app)                                     // die Pflanze bleibt
        tippe("pflanze-Gurke", in: app)
        zeigt("ohne Beet", in: app)
        XCTAssertTrue(app.buttons["bearbeiten"].firstMatch.exists)       // Detailseite der Pflanze
    }

    @MainActor
    func testPflanzeSuchenUndBearbeiten() throws {
        let app = starteApp(beispiel: true)
        bereich("Beete", in: app)
        XCTAssertTrue(app.buttons["beet-Hochbeet Süd"].firstMatch.waitForExistence(timeout: 10))
        bildschirmfoto("Beete", von: app)
        bereich("Pflanzen", in: app)
        XCTAssertTrue(app.buttons["pflanze-Tomate"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Pflanzen", von: app)
        let suche = app.searchFields.firstMatch
        if !suche.exists { app.swipeDown() }
        XCTAssertTrue(suche.waitForExistence(timeout: 5))
        suche.tap()
        suche.typeText("bosk")
        XCTAssertTrue(app.buttons["pflanze-Apfelbaum"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["pflanze-Tomate"].firstMatch.exists)
        tippe("pflanze-Apfelbaum", in: app)
        tippe("bearbeiten", in: app)
        bildschirmfoto("Bearbeiten", von: app)
        schreibe(" rot", in: "feld-sorte", app: app)
        tippe("sichern", in: app)
        zeigt("rot", in: app)
    }

    @MainActor
    func testArbeitEintragenAbhakenRueckgaengig() throws {
        let app = starteApp()
        tippe("arbeit-anlegen-leer", in: app)
        schreibe("Zaun streichen", in: "feld-titel", app: app)
        bildschirmfoto("NeueArbeit", von: app)
        tippe("sichern", in: app)
        tippe("abhaken-Zaun streichen", in: app)
        XCTAssertTrue(app.staticTexts["Alles erledigt"].waitForExistence(timeout: 5))
        tippe("rueckgaengig", in: app)
        XCTAssertTrue(app.buttons["arbeit-Zaun streichen"].firstMatch.waitForExistence(timeout: 5))
        tippe("abhaken-Zaun streichen", in: app)
        tippe("verlauf", in: app)
        zeigt("Zaun streichen", in: app)
    }

    @MainActor
    func testWiederholteArbeitBekommtNaechstenTermin() throws {
        let app = starteApp(beispiel: true)
        XCTAssertTrue(app.buttons["abhaken-Hochbeet gießen"].firstMatch.waitForExistence(timeout: 10))
        bildschirmfoto("Arbeiten", von: app)
        tippe("abhaken-Hochbeet gießen", in: app)
        XCTAssertTrue(app.buttons["rueckgaengig"].firstMatch.waitForExistence(timeout: 5))
        tippe("arbeit-Hochbeet gießen", in: app)                        // bleibt in der Liste, jetzt in 3 Tagen
        zeigt("alle 3 Tage", in: app)
        let heuteFaellig = app.staticTexts.matching(NSPredicate(
            format: "label == 'Heute' OR (label BEGINSWITH 'Fällig' AND (label CONTAINS 'Heute' OR value CONTAINS 'Heute'))")).firstMatch
        XCTAssertFalse(heuteFaellig.exists)
        bildschirmfoto("Arbeit", von: app)
        tippe("letztes-rueckgaengig", in: app)
        XCTAssertTrue(heuteFaellig.waitForExistence(timeout: 5))
    }

    @MainActor
    func testGartenwetterUndFrost() throws {
        let app = starteApp(beispiel: true)
        zeigt("Heute gießen: etwa 10 l/m²", in: app)
        zeigt("Frostempfindlich: Tomate", in: app)
        bereich("Pflanzen", in: app)
        XCTAssertTrue(app.buttons["pflanze-Tomate"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("PflanzenFrost", von: app)
    }

    @MainActor
    func testEinstellungenUndAllesLoeschen() throws {
        let app = starteApp(beispiel: true)
        XCTAssertTrue(app.buttons["arbeit-Hochbeet gießen"].firstMatch.waitForExistence(timeout: 10))
        bereich("Einstellungen", in: app)
        XCTAssertTrue(app.buttons["sicherung-erstellen"].firstMatch.waitForExistence(timeout: 5))
        let loeschen = app.buttons["alle-daten-loeschen"].firstMatch
        if !loeschen.exists || !loeschen.isHittable { app.swipeUp() }
        loeschen.tap()
        let bestaetigen = app.buttons.matching(NSPredicate(format: "label == 'Alle Daten löschen' AND identifier != 'alle-daten-loeschen'")).firstMatch
        XCTAssertTrue(bestaetigen.waitForExistence(timeout: 5))
        bestaetigen.tap()
        bereich("Beete", in: app)
        XCTAssertTrue(app.staticTexts["Noch kein Beet"].waitForExistence(timeout: 5))
    }

    /// Apples automatische Prüfung; Kontrast, abgeschnittener Text und Dynamic Type sind nur Hinweise (D083).
    @MainActor
    func testBarrierefreiheitAllerBereiche() throws {
        continueAfterFailure = true
        let app = starteApp(beispiel: true)
        XCTAssertTrue(app.buttons["arbeit-Hochbeet gießen"].firstMatch.waitForExistence(timeout: 10))
        for name in ["Arbeiten", "Beete", "Pflanzen", "Einstellungen"] {
            bereich(name, in: app)
            sleep(1)
            try app.performAccessibilityAudit { fund in
                let element = fund.element.map { "„\($0.label)“ [\($0.identifier)]" } ?? "–"
                let text = "Barrierefreiheit (\(name)): \(fund.compactDescription) – \(element)"
                #if os(iOS)
                let nurHinweis: XCUIAccessibilityAuditType = [.contrast, .textClipped, .dynamicType]
                #else
                let nurHinweis: XCUIAccessibilityAuditType = [.contrast]
                #endif
                if nurHinweis.contains(fund.auditType) { print("HINWEIS " + text) } else { XCTFail(text) }
                return true
            }
        }
    }
}
