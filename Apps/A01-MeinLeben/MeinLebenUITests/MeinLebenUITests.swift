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

    /// Wechselt den Bereich: iPhone über die Tab-Leiste, iPad und Mac über das Tastenkürzel (⌘1–⌘4).
    @MainActor
    private func bereich(_ name: String, in app: XCUIApplication) {
        let reihenfolge = ["Heute", "Planen", "Apps", "Einstellungen"]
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
        XCTAssertTrue(app.buttons["aufgabe-Hochbeet gießen"].firstMatch.exists)      // gemeldet von Mein Garten
        XCTAssertFalse(app.buttons["aufgabe-Hecke schneiden"].firstMatch.exists)     // erst in 5 Tagen fällig
        XCTAssertTrue(app.buttons["abhaken-Belege sortieren"].firstMatch.exists)     // eigene Aufgabe
        XCTAssertFalse(app.buttons["abhaken-Hochbeet gießen"].firstMatch.exists)     // abhaken nur in Mein Garten
        XCTAssertTrue(app.staticTexts["Nachrichten"].exists)
        bildschirmfoto("Aufgaben", von: app)
        for _ in 0..<3 where !app.buttons["app-A10"].exists { app.swipeUp() }
        XCTAssertTrue(app.buttons["app-A10"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["app-A03"].exists)   // nicht gebaute Apps nicht auf „Heute“
    }

    @MainActor
    func testAppsZeigtAlleSechzehnApps() throws {
        let app = starteApp()
        bereich("Apps", in: app)
        XCTAssertTrue(app.buttons["app-A01"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["app-A10"].isEnabled)
        XCTAssertTrue(app.buttons["app-A02"].isEnabled)
        XCTAssertFalse(app.buttons["app-A03"].isEnabled)
        app.swipeUp()
        XCTAssertTrue(app.buttons["app-A16"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testEinstellungenZeigenFreigabeUndVersion() throws {
        let app = starteApp()
        bereich("Einstellungen", in: app)
        XCTAssertTrue(app.switches["zeige-feiertage"].firstMatch.waitForExistence(timeout: 5))   // seit ML3
        let sicherung = app.buttons["sicherung-erstellen"]                                   // seit ML2
        for _ in 0..<3 where !sicherung.waitForExistence(timeout: 2) { app.swipeUp() }       // steht unter dem Kalender
        XCTAssertTrue(sicherung.exists)
        let freigaben = app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Freigaben'")).firstMatch
        for _ in 0..<3 where !freigaben.waitForExistence(timeout: 2) { app.swipeUp() }       // steht unter der Sicherung
        XCTAssertTrue(freigaben.exists)
        let loeschen = app.buttons["alle-daten-loeschen"]
        for _ in 0..<3 where !loeschen.exists { app.swipeUp() }
        XCTAssertTrue(app.switches["sperre-schalter"].exists)
        XCTAssertTrue(loeschen.exists)
        let ueber = app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Über die App'")).firstMatch
        for _ in 0..<3 where !ueber.waitForExistence(timeout: 2) { app.swipeUp() }   // auf kleinen Geräten weiter unten
        XCTAssertTrue(ueber.exists)
    }

    /// GD1: Ist die Sperre an, zeigt die App beim Start nur die Sperransicht.
    @MainActor
    func testStartetGesperrt() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-Oberflaechentest", "-Gesperrt"]
        app.launch()
        let entsperren = app.buttons["entsperren"].firstMatch
        XCTAssertTrue(entsperren.waitForExistence(timeout: 10))
        bildschirmfoto("Gesperrt", von: app)
        entsperren.tap()
        XCTAssertTrue(app.staticTexts["Zahnarzt"].waitForExistence(timeout: 10))
        XCTAssertTrue(entsperren.waitForNonExistence(timeout: 5))
        bereich("Apps", in: app)
        bildschirmfoto("AppsFarben", von: app)
    }

    /// Ganz oben stehen Wochentag, Datum, Kalenderwoche und Uhrzeit; digital oder analog wählt man in den Einstellungen.
    @MainActor
    func testDatumUndUhrDigitalUndAnalog() throws {
        let app = starteApp()
        func kopf(_ art: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: "datum-und-uhr-\(art)").firstMatch
        }
        XCTAssertTrue(kopf("digital").waitForExistence(timeout: 10))
        XCTAssertTrue(kopf("digital").label.contains("Kalenderwoche"))
        XCTAssertLessThan(kopf("digital").frame.maxY, app.otherElements["kachel-Wetter"].firstMatch.frame.minY)
        bildschirmfoto("Digital", von: app)
        bereich("Einstellungen", in: app)
        let analog = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Analog'")).firstMatch
        XCTAssertTrue(analog.waitForExistence(timeout: 5))
        analog.tap()
        bildschirmfoto("Wahl", von: app)
        bereich("Heute", in: app)
        XCTAssertTrue(kopf("analog").waitForExistence(timeout: 5))
        bildschirmfoto("Analog", von: app)
    }

    /// ML1: Profil wechseln, Karten aus- und einblenden, Nachrichten der Apps, Warnung bleibt sichtbar.
    @MainActor
    func testProfileUndKartenAnpassen() throws {
        let app = starteApp()
        func kachel(_ name: String) -> XCUIElement { app.otherElements["kachel-\(name)"].firstMatch }
        func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
        let menue = element("profil-menue")
        XCTAssertTrue(menue.waitForExistence(timeout: 10))
        XCTAssertFalse(kachel("Gießen und Frost").exists)
        bildschirmfoto("ML1-Alltag", von: app)

        menue.tap()
        let garten = app.buttons["Garten"].firstMatch
        XCTAssertTrue(garten.waitForExistence(timeout: 5))
        bildschirmfoto("ML1-Menue", von: app)
        garten.tap()
        XCTAssertTrue(kachel("Gießen und Frost").waitForExistence(timeout: 5))
        XCTAssertFalse(kachel("Termine").exists)
        bildschirmfoto("ML1-Garten", von: app)
        let nachricht = app.buttons["nachricht-Sturmböen – Musterstadt"].firstMatch
        for _ in 0..<3 where !nachricht.exists { app.swipeUp() }
        XCTAssertTrue(nachricht.exists)
        XCTAssertFalse(app.buttons["nachricht-Frost – Musterstadt"].firstMatch.exists)   // abgelaufen
        bildschirmfoto("ML1-Nachrichten", von: app)

        // Wetter und Nachrichten ausblenden: Die Warnung steht dann oben.
        menue.tap()
        let anpassen = app.buttons["Karten anpassen"].firstMatch
        XCTAssertTrue(anpassen.waitForExistence(timeout: 5))
        anpassen.tap()
        for id in ["karte-wetter", "karte-nachrichten"] {
            let schalter = app.switches[id].firstMatch
            XCTAssertTrue(schalter.waitForExistence(timeout: 5))
            let knopf = schalter.switches.firstMatch
            (knopf.exists ? knopf : schalter).tap()
            XCTAssertEqual(schalter.value as? String, "0")
        }
        bildschirmfoto("ML1-Anpassen", von: app)
        // „Tägliche Aufgaben“ am Griff über „Gießen und Frost“ ziehen.
        let aufgaben = app.switches["karte-aufgaben"].firstMatch, giessen = app.switches["karte-garten"].firstMatch
        XCTAssertLessThan(giessen.frame.minY, aufgaben.frame.minY)
        let griff = app.cells.containing(.switch, identifier: "karte-aufgaben").firstMatch
            .coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5))
        griff.press(forDuration: 0.6, thenDragTo: griff.withOffset(CGVector(dx: 0, dy: -110)))
        XCTAssertLessThan(aufgaben.frame.minY, giessen.frame.minY)
        element("karten-fertig").tap()
        XCTAssertTrue(nachricht.waitForNonExistence(timeout: 5))
        for _ in 0..<3 { app.swipeDown() }
        XCTAssertTrue(app.buttons["warnung-Sturmböen – Musterstadt"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("ML1-Warnung", von: app)
    }

    /// ML2: Aufgabe schnell eintragen, abhaken, zurücknehmen, aus einer Vorlage anlegen, Ansicht wechseln, löschen.
    @MainActor
    func testEigeneAufgaben() throws {
        let app = starteApp()
        func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
        bereich("Planen", in: app)
        XCTAssertTrue(element("eigene-Belege sortieren").waitForExistence(timeout: 10))
        XCTAssertTrue(element("aufgabe-Hochbeet gießen").exists)                       // aus Mein Garten, ohne Haken
        XCTAssertFalse(element("eigene-Fotoalbum anlegen").exists)                     // ohne Termin
        bildschirmfoto("ML2-Heute", von: app)

        let eingabe = element("schnelleingabe")
        eingabe.tap()
        eingabe.typeText("Oma anrufen\n")
        XCTAssertTrue(element("eigene-Oma anrufen").waitForExistence(timeout: 5))
        element("abhaken-Oma anrufen").tap()
        XCTAssertTrue(element("gerade-erledigt").waitForExistence(timeout: 5))
        XCTAssertFalse(element("eigene-Oma anrufen").exists)
        bildschirmfoto("ML2-Erledigt", von: app)
        element("rueckgaengig").tap()
        XCTAssertTrue(element("eigene-Oma anrufen").waitForExistence(timeout: 5))

        // Neue Aufgabe aus Vorlage
        element("aufgabe-anlegen").tap()
        XCTAssertTrue(element("aus-vorlage").waitForExistence(timeout: 5))
        element("aus-vorlage").tap()
        XCTAssertTrue(element("vorlage-Tagesplanung durchführen").waitForExistence(timeout: 5))
        bildschirmfoto("ML2-Vorlagen", von: app)
        element("vorlage-Tagesplanung durchführen").tap()
        XCTAssertTrue(element("aus-vorlage").waitForExistence(timeout: 5))
        element("wahl-wiederholung").tap()
        let monate = app.buttons["Alle … Monate"].firstMatch
        XCTAssertTrue(monate.waitForExistence(timeout: 5))
        monate.tap()
        XCTAssertTrue(element("abstand").waitForExistence(timeout: 5))
        bildschirmfoto("ML2-Formular", von: app)
        element("sichern").tap()
        XCTAssertTrue(element("eigene-Tagesplanung durchführen").waitForExistence(timeout: 5))

        // Einzelne Aufgabe: Schritt abhaken, als Vorlage sichern, löschen
        element("eigene-Belege sortieren").tap()
        let schritt = element("schritt-Spenden")
        XCTAssertTrue(schritt.waitForExistence(timeout: 5))
        schritt.tap()
        XCTAssertEqual(schritt.value as? String, "erledigt")
        bildschirmfoto("ML2-Aufgabe", von: app)
        for _ in 0..<3 where !element("aufgabe-loeschen").isHittable { app.swipeUp() }
        element("aufgabe-loeschen").tap()
        let loeschen = app.buttons["Löschen"].firstMatch
        XCTAssertTrue(loeschen.waitForExistence(timeout: 5))
        loeschen.tap()
        XCTAssertTrue(element("ansicht-menue").waitForExistence(timeout: 5))
        XCTAssertFalse(element("eigene-Belege sortieren").exists)

        // Ansicht „Alle offenen“
        element("ansicht-menue").tap()
        let alle = app.buttons["Alle offenen"].firstMatch
        XCTAssertTrue(alle.waitForExistence(timeout: 5))
        bildschirmfoto("ML2-Ansichten", von: app)
        alle.tap()
        XCTAssertTrue(element("eigene-Termin in der Werkstatt").waitForExistence(timeout: 5))
        for _ in 0..<3 where !element("aufgabe-Hecke schneiden").exists { app.swipeUp() }
        XCTAssertTrue(element("aufgabe-Hecke schneiden").exists)
        bildschirmfoto("ML2-Alle", von: app)

        // Abhaken auf „Heute“
        bereich("Heute", in: app)
        let haken = element("abhaken-Müll rausbringen")
        XCTAssertTrue(haken.waitForExistence(timeout: 5))
        for _ in 0..<3 where !haken.isHittable { app.swipeUp() }
        bildschirmfoto("ML2-Kachel", von: app)
        haken.tap()
        XCTAssertTrue(haken.waitForNonExistence(timeout: 5))
    }

    /// ML3: Monat, Woche, Tag und Liste; Termin eintragen; einen Termin einer Serie löschen; Schulferien wählen.
    @MainActor
    func testKalender() throws {
        let app = starteApp()
        func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
        func ansicht(_ name: String) {
            element("kalender-ansicht").tap()
            let knopf = app.buttons[name].firstMatch
            XCTAssertTrue(knopf.waitForExistence(timeout: 5))
            knopf.tap()
        }
        func suche(_ id: String) {
            for _ in 0..<5 where !element(id).waitForExistence(timeout: 1) || !element(id).isHittable { app.swipeUp() }
            XCTAssertTrue(element(id).exists, "\(id) fehlt")
        }
        XCTAssertTrue(app.staticTexts["Englischkurs"].waitForExistence(timeout: 10))     // eigener Termin auf „Heute“
        bereich("Planen", in: app)
        let kalender = app.segmentedControls.buttons["Kalender"].firstMatch
        XCTAssertTrue(kalender.waitForExistence(timeout: 10))
        kalender.tap()
        XCTAssertTrue(element("kalender-titel").waitForExistence(timeout: 5))
        bildschirmfoto("ML3-Monat", von: app)
        suche("eintrag-Zahnarzt")
        suche("eintrag-Englischkurs")
        bildschirmfoto("ML3-Monat-Tag", von: app)

        // Neuer Termin
        element("termin-anlegen").tap()
        let titel = app.textFields["feld-termintitel"].firstMatch
        XCTAssertTrue(titel.waitForExistence(timeout: 5))
        titel.tap()
        titel.typeText("Mustertermin")
        bildschirmfoto("ML3-Formular", von: app)
        element("sichern").tap()
        XCTAssertTrue(titel.waitForNonExistence(timeout: 5))

        for name in ["Woche", "Tag", "Liste"] {
            ansicht(name)
            sleep(1)
            bildschirmfoto("ML3-\(name)", von: app)
            try pruefeBarrierefreiheit("Kalender \(name)", in: app)
        }
        suche("eintrag-Mustertermin")

        // Serie: nur diesen Termin löschen. Der nächste in einer Woche bleibt.
        ansicht("Tag")
        XCTAssertTrue(element("eintrag-Englischkurs").waitForExistence(timeout: 5))
        for _ in 0..<5 where !element("eintrag-Englischkurs").isHittable { app.swipeUp() }
        element("eintrag-Englischkurs").tap()
        XCTAssertTrue(element("termin-loeschen").waitForExistence(timeout: 5))
        bildschirmfoto("ML3-Termin", von: app)
        element("termin-bearbeiten").tap()
        XCTAssertTrue(app.buttons["Diesen und alle folgenden"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["Die ganze Serie"].firstMatch.tap()
        XCTAssertTrue(element("sichern").waitForExistence(timeout: 5))
        app.buttons["Abbrechen"].firstMatch.tap()
        XCTAssertTrue(element("sichern").waitForNonExistence(timeout: 5))
        element("termin-loeschen").tap()
        let nurDieser = app.buttons["Nur diesen Termin"].firstMatch
        XCTAssertTrue(nurDieser.waitForExistence(timeout: 5))
        bildschirmfoto("ML3-Serie-Loeschen", von: app)
        nurDieser.tap()
        XCTAssertTrue(element("kalender-titel").waitForExistence(timeout: 5))
        XCTAssertTrue(element("eintrag-Englischkurs").waitForNonExistence(timeout: 5))
        for _ in 0..<7 { element("kalender-weiter").tap() }
        XCTAssertTrue(element("eintrag-Englischkurs").waitForExistence(timeout: 5))
        element("kalender-heute").tap()

        // Schulferien: höchstens drei Länder
        ansicht("Monat")
        element("kalender-ansicht").tap()
        app.buttons["Kalender anpassen"].firstMatch.tap()
        XCTAssertTrue(element("schulferien").waitForExistence(timeout: 5))
        bildschirmfoto("ML3-Anpassen", von: app)
        element("schulferien").tap()
        for land in ["BW", "BY", "BE"] {
            let schalter = app.switches["land-\(land)"].firstMatch
            XCTAssertTrue(schalter.waitForExistence(timeout: 5))
            let knopf = schalter.switches.firstMatch
            (knopf.exists ? knopf : schalter).tap()
            XCTAssertEqual(schalter.value as? String, "1")
        }
        XCTAssertFalse(app.switches["land-BB"].firstMatch.isEnabled)
        bildschirmfoto("ML3-Ferienwahl", von: app)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(element("kalender-fertig").waitForExistence(timeout: 5))
        element("kalender-fertig").tap()
        XCTAssertTrue(element("kalender-titel").waitForExistence(timeout: 5))
        sleep(1)
        bildschirmfoto("ML3-Monat-Ferien", von: app)
        try pruefeBarrierefreiheit("Kalender Monat", in: app)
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

        app.typeKey("3", modifierFlags: .command)                     // Apps
        XCTAssertTrue(app.buttons["app-A16"].waitForExistence(timeout: 5))
        bildschirmfoto("Apps", von: app)

        app.typeKey(",", modifierFlags: .command)                     // Einstellungen
        let loeschen = app.buttons["alle-daten-loeschen"]
        for _ in 0..<4 where !loeschen.waitForExistence(timeout: 2) { app.swipeUp() }   // steht weiter unten in der Liste
        XCTAssertTrue(loeschen.waitForExistence(timeout: 5))
        app.typeKey("1", modifierFlags: .command)
        XCTAssertTrue(wetter.waitForExistence(timeout: 5))
        app.typeKey("r", modifierFlags: .command)                     // Aktualisieren: Kacheln laden neu
        XCTAssertTrue(app.staticTexts["Zahnarzt"].waitForExistence(timeout: 5))
    }

    // MARK: Barrierefreiheit (Phase P13)

    /// Apples automatische Prüfung: fehlende Beschriftungen, zu kleine Tippflächen, Kontrast,
    /// abgeschnittener Text bei großer Schrift usw. Jeder Fund wird einzeln gemeldet.
    @MainActor
    private func pruefeBarrierefreiheit(_ ort: String, in app: XCUIApplication) throws {
        try app.performAccessibilityAudit { fund in
            let element = fund.element.map { "„\($0.label)“ [\($0.identifier)]" } ?? "–"
            let text = "Barrierefreiheit (\(ort)): \(fund.compactDescription) – \(element)"
            // Harte Fehler: fehlende Beschriftung, zu kleine Tippfläche, falsche Rolle usw.
            // Nur Hinweise (D083), weil die automatische Prüfung hier unzuverlässig ist: Kontrast misst auch Text
            // unter der durchscheinenden Tab- und Navigationsleiste und Apples eigene Systemfarben;
            // „abgeschnitten“ und „Dynamic Type“ melden Text am Bildschirmrand. Diese drei prüfen wir stattdessen
            // mit größter Schrift per Bildschirmfoto und messen die Farbkontraste rechnerisch (LifeDesign-Tests).
            #if os(iOS)
            let nurHinweis: XCUIAccessibilityAuditType = [.contrast, .textClipped, .dynamicType]
            #else
            let nurHinweis: XCUIAccessibilityAuditType = [.contrast]
            #endif
            if nurHinweis.contains(fund.auditType) {
                print("HINWEIS " + text)
            } else {
                XCTFail(text)
            }
            return true   // selbst behandelt, Prüfung läuft weiter
        }
    }

    @MainActor
    func testBarrierefreiheitAllerBereiche() throws {
        let app = starteApp()
        XCTAssertTrue(app.otherElements["kachel-Wetter"].firstMatch.waitForExistence(timeout: 10))
        try pruefeBarrierefreiheit("Heute", in: app)
        for name in ["Planen", "Apps", "Einstellungen"] {
            bereich(name, in: app)
            sleep(1)
            try pruefeBarrierefreiheit(name, in: app)
        }
    }

    // MARK: Startzeit (Phase P13)

    /// Misst die Startzeit (fünf Starts). Nur auf dem iPhone-Simulator, um das Prüfskript nicht zu verlängern.
    @MainActor
    func testStartzeit() throws {
        #if os(iOS)
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "Startzeit wird auf dem iPhone gemessen")
        #else
        throw XCTSkip("Startzeit wird auf dem iPhone gemessen")
        #endif
        let optionen = XCTMeasureOptions()
        optionen.iterationCount = 5
        measure(metrics: [XCTApplicationLaunchMetric()], options: optionen) {
            let app = XCUIApplication()
            app.launchArguments = ["-Oberflaechentest"]
            app.launch()
        }
    }
}
