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
    private func starteApp(beispielorte: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-Oberflaechentest"] + (beispielorte ? ["-Beispielorte"] : [])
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
        // Seit W3/W4 stehen eigene Abschnitte (Sport, Quellen, Export) vor dem Grundblock.
        XCTAssertTrue(app.buttons["einstellung-sport"].waitForExistence(timeout: 5))
        let sicherung = app.buttons["sicherung-erstellen"]
        for _ in 0..<8 where !sicherung.exists { app.swipeUp() }
        XCTAssertTrue(sicherung.exists)
        let schalter = app.switches["mitteilungen-schalter"]
        for _ in 0..<8 where !schalter.exists { app.swipeUp() }   // seit W3/W4 stehen weitere Abschnitte davor
        XCTAssertTrue(schalter.exists)
        let wichtiges = app.switches["ruhezeit-wichtiges"]       // GD1
        for _ in 0..<4 where !wichtiges.exists { app.swipeUp() }
        XCTAssertTrue(wichtiges.exists)
        bildschirmfoto("Ruhezeit", von: app)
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

        // Einstellungen. Ein Tastendruck geht im Simulator gelegentlich verloren: dann einmal wiederholen.
        app.typeKey(",", modifierFlags: .command)
        if !app.buttons["einstellung-sport"].waitForExistence(timeout: 5) { app.typeKey(",", modifierFlags: .command) }
        XCTAssertTrue(app.buttons["einstellung-sport"].waitForExistence(timeout: 5))
        bildschirmfoto("Einstellungen", von: app)

        app.typeKey("1", modifierFlags: .command)                     // zurück zum Wetter
        if !app.staticTexts["ort-name"].waitForExistence(timeout: 5) { app.typeKey("1", modifierFlags: .command) }
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 5))
        app.typeKey("r", modifierFlags: .command)                     // Aktualisieren
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
    }

    // MARK: Barrierefreiheit (Phase P13)

    /// Apples automatische Prüfung: fehlende Beschriftungen, zu kleine Tippflächen, Kontrast,
    /// abgeschnittener Text bei großer Schrift usw. Jeder Fund wird einzeln gemeldet.
    @MainActor
    private func pruefeBarrierefreiheit(_ ort: String, in app: XCUIApplication) throws {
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
        // Die harten Punkte zuerst und für sich: Die Schriftprüfungen stellen die Schriftgröße um, dabei springt
        // eine lange Liste, und Apple vergleicht danach Text und Bild an verschiedenen Stellen.
        for arten in [XCUIAccessibilityAuditType.all.subtracting(nurHinweis), nurHinweis] {
            try app.performAccessibilityAudit(for: arten) { fund in
                let element = fund.element.map { "„\($0.label)“ [\($0.identifier)]" } ?? "–"
                let text = "Barrierefreiheit (\(ort)): \(fund.compactDescription) – \(element)"
                if nurHinweis.contains(fund.auditType) {
                    print("HINWEIS " + text)
                } else {
                    XCTFail(text)
                }
                return true   // selbst behandelt, Prüfung läuft weiter
            }
        }
    }

    @MainActor
    func testBarrierefreiheitAllerBereiche() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-Oberflaechentest", "-Beispielorte"]
        app.launch()
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
        try pruefeBarrierefreiheit("Wetter", in: app)
        for name in ["Orte", "Warnungen", "Einstellungen"] {
            bereich(name, in: app)
            sleep(1)
            try pruefeBarrierefreiheit(name, in: app)
        }
    }

    // MARK: Kacheln (Mein Wetter 2.0, Etappe W1)

    /// Scrollt die Wetterseite, bis das Element sichtbar ist.
    /// iPad und Mac zeigen Seitenleiste und zwei Listen nebeneinander; gescrollt wird die Liste mit den Kacheln.
    @MainActor
    private func scrolleBis(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        // Auch das Blättern zwischen den Orten ist eine Sammlung; sie enthält die Liste. Deshalb die schmalste nehmen.
        let kandidaten = app.collectionViews
            .containing(NSPredicate(format: "identifier BEGINSWITH 'kachel-' OR identifier == 'ort-name'"))
        // Erst nach unten suchen, dann wieder nach oben.
        for schritt in 0..<24 {
            if element.exists && element.isHittable { return true }
            let liste = kandidaten.allElementsBoundByIndex.min { $0.frame.width < $1.frame.width } ?? app.collectionViews.firstMatch
            if schritt < 10 { liste.swipeUp() } else { liste.swipeDown() }
        }
        return element.exists
    }

    @MainActor
    private func bild(_ name: String, in app: XCUIApplication) {
        let anhang = XCTAttachment(screenshot: app.screenshot())
        anhang.name = name
        anhang.lifetime = .keepAlways
        add(anhang)
    }

    /// Etappe W6: Reisewetter mit Ziel und Zeitraum.
    @MainActor
    func testReisewetter() throws {
        let app = starteApp(beispielorte: true)
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
        bereich("Orte", in: app)
        let reise = app.buttons["reise-oeffnen"].firstMatch
        XCTAssertTrue(reise.waitForExistence(timeout: 5), "Knopf Reisewetter fehlt")
        reise.tap()
        let ziel = app.buttons["reise-ziel"].firstMatch
        XCTAssertTrue(ziel.waitForExistence(timeout: 5))
        ziel.tap()
        let suche = app.searchFields.firstMatch
        XCTAssertTrue(suche.waitForExistence(timeout: 5))
        suche.tap()
        suche.typeText("Muster")
        let treffer = app.buttons["treffer-Musterdorf"].firstMatch
        XCTAssertTrue(treffer.waitForExistence(timeout: 5))
        treffer.tap()
        XCTAssertTrue(app.descendants(matching: .any)["reisetag"].firstMatch.waitForExistence(timeout: 10), "Reisetage fehlen")
        bild("W6-Reisewetter", in: app)

        // Routenwetter: Start und Ziel wählen, Fahrrad, rechnen.
        app.segmentedControls["reise-art"].buttons["Route"].tap()
        for (knopf, name) in [("route-start", "Musterstadt"), ("route-ziel", "Musterdorf")] {
            let wahl = app.buttons[knopf].firstMatch
            XCTAssertTrue(wahl.waitForExistence(timeout: 5))
            wahl.tap()
            let feld = app.searchFields.firstMatch
            XCTAssertTrue(feld.waitForExistence(timeout: 5))
            feld.tap()
            feld.typeText("Muster")
            let eintrag = app.buttons["treffer-\(name)"].firstMatch
            XCTAssertTrue(eintrag.waitForExistence(timeout: 5))
            eintrag.tap()
        }
        app.buttons["route-rechnen"].firstMatch.tap()
        let hinweis = app.descendants(matching: .any)["route-hinweis"].firstMatch
        for _ in 0..<4 where !hinweis.waitForExistence(timeout: 4) { app.swipeUp() }
        XCTAssertTrue(hinweis.exists, "Hinweise zur Route fehlen")
        sleep(2)
        bild("W6-Routenwetter", in: app)
        let halt = app.descendants(matching: .any)["route-halt"].firstMatch
        for _ in 0..<6 where !(halt.exists && halt.isHittable) { app.swipeUp() }
        XCTAssertTrue(halt.exists, "Wetter entlang der Route fehlt")
        bild("W6-Routenwetter-Halte", in: app)
        app.buttons["reise-fertig"].firstMatch.tap()
    }

    /// Etappe W5: Radar-Kachel, Karte mit Abspielen.
    @MainActor
    func testRegenradar() throws {
        let app = starteApp(beispielorte: true)
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
        XCTAssertTrue(scrolleBis(app.descendants(matching: .any)["radar-zusammenfassung"].firstMatch, in: app), "Radar-Kachel fehlt")
        bild("W5-Radar-Kachel", in: app)
        let oeffnen = app.buttons["radar-oeffnen"].firstMatch
        XCTAssertTrue(scrolleBis(oeffnen, in: app), "Knopf zur Karte fehlt")
        oeffnen.tap()
        XCTAssertTrue(app.descendants(matching: .any)["radar-karte"].firstMatch.waitForExistence(timeout: 10), "Karte fehlt")
        XCTAssertTrue(app.descendants(matching: .any)["radar-zeit"].firstMatch.waitForExistence(timeout: 10), "Zeitleiste fehlt")
        sleep(3)
        bild("W5-Radar-Karte", in: app)
        app.buttons["radar-abspielen"].firstMatch.tap()
        sleep(2)
        app.buttons["radar-abspielen"].firstMatch.tap()
        bild("W5-Radar-Abgespielt", in: app)
        app.buttons["karte-fertig"].firstMatch.tap()
    }

    /// Etappe W4: Archiv-Kachel, Archiv-Ansicht mit Monat und Jahr, Export in den Einstellungen.
    @MainActor
    func testArchivUndExport() throws {
        let app = starteApp(beispielorte: true)
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
        let oeffnen = app.buttons["archiv-oeffnen"].firstMatch
        XCTAssertTrue(scrolleBis(oeffnen, in: app), "Archiv-Kachel fehlt")
        XCTAssertTrue(app.descendants(matching: .any)["archiv-vergleich"].firstMatch.waitForExistence(timeout: 20),
                      "Vergleich mit dem Vorjahr fehlt")
        bild("W4-Archiv-Kachel", in: app)
        oeffnen.tap()
        XCTAssertTrue(app.descendants(matching: .any)["archiv-diagramm"].firstMatch.waitForExistence(timeout: 5), "Diagramm fehlt")
        bild("W4-Archiv-Monat", in: app)
        app.segmentedControls["archiv-zeitraum"].buttons["Jahr"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["archiv-diagramm"].firstMatch.waitForExistence(timeout: 5))
        bild("W4-Archiv-Jahr", in: app)
        app.buttons["Früher"].firstMatch.tap()
        bild("W4-Archiv-Vorjahr", in: app)
        app.buttons["archiv-fertig"].firstMatch.tap()

        bereich("Einstellungen", in: app)
        let export = app.descendants(matching: .any)["export-archiv"].firstMatch
        let orteExport = app.descendants(matching: .any)["export-orte"].firstMatch
        for _ in 0..<8 where !(orteExport.exists && orteExport.isHittable) { app.swipeUp() }
        XCTAssertTrue(export.exists, "Export fehlt")
        XCTAssertTrue(orteExport.exists)
        bild("W4-Export", in: app)
    }

    /// Etappe W3: Garten- und Sportkachel, Sport-Grenzwerte, eigene Schwelle bis zur Anzeige unter „Warnungen“.
    @MainActor
    func testGartenSportUndSchwellen() throws {
        let app = starteApp(beispielorte: true)
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
        XCTAssertTrue(scrolleBis(app.descendants(matching: .any)["kachel-garten"].firstMatch, in: app), "Garten fehlt")
        XCTAssertTrue(app.descendants(matching: .any)["garten-giessen"].firstMatch.waitForExistence(timeout: 5), "Gießempfehlung fehlt")
        XCTAssertTrue(scrolleBis(app.descendants(matching: .any)["garten-frost"].firstMatch, in: app), "Frostzeile fehlt")
        bild("W3-Garten", in: app)
        XCTAssertTrue(scrolleBis(app.descendants(matching: .any)["kachel-sport"].firstMatch, in: app), "Sport fehlt")
        bild("W3-Sport", in: app)

        bereich("Einstellungen", in: app)
        let sport = app.descendants(matching: .any)["einstellung-sport"].firstMatch
        for _ in 0..<6 where !(sport.exists && sport.isHittable) { app.swipeUp() }
        sport.tap()
        XCTAssertTrue(app.staticTexts["Wind bis 25 km/h"].firstMatch.waitForExistence(timeout: 5), "Grenzwerte fehlen")
        bild("W3-Sport-Grenzwerte", in: app)
        app.navigationBars["Sportwetter"].buttons.firstMatch.tap()   // zurück

        let schwellen = app.descendants(matching: .any)["einstellung-schwellen"].firstMatch
        for _ in 0..<6 where !(schwellen.exists && schwellen.isHittable) { app.swipeUp() }
        schwellen.tap()
        app.buttons["schwelle-hinzufuegen"].firstMatch.tap()
        let wert = app.steppers["schwelle-wert"].firstMatch
        XCTAssertTrue(wert.waitForExistence(timeout: 5))
        // Frost unter −2° auf unter 1° stellen: Die Beispieldaten haben nachts 0°.
        for _ in 0..<3 { wert.buttons.element(boundBy: 1).tap() }
        bild("W3-Schwelle-neu", in: app)
        app.buttons["schwelle-sichern"].firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["schwelle-zeile"].firstMatch.waitForExistence(timeout: 5))
        bild("W3-Schwellen", in: app)

        bereich("Warnungen", in: app)
        XCTAssertTrue(app.descendants(matching: .any)["schwelle-treffer"].firstMatch.waitForExistence(timeout: 10),
                      "Erreichte Schwelle fehlt unter Warnungen")
        XCTAssertTrue(app.staticTexts["Eigene Schwelle aus der Vorhersage, keine amtliche Warnung."].firstMatch.exists)
        bild("W3-Warnungen", in: app)
    }

    /// Neue Kacheln sind da; „Wind“ lässt sich ausblenden und kommt mit „Standard wiederherstellen“ zurück.
    @MainActor
    func testKachelnAnzeigenUndAnpassen() throws {
        let app = starteApp(beispielorte: true)
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
        bild("W1-Kopf", in: app)
        for kachel in ["kachel-naechsteStunde", "kachel-garten", "kachel-sport", "kachel-verlauf", "kachel-wind", "kachel-luft", "kachel-sonne",
                       "kachel-himmel"] {
            XCTAssertTrue(scrolleBis(app.descendants(matching: .any)[kachel].firstMatch, in: app), "\(kachel) fehlt")
            bild("W1-\(kachel)", in: app)
        }

        // Pollenflug (Etappe W2): Musterstadt liegt erfunden in Hessen, dort ist einmal die Teilregion zu wählen.
        let region = app.buttons["pollenregion-92"].firstMatch
        XCTAssertTrue(scrolleBis(region, in: app), "Auswahl der Pollenregion fehlt")
        region.tap()
        _ = app.staticTexts["Hasel"].firstMatch.waitForExistence(timeout: 5)
        XCTAssertTrue(scrolleBis(app.staticTexts["Hasel"].firstMatch, in: app), "Pollenwerte fehlen")
        bild("W2-Pollen", in: app)
        XCTAssertTrue(scrolleBis(app.descendants(matching: .any)["kachel-luftqualitaet"].firstMatch, in: app), "Luftqualität fehlt")
        bild("W2-Luftqualitaet", in: app)
        XCTAssertFalse(app.descendants(matching: .any)["kachel-polarlicht"].firstMatch.exists, "Polarlicht nur im Norden")
        // Modellvergleich (Etappe W5).
        XCTAssertTrue(scrolleBis(app.descendants(matching: .any)["kachel-modelle"].firstMatch, in: app), "Modellvergleich fehlt")
        XCTAssertTrue(app.descendants(matching: .any)["modelle-diagramm"].firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any)["modelle-einigkeit"].firstMatch.exists)
        bild("W5-Modelle", in: app)
        app.segmentedControls["modelle-auswahl"].buttons["Regen"].tap()
        bild("W5-Modelle-Regen", in: app)

        app.buttons["kacheln-anpassen"].firstMatch.tap()
        let schalter = app.switches["schalter-wind"].firstMatch
        XCTAssertTrue(schalter.waitForExistence(timeout: 5))
        bild("W1-Anpassen", in: app)
        // Den Schalter selbst treffen (rechts in der Zeile, vor dem Griff zum Verschieben), nicht den Text.
        let innen = schalter.switches.firstMatch
        if innen.exists { innen.tap() } else { schalter.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).tap() }
        if (schalter.value as? String) != "0" { schalter.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.5)).tap() }
        XCTAssertEqual(schalter.value as? String, "0", "Schalter Wind sollte aus sein")
        app.buttons["kacheln-fertig"].firstMatch.tap()

        XCTAssertTrue(scrolleBis(app.descendants(matching: .any)["kachel-sonne"].firstMatch, in: app))
        XCTAssertFalse(app.descendants(matching: .any)["kachel-wind"].firstMatch.exists, "Wind sollte ausgeblendet sein")

        app.buttons["kacheln-anpassen"].firstMatch.tap()
        let standard = app.buttons["kacheln-standard"].firstMatch
        XCTAssertTrue(app.buttons["kacheln-fertig"].waitForExistence(timeout: 5))
        for _ in 0..<4 where !(standard.exists && standard.isHittable) { app.swipeUp() }
        standard.tap()
        app.buttons["kacheln-fertig"].firstMatch.tap()
        XCTAssertTrue(scrolleBis(app.descendants(matching: .any)["kachel-wind"].firstMatch, in: app))
    }

    // MARK: KI-Assistent (Etappe W8)

    /// Schlüssel eingeben → Frage → Vorschau → Senden → Antwort und Warnung bei 50 %. Kein Internet, erfundene Antwort.
    /// Polarlicht (Etappe W13): nur bei Orten nördlich des 60. Breitengrads.
    @MainActor
    func testPolarlichtNurImNorden() throws {
        let app = starteApp()
        bereich("Orte", in: app)
        app.buttons["ort-hinzufuegen-leer"].tap()
        fuegeOrtHinzu("Musternord", in: app)
        XCTAssertTrue(app.staticTexts["Musternord"].waitForExistence(timeout: 5))
        bereich("Wetter", in: app)
        XCTAssertTrue(app.staticTexts["ort-name"].waitForExistence(timeout: 10))
        // In Schritten, weil die Kachel weit unten steht.
        for davor in ["kachel-wind", "kachel-himmel"] { _ = scrolleBis(app.descendants(matching: .any)[davor].firstMatch, in: app) }
        let kachel = app.descendants(matching: .any)["kachel-polarlicht"].firstMatch
        XCTAssertTrue(scrolleBis(kachel, in: app), "Polarlicht fehlt")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Heute Nacht'")).firstMatch.exists)
        // Die ganze Kachel ins Bild holen: erst den Schwung vom Wischen abwarten, dann genau um das Fehlende ziehen und
        // festhalten. Sonst rollt die Liste an der Kachel vorbei und geprüft wird eine andere.
        let ziel = app.frame.height * 0.3
        for _ in 0..<4 {
            sleep(2)
            let weg = kachel.frame.minY - ziel
            if abs(weg) < 60 { break }
            let zug = max(-300, min(300, weg))
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -zug)), withVelocity: .slow, thenHoldForDuration: 0.5)
        }
        XCTAssertEqual(kachel.frame.minY, ziel, accuracy: 100, "Polarlicht ist nicht im Bild")
        bild("W13-Polarlicht", in: app)
        try pruefeBarrierefreiheit("Polarlicht", in: app)
    }

    @MainActor
    func testAssistentMitVorschauUndWarnung() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-Oberflaechentest", "-Beispielorte", "-KIFastHalb"]
        #if os(macOS)
        app.launchArguments += ["-ApplePersistenceIgnoreState", "YES"]
        #endif
        app.launch()
        app.activate()
        let oeffnen = app.buttons["assistent-oeffnen"].firstMatch
        XCTAssertTrue(oeffnen.waitForExistence(timeout: 10))
        oeffnen.tap()

        let einrichten = app.buttons["assistent-einrichten"].firstMatch
        XCTAssertTrue(einrichten.waitForExistence(timeout: 5))
        einrichten.tap()
        let feld = app.secureTextFields["ki-schluessel-feld"].firstMatch
        XCTAssertTrue(feld.waitForExistence(timeout: 5))
        feld.tap()
        feld.typeText("testschluessel")
        app.buttons["ki-schluessel-speichern"].firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["ki-schluessel-da"].firstMatch.waitForExistence(timeout: 5))
        bild("W8-Einstellungen", in: app)
        let diesesGeraet = app.descendants(matching: .any)["ki-dieses-geraet"].firstMatch
        XCTAssertTrue(scrolleBis(diesesGeraet, in: app), "Anteil dieses Geräts fehlt")
        bild("W8-Gesamtverbrauch", in: app)
        app.navigationBars.buttons.firstMatch.tap()

        let beispiel = app.buttons["assistent-beispiel"].firstMatch
        XCTAssertTrue(beispiel.waitForExistence(timeout: 5))
        beispiel.tap()
        bild("W8-Frage", in: app)
        app.buttons["assistent-vorschau"].firstMatch.tap()

        let senden = app.buttons["assistent-senden"].firstMatch
        XCTAssertTrue(senden.waitForExistence(timeout: 10), "Vorschau fehlt")
        XCTAssertTrue(scrolleBis(app.staticTexts["assistent-inhalt"].firstMatch, in: app), "Inhalt fehlt")
        XCTAssertTrue(app.staticTexts["assistent-inhalt"].firstMatch.label.contains("Ort: Musterstadt"))
        bild("W8-Vorschau", in: app)
        for _ in 0..<6 where !senden.isHittable { app.swipeDown() }
        senden.tap()

        let warnung = app.alerts.firstMatch
        XCTAssertTrue(warnung.waitForExistence(timeout: 10), "Warnung bei 50 % fehlt")
        XCTAssertTrue(warnung.label.contains("50 %"))
        bild("W8-Warnung", in: app)
        warnung.buttons["OK"].tap()
        XCTAssertTrue(scrolleBis(app.staticTexts["assistent-antwort"].firstMatch, in: app), "Antwort fehlt")
        bild("W8-Antwort", in: app)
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
