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
    private func starteApp(beispiel: Bool = false, gesperrt: Bool = false, stauden: Bool = false, tagebuch: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-Oberflaechentest"] + (beispiel || stauden || tagebuch ? ["-Beispielgarten"] : []) + (stauden ? ["-Beispielstauden"] : [])
            + (tagebuch ? ["-Beispieltagebuch"] : []) + (gesperrt ? ["-Gesperrt"] : [])
        #if os(macOS)
        app.launchArguments += ["-ApplePersistenceIgnoreState", "YES"]
        #endif
        app.launch()
        app.activate()
        return app
    }

    /// Wechselt den Bereich: iPhone über die Tab-Leiste, iPad und Mac über das Tastenkürzel (⌘1–⌘5).
    @MainActor
    private func bereich(_ name: String, in app: XCUIApplication) {
        let reihenfolge = ["Arbeiten", "Garten", "Pflanzen", "Ernte", "Einstellungen"]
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

    /// Listen laden Zeilen erst beim Rollen.
    @MainActor
    private func rolle(zu kennung: String, in app: XCUIApplication) {
        let knopf = app.buttons[kennung].firstMatch
        for _ in 0..<16 where !knopf.exists || !knopf.isHittable { app.swipeUp() }
        for _ in 0..<6 where !knopf.exists || !knopf.isHittable { app.swipeDown(velocity: .slow) }      // mit Tastatur war der Wisch zu weit
    }

    /// Rollt die Liste unter dem Pflanzplan; in der Zeichnung selbst würde ein Wisch den Ausschnitt verschieben.
    @MainActor
    private func rolleListe(zu kennung: String, in app: XCUIApplication) {
        let knopf = app.buttons[kennung].firstMatch
        for _ in 0..<12 where !knopf.exists || !knopf.isHittable {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.85)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.68)))
        }
    }

    @MainActor
    private func schreibe(_ text: String, in feld: String, app: XCUIApplication) {
        let element = app.textFields[feld].firstMatch
        let gerollt = !element.waitForExistence(timeout: 5)
        if gerollt {                       // bei großer Schrift steht es weiter unten oder oben
            for _ in 0..<8 where !element.exists { app.swipeUp(velocity: .slow) }
            for _ in 0..<12 where !element.exists { app.swipeDown(velocity: .slow) }
            sleep(2)                                                     // ein Tipp in die rollende Liste hält nur das Rollen an
        }
        XCTAssertTrue(element.exists, "\(feld) fehlt")
        #if os(iOS)
        let tastatur = app.keyboards.firstMatch
        for _ in 0..<6 where tastatur.exists && element.exists && element.frame.midY > tastatur.frame.minY - 100 {
            let unten = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.midX, dy: tastatur.frame.minY - 110))
            unten.press(forDuration: 0.05, thenDragTo: unten.withOffset(CGVector(dx: 0, dy: -90)), withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        #endif
        // Bekannter Fehler (HANDOVER.md, MG10): In herangerollten Zeilen öffnet nur ein Tipp auf das Feld selbst die Eingabe, nicht die Beschriftung.
        if gerollt || element.frame.height > 80 {
            for _ in 0..<3 where element.value(forKey: "hasKeyboardFocus") as? Bool != true {      // der erste Tipp kann im Ausrollen untergehen
                element.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.8)).tap()
                sleep(1)
            }
        } else { element.tap() }
        element.typeText(text)
    }

    /// Text irgendwo auf der Seite; Beschriftung und Wert einer Zeile sind für VoiceOver zusammengefasst.
    @MainActor
    private func zeigt(_ text: String, in app: XCUIApplication) {
        let element = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text)).firstMatch
        if element.waitForExistence(timeout: 5) { return }
        for _ in 0..<5 where !element.exists { app.swipeUp() }           // bei großer Schrift steht er weiter unten
        for _ in 0..<8 where !element.exists { app.swipeDown() }         // oder weiter oben
        XCTAssertTrue(element.exists, "„\(text)“ fehlt")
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
        bereich("Garten", in: app)
        tippe("garten-anlegen-leer", in: app)
        schreibe("Testgarten", in: "feld-name", app: app)
        tippe("sichern", in: app)
        tippe("garten-Testgarten", in: app)
        tippe("beet-anlegen", in: app)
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

        rolle(zu: "beet-loeschen", in: app)
        tippe("beet-loeschen", in: app)
        tippe("Löschen", in: app)
        XCTAssertTrue(app.buttons["beet-anlegen"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["beet-Testbeet"].firstMatch.exists)

        bereich("Pflanzen", in: app)                                     // die Pflanze bleibt
        tippe("pflanze-Gurke", in: app)
        zeigt("ohne Beet", in: app)
        XCTAssertTrue(app.buttons["bearbeiten"].firstMatch.exists)       // Detailseite der Pflanze
    }

    // MARK: Pflanzen, Etappe MG5

    /// Umschalter „Im Garten“, „Bibliothek“, „Wünsche“.
    @MainActor
    private func teil(_ name: String, in app: XCUIApplication) {
        #if os(macOS)
        let knopf = app.radioButtons[name].firstMatch
        #else
        let knopf = app.segmentedControls.buttons[name].firstMatch
        #endif
        XCTAssertTrue(knopf.waitForExistence(timeout: 10), "\(name) fehlt")
        knopf.tap()
        #if os(iOS)
        // Gleich nach einer Barrierefreiheits-Prüfung geht ein Tipp gelegentlich verloren.
        for _ in 0..<3 where !knopf.isSelected {
            sleep(1)
            if !knopf.isSelected { knopf.tap() }
        }
        XCTAssertTrue(knopf.isSelected, "\(name) lässt sich nicht wählen")
        #endif
    }

    @MainActor
    private func suche(_ text: String, in app: XCUIApplication) {
        let feld = app.searchFields.firstMatch
        XCTAssertTrue(feld.waitForExistence(timeout: 5), "Suchfeld fehlt")
        feld.tap()
        feld.typeText(text)
    }

    @MainActor
    private func neuerSteckbrief(in app: XCUIApplication, eintrag: String = "Neuer Steckbrief") {
        let menue = app.descendants(matching: .any)["steckbrief-anlegen"].firstMatch
        XCTAssertTrue(menue.waitForExistence(timeout: 5))
        menue.tap()
        #if os(macOS)
        app.menuItems[eintrag].firstMatch.tap()
        #else
        tippe(eintrag, in: app)
        #endif
    }

    @MainActor
    func testBibliothekMitSteckbrief() throws {
        let app = starteApp(beispiel: true)
        bereich("Pflanzen", in: app)
        teil("Bibliothek", in: app)
        XCTAssertTrue(app.buttons["steckbrief-Aubergine"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Bibliothek", von: app)
        suche("Digitalis", in: app)
        tippe("steckbrief-Roter Fingerhut", in: app)
        zeigt("Digitalis purpurea", in: app)
        zeigt("Mittleres Vergiftungsrisiko", in: app)
        bildschirmfoto("Steckbrief", von: app)
        app.swipeUp()
        app.swipeUp()
        bildschirmfoto("SteckbriefQuellen", von: app)
        tippe("steckbrief-wuenschen", in: app)
        XCTAssertTrue(app.textFields["feld-name"].firstMatch.waitForExistence(timeout: 5))
        tippe("sichern", in: app)
    }

    @MainActor
    func testSteckbriefImInternetNachschlagen() throws {
        let app = starteApp()
        bereich("Pflanzen", in: app)
        teil("Bibliothek", in: app)
        neuerSteckbrief(in: app)
        schreibe("Musterkresse", in: "feld-name", app: app)
        bildschirmfoto("NeuerSteckbrief", von: app)
        tippe("nachschlagen", in: app)
        tippe("suche-starten", in: app)
        tippe("treffer-Musterkresse", in: app)
        zeigt("30 bis 80 cm", in: app)
        bildschirmfoto("Vorschlaege", von: app)
        rolle(zu: "vorschlaege-uebernehmen", in: app)
        tippe("vorschlaege-uebernehmen", in: app)
        XCTAssertTrue(app.textFields["feld-botanisch"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["feld-botanisch"].firstMatch.value as? String, "Exemplum majus")
        tippe("sichern", in: app)
        suche("Musterkresse", in: app)
        tippe("steckbrief-Musterkresse", in: app)
        zeigt("Juli bis Oktober", in: app)
    }

    @MainActor
    func testMarkdownImportMitVorschau() throws {
        let app = starteApp()
        bereich("Pflanzen", in: app)
        teil("Bibliothek", in: app)
        neuerSteckbrief(in: app, eintrag: "Aus Dateien importieren")
        zeigt("3 Pflanzen gefunden", in: app)
        zeigt("Lieblingsfarbe", in: app)
        bildschirmfoto("Import", von: app)
        tippe("sichern", in: app)
        suche("Musterkresse", in: app)
        tippe("steckbrief-Musterkresse", in: app)
        zeigt("30 bis 80 cm", in: app)
    }

    @MainActor
    func testTextEinerGaertnereiEinfuegen() throws {
        let app = starteApp()
        bereich("Pflanzen", in: app)
        teil("Bibliothek", in: app)
        neuerSteckbrief(in: app)
        schreibe("Musterstaude", in: "feld-name", app: app)
        tippe("text-einfuegen", in: app)
        let feld = app.descendants(matching: .any)["einfuegetext"].firstMatch
        XCTAssertTrue(feld.waitForExistence(timeout: 5))
        feld.tap()
        feld.typeText("Sie wird 60 cm hoch. Pflanzabstand: 30 cm")
        schreibe("https://www.beispiel.de/staude", in: "einfuegelink", app: app)
        tippe("angaben-suchen", in: app)
        zeigt("60 cm", in: app)
        bildschirmfoto("TextEinfuegen", von: app)
        rolle(zu: "vorschlaege-uebernehmen", in: app)
        tippe("vorschlaege-uebernehmen", in: app)
        XCTAssertTrue(app.textFields["feld-hoehe"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["feld-hoehe"].firstMatch.value as? String, "60 cm")
    }

    @MainActor
    func testBestandUndWunschliste() throws {
        let app = starteApp(beispiel: true)
        bereich("Pflanzen", in: app)
        bildschirmfoto("Pflanzen", von: app)
        tippe("pflanze-Tomate", in: app)
        rolle(zu: "abgang", in: app)
        bildschirmfoto("Pflanze", von: app)
        tippe("abgang", in: app)
        XCTAssertTrue(app.textFields["feld-menge"].firstMatch.waitForExistence(timeout: 5))
        zeigt("Danach: 3 Stück", in: app)
        bildschirmfoto("Abgang", von: app)
        tippe("sichern", in: app)
        rolle(zu: "bewegung-zuruecknehmen", in: app)
        tippe("bewegung-zuruecknehmen", in: app)
        rolle(zu: "fotos-hinzufuegen", in: app)
        bildschirmfoto("Fotos", von: app)

        #if os(iOS)
        app.buttons["BackButton"].firstMatch.tap()
        #else
        bereich("Garten", in: app)
        bereich("Pflanzen", in: app)
        #endif
        teil("Wünsche", in: app)
        bildschirmfoto("Wuensche", von: app)
        tippe("wunsch-Himbeere", in: app)
        rolle(zu: "wunsch-uebernehmen", in: app)
        tippe("wunsch-uebernehmen", in: app)
        tippe("sichern", in: app)
        XCTAssertTrue(app.buttons["wunsch-Fliederbusch"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["wunsch-Himbeere"].firstMatch.waitForNonExistence(timeout: 5))
        teil("Im Garten", in: app)
        XCTAssertTrue(app.buttons["pflanze-Himbeere"].firstMatch.waitForExistence(timeout: 5))
    }

    // MARK: Ernte und Gartenbestand, Etappe MG7

    @MainActor
    func testErnteEintragenVerwendenVergleichen() throws {
        let app = starteApp(beispiel: true)
        bereich("Ernte", in: app)
        XCTAssertTrue(app.buttons["ernte-Tomate"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Ernten", von: app)
        rolle(zu: "ernte-Zucchini", in: app)
        tippe("ernte-Zucchini", in: app)
        zeigt("6 Stück", in: app)
        tippe("verwenden", in: app)
        schreibe("7", in: "feld-menge", app: app)
        XCTAssertFalse(app.buttons["sichern"].firstMatch.isEnabled)      // mehr als übrig ist
        rolle(zu: "ganzer-rest", in: app)
        tippe("ganzer-rest", in: app)
        zeigt("Danach übrig: 0 Stück", in: app)
        bildschirmfoto("Verwendung", von: app)
        tippe("sichern", in: app)
        rolle(zu: "verwendung-zuruecknehmen", in: app)
        XCTAssertTrue(app.buttons["verwendung-zuruecknehmen"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Ernte", von: app)
        #if os(iOS)
        app.buttons["BackButton"].firstMatch.tap()
        teil("Vergleich", in: app)
        zeigt("3,15 kg", in: app)
        bildschirmfoto("Vergleich", von: app)
        #endif
    }

    @MainActor
    func testErnteAnlegenUndLoeschen() throws {
        let app = starteApp()
        bereich("Ernte", in: app)
        tippe("ernte-anlegen-leer", in: app)
        schreibe("Möhre", in: "feld-name", app: app)
        if !app.textFields["feld-menge"].firstMatch.exists { app.swipeUp() }       // bei großer Schrift
        schreibe("1,5", in: "feld-menge", app: app)
        bildschirmfoto("NeueErnte", von: app)
        tippe("sichern", in: app)
        tippe("ernte-Möhre", in: app)
        zeigt("1,5 kg", in: app)
        rolle(zu: "ernte-loeschen", in: app)
        tippe("ernte-loeschen", in: app)
        tippe("Löschen", in: app)
        XCTAssertTrue(app.buttons["ernte-anlegen-leer"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testErnteBeiDerPflanze() throws {
        let app = starteApp(beispiel: true)
        bereich("Pflanzen", in: app)
        tippe("pflanze-Tomate", in: app)
        rolle(zu: "ernte-bei-pflanze", in: app)
        bildschirmfoto("PflanzeErnten", von: app)
        tippe("ernte-bei-pflanze", in: app)
        XCTAssertTrue(app.buttons["sichern"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.textFields["feld-name"].firstMatch.exists)     // die Pflanze ist schon gewählt
        if !app.textFields["feld-menge"].firstMatch.exists { app.swipeUp() }
        schreibe("1", in: "feld-menge", app: app)
        tippe("sichern", in: app)
        zeigt("4,15 kg", in: app)
    }

    @MainActor
    func testGartenbestandBuchenKeimtestAusleihe() throws {
        let app = starteApp(beispiel: true)
        bereich("Ernte", in: app)
        teil("Bestand", in: app)
        zeigt("Wird knapp", in: app)
        bildschirmfoto("Gartenbestand", von: app)
        func zurueck() {
            #if os(iOS)
            app.buttons["BackButton"].firstMatch.tap()
            #endif
        }
        tippe("artikel-Hornspäne", in: app)
        rolle(zu: "lager-zugang", in: app)
        tippe("lager-zugang", in: app)
        schreibe("10", in: "feld-menge", app: app)
        zeigt("Danach: 11,5 kg", in: app)
        bildschirmfoto("Zugang", von: app)
        tippe("sichern", in: app)
        zeigt("11,5 kg", in: app)
        bildschirmfoto("Artikel", von: app)
        #if os(iOS)
        zurueck()
        tippe("artikel-Radieschen", in: app)
        rolle(zu: "keimtest", in: app)
        bildschirmfoto("Saatgut", von: app)
        tippe("keimtest", in: app)
        schreibe("9", in: "feld-gekeimt", app: app)
        tippe("sichern", in: app)
        zeigt("9 von 10 gekeimt", in: app)
        zurueck()
        rolle(zu: "artikel-Heckenschere", in: app)
        tippe("artikel-Heckenschere", in: app)
        rolle(zu: "ist-zurueck", in: app)
        tippe("ist-zurueck", in: app)
        rolle(zu: "verleihen", in: app)
        XCTAssertTrue(app.buttons["verleihen"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Werkzeug", von: app)
        #endif
    }

    @MainActor
    func testArtikelAnlegen() throws {
        let app = starteApp()
        bereich("Ernte", in: app)
        teil("Bestand", in: app)
        tippe("artikel-anlegen-leer", in: app)
        schreibe("Bindedraht", in: "feld-name", app: app)
        bildschirmfoto("NeuerArtikel", von: app)
        tippe("sichern", in: app)
        XCTAssertTrue(app.buttons["artikel-Bindedraht"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testBarrierefreiheitErnteUndBestand() throws {
        continueAfterFailure = true
        let app = starteApp(beispiel: true)
        bereich("Ernte", in: app)
        for name in ["Vergleich", "Bestand"] {
            teil(name, in: app)
            pruefeBarrierefreiheit(name, in: app)
        }
        rolle(zu: "artikel-Hornspäne", in: app)
        tippe("artikel-Hornspäne", in: app)
        pruefeBarrierefreiheit("Artikel", in: app)
        rolle(zu: "lager-inventur", in: app)
        tippe("lager-inventur", in: app)
        pruefeBarrierefreiheit("Inventur", in: app, fenster: true)
        tippe("Abbrechen", in: app)
        #if os(iOS)
        app.buttons["BackButton"].firstMatch.tap()
        teil("Ernten", in: app)
        rolle(zu: "ernte-Zucchini", in: app)
        tippe("ernte-Zucchini", in: app)
        pruefeBarrierefreiheit("Ernte im Detail", in: app)
        #endif
    }

    // MARK: Gemüse anbauen, Etappe MG8

    @MainActor
    func testAnbaukalender() throws {
        let app = starteApp(beispiel: true)
        bereich("Garten", in: app)
        tippe("anbau-oeffnen", in: app)
        XCTAssertTrue(app.buttons["anbau-anlegen"].firstMatch.waitForExistence(timeout: 5))
        tippe("kalender-monat", in: app)
        // Bei großer Schrift passt das Menü nicht auf den Bildschirm und beginnt weiter unten.
        if !app.buttons["April"].firstMatch.waitForExistence(timeout: 3) {
            bildschirmfoto("Monatsmenue", von: app)
            app.swipeDown()
        }
        tippe("April", in: app)
        zeigt("Ins Beet säen", in: app)
        bildschirmfoto("Anbaukalender", von: app)
        rolle(zu: "pflanzung-Kartoffel", in: app)
        tippe("pflanzung-Kartoffel", in: app)
        rolle(zu: "steckbrief-planen", in: app)
        bildschirmfoto("SteckbriefAnbau", von: app)
        tippe("steckbrief-planen", in: app)
        XCTAssertTrue(app.buttons["sichern"].firstMatch.waitForExistence(timeout: 5))
        tippe("Abbrechen", in: app)
    }

    @MainActor
    func testAnbauplanMitHinweisen() throws {
        let app = starteApp(beispiel: true)
        bereich("Garten", in: app)
        tippe("anbau-oeffnen", in: app)
        teil("Plan", in: app)
        XCTAssertTrue(app.buttons["anbau-Sellerie"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Anbauplan", von: app)
        rolle(zu: "fruchtfolge-Hochbeet Süd", in: app)
        tippe("fruchtfolge-Hochbeet Süd", in: app)
        zeigt("stand hier Möhre", in: app)
        bildschirmfoto("Fruchtfolge", von: app)
        rolle(zu: "anbau-im-beet", in: app)
        tippe("anbau-im-beet", in: app)
        schreibe("Rote Bete", in: "feld-name", app: app)
        zeigt("Du kannst trotzdem sichern", in: app)
        bildschirmfoto("AnbauHinweise", von: app)
        tippe("sichern", in: app)
        rolle(zu: "anbau-im-beet", in: app)
        XCTAssertTrue(app.buttons["anbau-im-beet"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testAnzuchtBisInsBeet() throws {
        let app = starteApp(beispiel: true)
        bereich("Garten", in: app)
        tippe("anbau-oeffnen", in: app)
        teil("Anzucht", in: app)
        bildschirmfoto("Anzuchten", von: app)
        tippe("anzucht-Paprika", in: app)
        rolle(zu: "anzucht-stand", in: app)
        XCTAssertFalse(app.buttons["anzucht-auspflanzen"].firstMatch.isEnabled)
        tippe("anzucht-stand", in: app)
        schreibe("13", in: "feld-gekeimt", app: app)
        XCTAssertFalse(app.buttons["sichern"].firstMatch.isEnabled)      // mehr als gesät
        tippe("Abbrechen", in: app)
        tippe("anzucht-stand", in: app)
        schreibe("9", in: "feld-gekeimt", app: app)
        tippe("sichern", in: app)
        zeigt("75 %", in: app)
        bildschirmfoto("Anzucht", von: app)
        rolle(zu: "anzucht-auspflanzen", in: app)
        tippe("anzucht-auspflanzen", in: app)
        bildschirmfoto("Auspflanzen", von: app)
        tippe("sichern", in: app)
        zeigt("Ausgepflanzt", in: app)
    }

    @MainActor
    func testAnzuchtAnlegen() throws {
        let app = starteApp()
        bereich("Garten", in: app)
        #if os(iOS)
        if !app.buttons["anbau-oeffnen"].firstMatch.exists { tippe("garten-menue", in: app) }
        #endif
        tippe("anbau-oeffnen", in: app)
        teil("Plan", in: app)
        zeigt("Noch kein Anbauplan", in: app)
        teil("Anzucht", in: app)
        tippe("anzucht-anlegen-leer", in: app)
        schreibe("Kohlrabi", in: "feld-name", app: app)
        if !app.textFields["feld-gesaet"].firstMatch.exists { app.swipeUp() }
        schreibe("10", in: "feld-gesaet", app: app)
        tippe("sichern", in: app)
        XCTAssertTrue(app.buttons["anzucht-Kohlrabi"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testBarrierefreiheitAnbau() throws {
        continueAfterFailure = true
        let app = starteApp(beispiel: true)
        bereich("Garten", in: app)
        tippe("anbau-oeffnen", in: app)
        for name in ["Kalender", "Anzucht", "Plan"] {
            teil(name, in: app)
            pruefeBarrierefreiheit(name, in: app)
        }
        tippe("anbau-anlegen", in: app)
        pruefeBarrierefreiheit("Anbau eintragen", in: app, fenster: true)
        tippe("Abbrechen", in: app)
        rolle(zu: "fruchtfolge-Hochbeet Süd", in: app)
        tippe("fruchtfolge-Hochbeet Süd", in: app)
        pruefeBarrierefreiheit("Fruchtfolge", in: app)
    }

    // MARK: Pflege, Wasser und Boden, Etappe MG9

    @MainActor
    private func zurueck(in app: XCUIApplication) {
        #if os(iOS)
        let knopf = app.buttons["BackButton"].firstMatch
        XCTAssertTrue(knopf.waitForExistence(timeout: 5), "Zurück fehlt")
        knopf.tap()
        sleep(1)
        #endif
    }

    @MainActor
    private func vorlagenOeffnen(in app: XCUIApplication) {
        tippe("arbeiten-menue", in: app)
        tippeMenue("vorlagen-oeffnen", "Arbeitsvorlagen", in: app)
        XCTAssertTrue(app.buttons["vorlage-anlegen"].firstMatch.waitForExistence(timeout: 5))
    }

    /// Einträge eines Menüs heißen auf dem Mac nur nach ihrem Text.
    @MainActor
    private func tippeMenue(_ kennung: String, _ text: String, in app: XCUIApplication) {
        #if os(macOS)
        app.menuItems[text].firstMatch.tap()
        #else
        let knopf = app.buttons[kennung].firstMatch
        if !knopf.waitForExistence(timeout: 5) {                         // langes Menü bei großer Schrift
            for _ in 0..<4 where !knopf.exists && !app.buttons[text].firstMatch.exists { app.swipeUp(velocity: .slow) }
        }
        if knopf.exists { knopf.tap() } else { tippe(text, in: app) }
        #endif
    }

    @MainActor
    private func bodenOeffnen(in app: XCUIApplication) {
        bereich("Garten", in: app)
        rolle(zu: "boden-oeffnen", in: app)
        tippe("boden-oeffnen", in: app)
        XCTAssertTrue(app.navigationBars["Wasser, Boden, Kompost"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testArbeitAusVorlage() throws {
        let app = starteApp(beispiel: true)
        vorlagenOeffnen(in: app)
        XCTAssertTrue(app.buttons["vorlage-Teich reinigen"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Arbeitsvorlagen", von: app)
        rolle(zu: "vorlage-Heckenpflege", in: app)
        tippe("vorlage-Heckenpflege", in: app)
        zeigt("Vögel und Schnittzeit", in: app)
        bildschirmfoto("Arbeitsvorlage", von: app)
        rolle(zu: "vorlage-verwenden", in: app)
        if !app.buttons["vorlage-verwenden"].firstMatch.exists { for _ in 0..<6 { app.swipeDown() } }
        tippe("vorlage-verwenden", in: app)
        XCTAssertTrue(app.buttons["sichern"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("ArbeitAusVorlage", von: app)
        tippe("sichern", in: app)
        XCTAssertTrue(app.buttons["sichern"].firstMatch.waitForNonExistence(timeout: 5))
        for _ in 0..<2 { zurueck(in: app) }
        rolle(zu: "arbeit-Heckenpflege", in: app)
        XCTAssertTrue(app.buttons["arbeit-Heckenpflege"].firstMatch.exists)
    }

    @MainActor
    func testEigeneVorlageAnlegenUndLoeschen() throws {
        let app = starteApp()
        vorlagenOeffnen(in: app)
        tippe("vorlage-anlegen", in: app)
        XCTAssertFalse(app.buttons["sichern"].firstMatch.isEnabled)
        schreibe("Vogelbad reinigen", in: "feld-name", app: app)
        tippe("sichern", in: app)
        tippe("vorlage-Vogelbad reinigen", in: app)
        rolle(zu: "vorlage-loeschen", in: app)
        tippe("vorlage-loeschen", in: app)
        tippe("Löschen", in: app)
        XCTAssertTrue(app.buttons["vorlage-Boden lockern"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["vorlage-Vogelbad reinigen"].firstMatch.exists)
    }

    @MainActor
    func testZeitMessenUndMitDauerAbhaken() throws {
        let app = starteApp(beispiel: true)
        XCTAssertTrue(app.buttons["arbeiten-menue"].firstMatch.waitForExistence(timeout: 10))
        rolle(zu: "arbeit-Hochbeet gießen", in: app)
        tippe("arbeit-Hochbeet gießen", in: app)
        rolle(zu: "zeit-starten", in: app)
        tippe("zeit-starten", in: app)
        XCTAssertTrue(app.buttons["zeit-pause"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Zeitmessung", von: app)
        tippe("zeit-pause", in: app)
        for _ in 0..<6 where !app.buttons["arbeit-ausfuehrung"].firstMatch.isHittable { app.swipeDown() }
        tippe("arbeit-ausfuehrung", in: app)
        let dauer = app.textFields["feld-minuten"].firstMatch
        for _ in 0..<4 where !dauer.waitForExistence(timeout: 2) { app.swipeUp() }
        XCTAssertEqual(dauer.value as? String, "1")
        bildschirmfoto("Ausfuehrung", von: app)
        schreibe("2", in: "feld-minuten", app: app)
        tippe("sichern", in: app)
        XCTAssertTrue(app.buttons["zeit-starten"].firstMatch.waitForExistence(timeout: 5) || app.buttons["arbeit-abhaken"].firstMatch.exists)
        zurueck(in: app)
        tippe("verlauf", in: app)
        zeigt("Arbeitszeit", in: app)
        bildschirmfoto("VerlaufMitZeit", von: app)
    }

    @MainActor
    func testUrlaubsvertretung() throws {
        let app = starteApp(beispiel: true)
        tippe("arbeiten-menue", in: app)
        tippeMenue("vertretung-oeffnen", "Urlaubsvertretung", in: app)
        XCTAssertTrue(app.switches["vertretung-Hochbeet gießen"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Urlaubsvertretung", von: app)
        rolle(zu: "vertretung-teilen", in: app)
        XCTAssertTrue(app.buttons["vertretung-teilen"].firstMatch.exists)
        zeigt("Gartenvertretung vom", in: app)
        bildschirmfoto("UrlaubsvertretungText", von: app)
    }

    @MainActor
    func testWasserEintragenAendernLoeschen() throws {
        let app = starteApp(beispiel: true)
        bodenOeffnen(in: app)
        bildschirmfoto("Wasser", von: app)
        rolle(zu: "zufuhr-Hochbeet Süd", in: app)
        tippe("zufuhr-Hochbeet Süd", in: app)
        zeigt("Sandiger Lehm", in: app)
        bildschirmfoto("BeetBoden", von: app)
        rolle(zu: "giessen-anlegen", in: app)
        tippe("giessen-anlegen", in: app)
        schreibe("0", in: "feld-menge", app: app)
        XCTAssertFalse(app.buttons["sichern"].firstMatch.isEnabled)
        tippe("Abbrechen", in: app)
        tippe("giessen-anlegen", in: app)
        schreibe("15", in: "feld-menge", app: app)
        zeigt("6 l/m²", in: app)
        bildschirmfoto("GiessenEintragen", von: app)
        tippe("sichern", in: app)
        rolle(zu: "wasser-Hochbeet Süd", in: app)
        let neu = app.buttons.matching(NSPredicate(format: "identifier == 'wasser-Hochbeet Süd' AND label CONTAINS '15 l'")).firstMatch
        XCTAssertTrue(neu.waitForExistence(timeout: 5))
        neu.tap()
        rolle(zu: "wasser-loeschen", in: app)
        tippe("wasser-loeschen", in: app)
        XCTAssertTrue(neu.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testMesswertUndDuengung() throws {
        let app = starteApp(beispiel: true)
        bodenOeffnen(in: app)
        teil("Boden", in: app)
        bildschirmfoto("BodenListe", von: app)
        tippe("boden-Kräuterbeet", in: app)
        rolle(zu: "messung-anlegen", in: app)
        tippe("messung-anlegen", in: app)
        schreibe("15", in: "feld-wert", app: app)
        XCTAssertFalse(app.buttons["sichern"].firstMatch.isEnabled)          // pH geht nur bis 14
        tippe("Abbrechen", in: app)
        tippe("messung-anlegen", in: app)
        schreibe("7", in: "feld-wert", app: app)
        bildschirmfoto("Messwert", von: app)
        tippe("sichern", in: app)
        zeigt("pH-Wert", in: app)
        rolle(zu: "gabe-anlegen", in: app)
        tippe("gabe-anlegen", in: app)
        schreibe("Hornspäne", in: "feld-name", app: app)
        bildschirmfoto("Duengung", von: app)
        tippe("sichern", in: app)
        zeigt("Hornspäne: Menge unbekannt", in: app)
    }

    @MainActor
    func testKompost() throws {
        let app = starteApp(beispiel: true)
        bodenOeffnen(in: app)
        teil("Kompost", in: app)
        tippe("kompost-Linker Behälter", in: app)
        zeigt("Umgesetzt", in: app)
        bildschirmfoto("Kompost", von: app)
        for _ in 0..<4 where !app.buttons["ereignis-anlegen"].firstMatch.isHittable { app.swipeDown() }
        tippe("ereignis-anlegen", in: app)
        schreibe("30", in: "feld-wert", app: app)
        tippe("sichern", in: app)
        zeigt("30 Liter", in: app)
    }

    @MainActor
    func testWasserBodenKompostLeer() throws {
        let app = starteApp()
        bereich("Garten", in: app)
        #if os(iOS)
        if !app.buttons["boden-oeffnen"].firstMatch.exists { tippe("garten-menue", in: app) }
        #endif
        tippe("boden-oeffnen", in: app)
        zeigt("Noch nichts eingetragen", in: app)
        teil("Boden", in: app)
        zeigt("Noch kein Beet", in: app)
        teil("Kompost", in: app)
        tippe("kompost-anlegen-leer", in: app)
        schreibe("Testhaufen", in: "feld-name", app: app)
        tippe("sichern", in: app)
        XCTAssertTrue(app.buttons["kompost-Testhaufen"].firstMatch.waitForExistence(timeout: 5))
    }

    /// Eigener Start: Nach vielen Prüfungen in einem Lauf meldete Apples Prüfung hier auf dem iPad manchmal einen Text ohne Element.
    /// In 44 Durchgängen nach frischem Start kam das nie vor.
    @MainActor
    func testBarrierefreiheitUrlaubsvertretung() throws {
        continueAfterFailure = true
        let app = starteApp(beispiel: true)
        tippe("arbeiten-menue", in: app)
        tippeMenue("vertretung-oeffnen", "Urlaubsvertretung", in: app)
        pruefeBarrierefreiheit("Urlaubsvertretung", in: app)
    }

    @MainActor
    func testBarrierefreiheitPflegeUndBoden() throws {
        continueAfterFailure = true
        let app = starteApp(beispiel: true)
        bodenOeffnen(in: app)
        for name in ["Wasser", "Kompost", "Boden"] {
            teil(name, in: app)
            pruefeBarrierefreiheit(name, in: app)
        }
        tippe("boden-Hochbeet Süd", in: app)
        pruefeBarrierefreiheit("Boden des Beetes", in: app)
        rolle(zu: "messung-anlegen", in: app)
        tippe("messung-anlegen", in: app)
        pruefeBarrierefreiheit("Messwert", in: app, fenster: true)
        tippe("Abbrechen", in: app)
        bereich("Arbeiten", in: app)
        XCTAssertTrue(app.buttons["arbeiten-menue"].firstMatch.waitForExistence(timeout: 10))
        rolle(zu: "arbeit-Hochbeet gießen", in: app)
        tippe("arbeit-Hochbeet gießen", in: app)
        pruefeBarrierefreiheit("Arbeit", in: app)
        tippe("arbeit-ausfuehrung", in: app)
        pruefeBarrierefreiheit("Arbeit erledigt", in: app, fenster: true)
        tippe("Abbrechen", in: app)
        zurueck(in: app)
        vorlagenOeffnen(in: app)
        pruefeBarrierefreiheit("Arbeitsvorlagen", in: app)
        suche("Heckenpflege", in: app)
        tippe("vorlage-Heckenpflege", in: app)
        pruefeBarrierefreiheit("Arbeitsvorlage", in: app)
    }

    // MARK: Gartenplan und Pflanzplan, Etappe MG10

    @MainActor
    private func planOeffnen(_ garten: String = "Hausgarten", in app: XCUIApplication) {
        bereich("Garten", in: app)
        rolle(zu: "garten-\(garten)", in: app)
        tippe("garten-\(garten)", in: app)
        rolle(zu: "gartenplan-oeffnen", in: app)
        tippe("gartenplan-oeffnen", in: app)
    }

    /// Tippt an eine Stelle der Zeichnung, 0…1 von links und oben.
    @MainActor
    private func tippeInZeichnung(_ x: Double, _ y: Double, _ kennung: String = "plan-zeichnung", in app: XCUIApplication) {
        app.descendants(matching: .any)[kennung].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
    }

    /// Ein gezeichnetes Objekt, so wie VoiceOver es findet.
    @MainActor
    private func imPlan(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let e = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name + ", ")).firstMatch
        XCTAssertTrue(e.waitForExistence(timeout: 5), "\(name) fehlt in der Zeichnung")
        return e
    }

    @MainActor
    private func angaben(_ kennung: String, enthaelt text: String, in app: XCUIApplication) {
        let e = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", kennung, text)).firstMatch
        XCTAssertTrue(e.waitForExistence(timeout: 5), "\(text) fehlt in \(kennung)")
    }

    @MainActor
    func testPlanAnlegenUndZeichnen() throws {
        let app = starteApp(beispiel: true)
        planOeffnen("Balkon", in: app)
        tippe("plan-anlegen", in: app)
        schreibe("0", in: "feld-breite", app: app)
        XCTAssertFalse(app.buttons["sichern"].firstMatch.isEnabled)
        tippe("Abbrechen", in: app)
        tippe("plan-anlegen", in: app)
        schreibe("6", in: "feld-breite", app: app)
        schreibe("4", in: "feld-laenge", app: app)
        bildschirmfoto("PlanAnlegen", von: app)
        tippe("sichern", in: app)
        tippe("objekt-einfuegen", in: app)
        bildschirmfoto("Objektbibliothek", von: app)
        suche("Tisch", in: app)
        tippe("art-tisch", in: app)
        angaben("objekt-angaben", enthaelt: "1,5 × 0,75 m", in: app)

        // Eigener Umriss aus drei Ecken
        tippe("objekt-einfuegen", in: app)
        tippe("wahl-zeichnen", in: app)
        tippe("Selbst zeichnen", in: app)
        suche("Kies", in: app)
        tippe("art-kies", in: app)
        XCTAssertFalse(app.buttons["zeichnen-fertig"].firstMatch.isEnabled)
        for (x, y) in [(0.3, 0.45), (0.7, 0.45), (0.7, 0.6)] { tippeInZeichnung(x, y, in: app) }
        angaben("plan-hinweis", enthaelt: "3 Punkte", in: app)
        bildschirmfoto("PlanZeichnen", von: app)
        tippe("zeichnen-fertig", in: app)
        angaben("objekt-angaben", enthaelt: "Kiesfläche", in: app)
        tippe("plan-zurueck", in: app)
        XCTAssertTrue(app.descendants(matching: .any)["objekt-angaben"].firstMatch.waitForNonExistence(timeout: 5))
        tippe("plan-wiederholen", in: app)
        tippeMenue(in: app, menue: "plan-menue", "plan-liste", "Alle Objekte")
        XCTAssertTrue(app.buttons["liste-Kiesfläche"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["liste-Tisch"].firstMatch.exists)
    }

    @MainActor
    private func tippeMenue(in app: XCUIApplication, menue: String, _ kennung: String, _ text: String) {
        tippe(menue, in: app)
        tippeMenue(kennung, text, in: app)
    }

    @MainActor
    private func waehleImPlan(_ name: String, in app: XCUIApplication) {
        tippeMenue(in: app, menue: "plan-menue", "plan-liste", "Alle Objekte")
        rolle(zu: "liste-\(name)", in: app)
        tippe("liste-\(name)", in: app)
        angaben("objekt-angaben", enthaelt: name, in: app)
    }

    @MainActor
    func testObjektBearbeitenSchiebenSperren() throws {
        let app = starteApp(beispiel: true)
        planOeffnen(in: app)
        _ = app.buttons["plan-menue"].firstMatch.waitForExistence(timeout: 5)
        bildschirmfoto("Gartenplan", von: app)
        waehleImPlan("Teich", in: app)
        bildschirmfoto("GartenplanAuswahl", von: app)
        tippe("objekt-bearbeiten", in: app)
        let breite = app.textFields["feld-breite"].firstMatch
        rolle(zu: "wahl-form", in: app)
        XCTAssertTrue(breite.waitForExistence(timeout: 5))
        breite.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap()
        breite.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "3")
        bildschirmfoto("ObjektBearbeiten", von: app)
        tippe("sichern", in: app)
        angaben("objekt-angaben", enthaelt: "3 × 2 m", in: app)
        tippe("schieben-links", in: app)
        tippeMenue(in: app, menue: "objekt-menue", "objekt-sperren", "Sperren")
        angaben("objekt-angaben", enthaelt: "gesperrt", in: app)
        XCTAssertFalse(app.buttons["schieben-links"].firstMatch.isEnabled)
        tippeMenue(in: app, menue: "objekt-menue", "objekt-sperren", "Entsperren")
        tippeMenue(in: app, menue: "objekt-menue", "objekt-loeschen", "Löschen")
        XCTAssertTrue(app.descendants(matching: .any)["objekt-angaben"].firstMatch.waitForNonExistence(timeout: 5))
        tippe("plan-zurueck", in: app)
        waehleImPlan("Teich", in: app)
        tippe("zoom-groesser", in: app)
        tippe("zoom-groesser", in: app)
        bildschirmfoto("GartenplanZoom", von: app)
        tippe("zoom-ganz", in: app)
    }

    /// Ziehen mit dem Finger verschiebt das gewählte Objekt.
    @MainActor
    func testObjektMitDemFingerVerschieben() throws {
        let app = starteApp(beispiel: true)
        planOeffnen("Balkon", in: app)
        tippe("plan-anlegen", in: app)
        schreibe("4", in: "feld-breite", app: app)
        schreibe("4", in: "feld-laenge", app: app)
        tippe("sichern", in: app)
        tippe("objekt-einfuegen", in: app)
        suche("Tisch", in: app)
        tippe("art-tisch", in: app)
        let mitte = imPlan("Tisch", in: app).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        mitte.press(forDuration: 0.1, thenDragTo: mitte.withOffset(CGVector(dx: 60, dy: 60)), withVelocity: .slow, thenHoldForDuration: 0.2)
        tippeMenue(in: app, menue: "plan-menue", "plan-liste", "Alle Objekte")
        let tisch = app.buttons["liste-Tisch"].firstMatch
        XCTAssertTrue(tisch.waitForExistence(timeout: 5))
        XCTAssertFalse(tisch.label.contains("1,25 m von links"), tisch.label)           // dort lag er nach dem Einfügen
        tippe("blatt-schliessen", in: app)
        tippe("plan-zurueck", in: app)
        tippeMenue(in: app, menue: "plan-menue", "plan-liste", "Alle Objekte")
        XCTAssertTrue(tisch.waitForExistence(timeout: 5))
        XCTAssertTrue(tisch.label.contains("1,25 m von links"), tisch.label)
    }

    @MainActor
    func testEbenenUndFlaechen() throws {
        let app = starteApp(beispiel: true)
        planOeffnen(in: app)
        tippeMenue(in: app, menue: "plan-menue", "plan-flaechen", "Flächen")
        XCTAssertTrue(app.descendants(matching: .any)["flaeche-gesamt"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("PlanFlaechen", von: app)
        zeigt("Nicht eingeteilt", in: app)
        rolle(zu: "beet-groesse-Kräuterbeet", in: app)
        tippe("blatt-schliessen", in: app)
        tippeMenue(in: app, menue: "plan-menue", "plan-ebenen", "Ebenen")
        bildschirmfoto("PlanEbenen", von: app)
        let schalter = app.switches["sichtbar-Gehölze"].firstMatch
        for _ in 0..<6 where !schalter.exists || !schalter.isHittable { app.swipeUp() }
        schalter.switches.firstMatch.exists ? schalter.switches.firstMatch.tap() : schalter.tap()
        wait(for: [expectation(for: NSPredicate(format: "value == '0'"), evaluatedWith: schalter)], timeout: 5)
        tippe("blatt-schliessen", in: app)
        bildschirmfoto("GartenplanOhneBaum", von: app)
        tippeMenue(in: app, menue: "plan-menue", "plan-messen", "Abstand messen")
        tippeInZeichnung(0.3, 0.5, in: app)
        tippeInZeichnung(0.7, 0.5, in: app)
        angaben("plan-hinweis", enthaelt: "Abstand:", in: app)
        tippe("messen-fertig", in: app)
    }

    @MainActor
    private func pflanzplanOeffnen(_ beet: String, in app: XCUIApplication) {
        bereich("Garten", in: app)
        rolle(zu: "garten-Hausgarten", in: app)
        tippe("garten-Hausgarten", in: app)
        rolle(zu: "beet-\(beet)", in: app)
        tippe("beet-\(beet)", in: app)
        rolle(zu: "pflanzplan-oeffnen", in: app)
        tippe("pflanzplan-oeffnen", in: app)
    }

    @MainActor
    func testPflanzplan() throws {
        let app = starteApp(beispiel: true)
        pflanzplanOeffnen("Hochbeet Süd", in: app)
        _ = app.buttons["pflanzen-setzen"].firstMatch.waitForExistence(timeout: 5)
        bildschirmfoto("Pflanzplan", von: app)
        rolleListe(zu: "aktionen-Möhre", in: app)
        bildschirmfoto("PflanzplanListe", von: app)
        zurueck(in: app)
        zurueck(in: app)
        rolle(zu: "beet-Kräuterbeet", in: app)
        tippe("beet-Kräuterbeet", in: app)
        rolle(zu: "pflanzplan-oeffnen", in: app)
        tippe("pflanzplan-oeffnen", in: app)
        tippe("pflanzen-setzen", in: app)
        schreibe("Petersilie", in: "feld-name", app: app)
        XCTAssertFalse(app.buttons["sichern"].firstMatch.isEnabled)                    // Reihen brauchen einen Abstand
        schreibe("20", in: "feld-abstand", app: app)
        rolle(zu: "freie-plaetze", in: app)
        bildschirmfoto("PflanzenSetzen", von: app)
        tippe("sichern", in: app)
        angaben("gruppe-Petersilie", enthaelt: "28 Plätze", in: app)
        // Einen Platz antippen und entfernen: Die Mitte des Beetes ist bepflanzt.
        imPlan("Petersilie", in: app).coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5)).tap()
        rolleListe(zu: "platz-entfernen", in: app)
        bildschirmfoto("PlatzGewaehlt", von: app)
        tippe("platz-entfernen", in: app)
        angaben("gruppe-Petersilie", enthaelt: "27 Plätze", in: app)
        tippe("plan-zurueck", in: app)
        angaben("gruppe-Petersilie", enthaelt: "28 Plätze", in: app)
    }

    @MainActor
    func testPflanzplanOhneMasse() throws {
        let app = starteApp(beispiel: true)
        planOeffnen(in: app)
        waehleImPlan("Kräuterbeet", in: app)
        tippeMenue(in: app, menue: "objekt-menue", "objekt-loeschen", "Aus dem Plan nehmen")
        zurueck(in: app)
        rolle(zu: "beet-Kräuterbeet", in: app)
        tippe("beet-Kräuterbeet", in: app)
        rolle(zu: "pflanzplan-oeffnen", in: app)
        tippe("pflanzplan-oeffnen", in: app)
        rolle(zu: "masse-sichern", in: app)
        XCTAssertFalse(app.buttons["masse-sichern"].firstMatch.isEnabled)
        schreibe("1", in: "feld-breite", app: app)
        schreibe("2", in: "feld-laenge", app: app)
        bildschirmfoto("BeetMasse", von: app)
        rolle(zu: "masse-sichern", in: app)
        tippe("masse-sichern", in: app)
        tippe("pflanzen-setzen", in: app)
        rolle(zu: "wahl-anordnung", in: app)
        tippe("wahl-anordnung", in: app)
        tippe("Einzeln setzen", in: app)
        schreibe("Dill", in: "feld-name", app: app)
        tippe("sichern", in: app)
        angaben("platz-angaben", enthaelt: "50 cm von links, 100 cm von oben", in: app)
    }

    @MainActor
    func testBarrierefreiheitPlaene() throws {
        continueAfterFailure = true
        let app = starteApp(beispiel: true)
        planOeffnen(in: app)
        pruefeBarrierefreiheit("Gartenplan", in: app)
        waehleImPlan("Teich", in: app)
        pruefeBarrierefreiheit("Gartenplan mit Auswahl", in: app)
        tippe("objekt-bearbeiten", in: app)
        pruefeBarrierefreiheit("Objekt bearbeiten", in: app, fenster: true)
        tippe("Abbrechen", in: app)
        tippe("objekt-einfuegen", in: app)
        pruefeBarrierefreiheit("Objektbibliothek", in: app, fenster: true)
        tippe("blatt-schliessen", in: app)
        for (kennung, text) in [("plan-ebenen", "Ebenen"), ("plan-flaechen", "Flächen")] {
            tippeMenue(in: app, menue: "plan-menue", kennung, text)
            pruefeBarrierefreiheit(text, in: app, fenster: true)
            tippe("blatt-schliessen", in: app)
        }
    }

    @MainActor
    func testBarrierefreiheitPflanzplan() throws {
        continueAfterFailure = true
        let app = starteApp(beispiel: true)
        pflanzplanOeffnen("Hochbeet Süd", in: app)
        pruefeBarrierefreiheit("Pflanzplan", in: app)
        tippe("pflanzen-setzen", in: app)
        pruefeBarrierefreiheit("Pflanzen setzen", in: app, fenster: true)
    }

    // MARK: Stauden, Etappe MG11

    @MainActor
    private func staudenOeffnen(_ abschnitt: String, in app: XCUIApplication) {
        bereich("Garten", in: app)
        rolle(zu: "stauden-oeffnen", in: app)
        tippe("stauden-oeffnen", in: app)
        XCTAssertTrue(app.navigationBars["Stauden"].waitForExistence(timeout: 5))
        teil(abschnitt, in: app)
    }

    @MainActor
    func testBluehkalender() throws {
        let app = starteApp(stauden: true)
        staudenOeffnen("Blüte", in: app)
        zeigt("Von März bis Oktober", in: app)
        bildschirmfoto("Bluehkalender", von: app)
        rolle(zu: "bluete-umfang", in: app)
        tippe("bluete-umfang", in: app)
        tippe("Schattenbeet (Hausgarten)", in: app)
        rolle(zu: "bluete-jahr", in: app)
        tippe("bluete-jahr", in: app)
        let jahr = Calendar.current.component(.year, from: Date()) - 1
        tippe("beobachtet \(jahr)", in: app)
        zeigt("3. Juni bis 10. August", in: app)
        bildschirmfoto("BluehkalenderBeobachtet", von: app)
        rolle(zu: "bluete-umfang", in: app)
        tippe("bluete-umfang", in: app)
        tippe("Alle Stauden der Bibliothek", in: app)
        rolle(zu: "bluete-Buschwindröschen", in: app)
        bildschirmfoto("BluehkalenderBibliothek", von: app)
        tippe("bluete-Buschwindröschen", in: app)
        zeigt("Anemone nemorosa", in: app)
        bildschirmfoto("SteckbriefStaude", von: app)
    }

    @MainActor
    func testBlueteBeobachten() throws {
        let app = starteApp(beispiel: true)
        bereich("Pflanzen", in: app)
        rolle(zu: "pflanze-Apfelbaum", in: app)
        tippe("pflanze-Apfelbaum", in: app)
        rolle(zu: "bluete-eintragen", in: app)
        tippe("bluete-eintragen", in: app)
        XCTAssertTrue(app.switches["schalter-verblueht"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("BlueteEintragen", von: app)
        tippe("sichern", in: app)
        let eintrag = "beobachtung-\(Calendar.current.component(.year, from: Date()))"
        rolle(zu: eintrag, in: app)
        bildschirmfoto("BlueteBeiDerPflanze", von: app)
        tippe(eintrag, in: app)
        rolle(zu: "beobachtung-loeschen", in: app)
        tippe("beobachtung-loeschen", in: app)
        XCTAssertTrue(app.buttons[eintrag].firstMatch.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testStandort() throws {
        let app = starteApp(stauden: true)
        staudenOeffnen("Standort", in: app)
        tippe("standort-pruefen", in: app)
        XCTAssertTrue(app.buttons["hinweis-Scharfer Mauerpfeffer"].firstMatch.waitForExistence(timeout: 5))
        zeigt("Deutlicher Unterschied", in: app)
        bildschirmfoto("StandortPruefen", von: app)
        zurueck(in: app)
        rolle(zu: "standort-beet", in: app)
        tippe("standort-beet", in: app)
        tippe("Nordecke (Hausgarten)", in: app)
        bildschirmfoto("Standort", von: app)
        rolle(zu: "staude-Gewöhnliche Haselwurz", in: app)
        XCTAssertTrue(app.buttons["staude-Gewöhnliche Haselwurz"].firstMatch.exists)
        XCTAssertFalse(app.buttons["staude-Scharfer Mauerpfeffer"].firstMatch.exists)
    }

    @MainActor
    func testKombinationAnlegen() throws {
        let app = starteApp()
        bereich("Garten", in: app)
        #if os(iOS)
        if !app.buttons["stauden-oeffnen"].firstMatch.exists { tippe("garten-menue", in: app) }
        #endif
        tippe("stauden-oeffnen", in: app)
        teil("Gestaltung", in: app)
        tippe("mischung-anlegen-leer", in: app)
        tippe("wahl-idee", in: app)
        if !app.buttons["Steingarten"].firstMatch.waitForExistence(timeout: 3) { app.swipeUp(velocity: .slow) }
        tippe("Steingarten", in: app)
        rolle(zu: "wahl-beet", in: app)
        schreibe("4", in: "feld-flaeche", app: app)
        bildschirmfoto("KombinationNeu", von: app)
        tippe("sichern", in: app)
        tippe("mischung-Steingarten", in: app)
        rolle(zu: "staude-hinzufuegen", in: app)
        tippe("staude-hinzufuegen", in: app)
        XCTAssertTrue(app.buttons["wahl-Scharfer Mauerpfeffer"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("StaudeHinzufuegen", von: app)
        tippe("wahl-Scharfer Mauerpfeffer", in: app)
        schreibe("30", in: "feld-anteil", app: app)
        schreibe("6", in: "feld-dichte", app: app)
        zeigt("aufgerundet 8", in: app)
        bildschirmfoto("StueckzahlRechnen", von: app)
        tippe("sichern", in: app)
        // Die Zeile steht oben; auf dem iPad quer rollt `rolle` erst ans Ende und kommt nicht weit genug zurück.
        let zeile = app.buttons["teil-Scharfer Mauerpfeffer"].firstMatch
        for _ in 0..<10 where !zeile.exists || !zeile.isHittable { app.swipeDown() }
        rolle(zu: "teil-Scharfer Mauerpfeffer", in: app)
        XCTAssertTrue(app.buttons["teil-Scharfer Mauerpfeffer"].firstMatch.label.contains("8 Stück"))
        tippe("teil-Scharfer Mauerpfeffer", in: app)
        rolle(zu: "teil-entfernen", in: app)
        tippe("teil-entfernen", in: app)
        XCTAssertTrue(app.buttons["teil-Scharfer Mauerpfeffer"].firstMatch.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testKombinationAufDieWunschliste() throws {
        let app = starteApp(stauden: true)
        staudenOeffnen("Gestaltung", in: app)
        tippe("mischung-Unter dem Apfelbaum", in: app)
        XCTAssertTrue(app.buttons["bearbeiten"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Kombination", von: app)
        app.swipeUp()
        bildschirmfoto("KombinationBluete", von: app)
        rolle(zu: "mischung-kopieren", in: app)
        bildschirmfoto("KombinationFarben", von: app)
        tippe("mischung-wuenschen", in: app)
        XCTAssertTrue(app.switches["wunsch-wahl-Große Sterndolde"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("WuenscheAuswaehlen", von: app)
        tippe("sichern", in: app)
        rolle(zu: "mischung-loeschen", in: app)
        tippe("mischung-loeschen", in: app)
        tippe("Löschen", in: app)
        teil("Gestaltung", in: app)
        zeigt("Noch keine Kombination", in: app)
        bereich("Pflanzen", in: app)
        teil("Wünsche", in: app)
        rolle(zu: "wunsch-Große Sterndolde", in: app)
        XCTAssertTrue(app.buttons["wunsch-Große Sterndolde"].firstMatch.exists)
    }

    @MainActor
    func testBarrierefreiheitStauden() throws {
        continueAfterFailure = true
        let app = starteApp(stauden: true)
        staudenOeffnen("Blüte", in: app)
        for name in ["Blüte", "Standort", "Gestaltung"] {
            teil(name, in: app)
            pruefeBarrierefreiheit(name, in: app)
        }
        tippe("mischung-anlegen", in: app)
        pruefeBarrierefreiheit("Neue Kombination", in: app, fenster: true)
        tippe("Abbrechen", in: app)
        tippe("mischung-Unter dem Apfelbaum", in: app)
        pruefeBarrierefreiheit("Kombination", in: app)
        rolle(zu: "staude-hinzufuegen", in: app)
        tippe("staude-hinzufuegen", in: app)
        pruefeBarrierefreiheit("Pflanze hinzufügen", in: app, fenster: true)
    }

    // MARK: Bestimmung per Foto, Etappe MG6

    /// Öffnet die Bestimmung; die Test-App legt zwei gemalte Bilder hinein.
    @MainActor
    private func bestimmungOeffnen(schluessel: String, in app: XCUIApplication) {
        bereich("Pflanzen", in: app)
        tippe("pflanze-bestimmen", in: app)
        XCTAssertTrue(app.buttons["foto-entfernen-2"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["bestimmung-senden"].firstMatch.exists)     // ohne Schlüssel geht nichts hinaus
        let feld = app.secureTextFields["plantnet-schluessel-feld"].firstMatch
        bildschirmfoto("BestimmungFotos", von: app)
        for _ in 0..<5 where !feld.exists || !feld.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(feld.exists)
        bildschirmfoto("BestimmungSchluessel", von: app)
        feld.tap()
        feld.typeText(schluessel + "\n")                                         // die Eingabetaste speichert
    }

    @MainActor
    func testPflanzePerFotoBestimmen() throws {
        let app = starteApp(beispiel: true)
        bestimmungOeffnen(schluessel: "erfunden", in: app)
        zeigt("2 Fotos", in: app)
        XCTAssertFalse(app.buttons["bestimmung-Exemplum majus"].firstMatch.exists)   // erst nach dem Tippen
        bildschirmfoto("BestimmungSenden", von: app)
        rolle(zu: "bestimmung-senden", in: app)
        tippe("bestimmung-senden", in: app)
        zeigt("Iss nichts", in: app)
        bildschirmfoto("BestimmungVorschlaege", von: app)

        rolle(zu: "bestimmung-Digitalis purpurea", in: app)
        tippe("bestimmung-Digitalis purpurea", in: app)
        zeigt("Mittleres Vergiftungsrisiko", in: app)
        bildschirmfoto("BestimmungGiftig", von: app)
        rolle(zu: "bestimmung-wuenschen", in: app)
        tippe("bestimmung-wuenschen", in: app)
        XCTAssertEqual(app.textFields["feld-name"].firstMatch.value as? String, "Roter Fingerhut")
        tippe("sichern", in: app)
        zeigt("Steht jetzt auf der Wunschliste", in: app)
        #if os(iOS)
        app.navigationBars["Roter Fingerhut"].buttons.firstMatch.tap()
        #else
        app.buttons["Per Foto bestimmen"].firstMatch.tap()
        #endif

        tippe("bestimmung-Exemplum majus", in: app)
        rolle(zu: "bestimmung-anlegen", in: app)
        tippe("bestimmung-anlegen", in: app)
        XCTAssertTrue(app.textFields["feld-name"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["feld-botanisch"].firstMatch.value as? String, "Exemplum majus")
        tippe("sichern", in: app)
        zeigt("Steht jetzt in der Bibliothek", in: app)
        rolle(zu: "bestimmung-pflanzen", in: app)
        tippe("bestimmung-pflanzen", in: app)
        XCTAssertEqual(app.textFields["feld-name"].firstMatch.value as? String, "Musterkresse")
        tippe("sichern", in: app)
        zeigt("Steht jetzt unter", in: app)
        bildschirmfoto("BestimmungUebernommen", von: app)
        rolle(zu: "bestimmung-steckbrief", in: app)                             // der neue Steckbrief ist zugeordnet
        XCTAssertTrue(app.buttons["bestimmung-steckbrief"].firstMatch.exists)
        #if os(iOS)
        app.navigationBars["Musterkresse"].buttons.firstMatch.tap()
        #else
        app.buttons["Per Foto bestimmen"].firstMatch.tap()
        #endif
        tippe("bestimmung-schliessen", in: app)
        XCTAssertTrue(app.buttons["pflanze-Musterkresse"].firstMatch.waitForExistence(timeout: 5))
        teil("Wünsche", in: app)
        XCTAssertTrue(app.buttons["wunsch-Roter Fingerhut"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testFalscherSchluesselLaesstSichErsetzen() throws {
        let app = starteApp()
        bestimmungOeffnen(schluessel: "falsch", in: app)
        rolle(zu: "bestimmung-senden", in: app)
        tippe("bestimmung-senden", in: app)
        zeigt("nimmt den Zugangsschlüssel nicht an", in: app)
        bildschirmfoto("BestimmungAbgelehnt", von: app)
        rolle(zu: "plantnet-schluessel-entfernen", in: app)
        tippe("plantnet-schluessel-entfernen", in: app)
        tippe("Entfernen", in: app)
        XCTAssertTrue(app.buttons["plantnet-schluessel-entfernen"].firstMatch.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["bestimmung-senden"].firstMatch.exists)
    }

    @MainActor
    func testBestimmungIstBarrierefrei() throws {
        continueAfterFailure = true
        let app = starteApp()
        bestimmungOeffnen(schluessel: "erfunden", in: app)
        pruefeBarrierefreiheit("Bestimmung", in: app, fenster: true)
        rolle(zu: "bestimmung-senden", in: app)
        tippe("bestimmung-senden", in: app)
        XCTAssertTrue(app.buttons["bestimmung-Exemplum majus"].firstMatch.waitForExistence(timeout: 5))
        pruefeBarrierefreiheit("Vorschläge", in: app, fenster: true)
    }

    @MainActor
    func testGartenMitBereichenUndArchiv() throws {
        let app = starteApp(beispiel: true)
        bereich("Garten", in: app)
        XCTAssertTrue(app.buttons["garten-Balkon"].firstMatch.waitForExistence(timeout: 10))
        bildschirmfoto("Gaerten", von: app)
        tippe("garten-Hausgarten", in: app)
        XCTAssertTrue(app.buttons["bereich-Kompost"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Garten", von: app)
        tippe("bereich-Nutzgarten", in: app)
        tippe("beet-Hochbeet Süd", in: app)
        zeigt("Hochbeet, Gemüsebeet", in: app)
        bildschirmfoto("Beet", von: app)
        rolle(zu: "beet-archivieren", in: app)
        tippe("beet-archivieren", in: app)
        bereich("Arbeiten", in: app)                                     // die Arbeit des Beetes ruht
        XCTAssertTrue(app.buttons["arbeit-Jäten"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["arbeit-Hochbeet gießen"].firstMatch.exists)
    }

    @MainActor
    func testBeetAusVorlage() throws {
        let app = starteApp(beispiel: true)
        bereich("Garten", in: app)
        tippe("garten-Balkon", in: app)
        tippe("beet-anlegen", in: app)
        tippe("wahl-vorlage", in: app)
        tippe("Gemüse-Reihenbeet", in: app)
        bildschirmfoto("NeuesBeet", von: app)
        tippe("wahl-typen", in: app)
        bildschirmfoto("Typen", von: app)
        zurueck(in: app)
        tippe("sichern", in: app)
        XCTAssertTrue(app.buttons["beet-Gemüse-Reihenbeet"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testPflanzeSuchenUndBearbeiten() throws {
        let app = starteApp(beispiel: true)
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
        rolle(zu: "sicherung-erstellen", in: app)                                // auf dem iPad steht sie seit MG6 weiter unten
        XCTAssertTrue(app.buttons["sicherung-erstellen"].firstMatch.exists)
        let loeschen = app.buttons["alle-daten-loeschen"].firstMatch
        rolle(zu: "alle-daten-loeschen", in: app)
        loeschen.tap()
        let bestaetigen = app.buttons.matching(NSPredicate(format: "label == 'Alle Daten löschen' AND identifier != 'alle-daten-loeschen'")).firstMatch
        XCTAssertTrue(bestaetigen.waitForExistence(timeout: 5))
        bestaetigen.tap()
        bereich("Garten", in: app)
        XCTAssertTrue(app.staticTexts["Noch kein Garten"].waitForExistence(timeout: 5))
    }

    /// GD1: gesperrt starten, entsperren, App verlassen, mit offenem Eingabefenster zurückkommen.
    @MainActor
    func testSperreVerdecktAuchOffeneEingaben() throws {
        let app = starteApp(beispiel: true, gesperrt: true)
        let entsperren = app.buttons["entsperren"].firstMatch
        XCTAssertTrue(entsperren.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["gesperrt"].exists)
        XCTAssertFalse(app.buttons["arbeit-Hochbeet gießen"].firstMatch.isHittable)
        bildschirmfoto("Gesperrt", von: app)
        entsperren.tap()
        XCTAssertTrue(entsperren.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["arbeit-Hochbeet gießen"].firstMatch.isHittable)
        #if os(iOS)
        tippe("arbeit-anlegen", in: app)
        schreibe("Hecke", in: "feld-titel", app: app)
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.activate()          // der zweite Versuch gelingt im Test von selbst
        let feld = app.textFields["feld-titel"].firstMatch
        XCTAssertTrue(feld.waitForExistence(timeout: 10))
        XCTAssertEqual(feld.value as? String, "Hecke")      // Eingabe ist noch da
        XCTAssertTrue(feld.isHittable)
        #endif
    }

    /// GD1: Ruhezeit, Verbergen, Abstand der Sicherungs-Erinnerung und Schalter der Sperre.
    @MainActor
    func testRuhezeitUndSperreEinstellen() throws {
        let app = starteApp(beispiel: true)
        bereich("Einstellungen", in: app)
        rolle(zu: "sicherung-erstellen", in: app)                                // auf dem iPad steht sie seit MG6 weiter unten
        XCTAssertTrue(app.buttons["sicherung-erstellen"].firstMatch.exists)
        func schalter(_ kennung: String) -> XCUIElement {
            let element = app.switches[kennung].firstMatch
            for _ in 0..<6 where !element.exists || !element.isHittable { app.swipeUp() }
            XCTAssertTrue(element.exists, "\(kennung) fehlt")
            return element
        }
        XCTAssertEqual(schalter("inhalt-verbergen").value as? String, "0")
        XCTAssertEqual(schalter("ruhezeit-schalter").value as? String, "1")
        bildschirmfoto("Ruhezeit", von: app)
        let sperre = schalter("sperre-schalter")
        XCTAssertEqual(sperre.value as? String, "0")
        sperre.switches.firstMatch.exists ? sperre.switches.firstMatch.tap() : sperre.tap()
        let an = expectation(for: NSPredicate(format: "value == '1'"), evaluatedWith: sperre)
        wait(for: [an], timeout: 5)
        bildschirmfoto("Sperre", von: app)
    }

    /// Apples automatische Prüfung; Kontrast, abgeschnittener Text und Dynamic Type sind nur Hinweise (D083).
    @MainActor
    func testBarrierefreiheitAllerBereiche() throws {
        continueAfterFailure = true
        let app = starteApp(beispiel: true)
        XCTAssertTrue(app.buttons["arbeit-Hochbeet gießen"].firstMatch.waitForExistence(timeout: 10))
        for name in ["Arbeiten", "Garten", "Pflanzen", "Ernte", "Einstellungen"] {
            bereich(name, in: app)
            pruefeBarrierefreiheit(name, in: app)
        }
    }

    /// - Parameter fenster: Auf dem iPad meldet die Prüfung sonst den abgedunkelten Text hinter dem Fenster (ohne Element);
    ///   er ist dort zu Recht nicht erreichbar.
    @MainActor
    private func pruefeBarrierefreiheit(_ name: String, in app: XCUIApplication, fenster: Bool = false) {
        sleep(1)
        do {
            try app.performAccessibilityAudit { fund in
                let element = fund.element.map { "„\($0.label)“ [\($0.identifier)]" } ?? "–"
                let text = "Barrierefreiheit (\(name)): \(fund.compactDescription) – \(element)"
                #if os(iOS)
                let nurHinweis: XCUIAccessibilityAuditType = [.contrast, .textClipped, .dynamicType]
                #else
                let nurHinweis: XCUIAccessibilityAuditType = [.contrast]
                #endif
                let hintergrund = fenster && fund.element == nil && fund.auditType == .elementDetection
                if hintergrund || nurHinweis.contains(fund.auditType) { print("HINWEIS " + text) } else {
                    XCTFail(text)
                    self.bildschirmfoto("Befund-\(name)", von: app)          // zeigt, wo der Text steht, wenn Apple kein Element nennt
                }
                return true
            }
        } catch { XCTFail("Prüfung (\(name)) lief nicht: \(error)") }
    }

    // MARK: Pflanzengesundheit und Gartentagebuch, Etappe MG12

    @MainActor
    private func themaOeffnen(_ kennung: String, titel: String, in app: XCUIApplication) {
        bereich("Garten", in: app)
        for _ in 0..<4 where app.buttons["BackButton"].firstMatch.exists { zurueck(in: app) }
        rolle(zu: kennung, in: app)
        #if os(iOS)
        if !app.buttons[kennung].firstMatch.exists { tippe("garten-menue", in: app) }
        #endif
        tippe(kennung, in: app)
        XCTAssertTrue(app.navigationBars[titel].waitForExistence(timeout: 5), "\(titel) öffnet nicht")
    }

    @MainActor
    private func schalter(_ kennung: String, in app: XCUIApplication) -> XCUIElement {
        let element = app.switches[kennung].firstMatch
        _ = element.waitForExistence(timeout: 3)
        for _ in 0..<8 where !element.exists || !element.isHittable { app.swipeUp(velocity: .slow) }
        for _ in 0..<8 where !element.exists || !element.isHittable { app.swipeDown(velocity: .slow) }
        XCTAssertTrue(element.exists, "\(kennung) fehlt")
        return element
    }

    @MainActor
    private func schalte(_ kennung: String, in app: XCUIApplication) {
        #if os(iOS)
        if app.keyboards.firstMatch.exists { app.typeText("\n"); sleep(1) }      // die Tastatur verdeckt auf dem iPad sonst den ersten Tipp
        #endif
        let element = schalter(kennung, in: app)
        let vorher = element.value as? String
        element.switches.firstMatch.exists ? element.switches.firstMatch.tap() : element.tap()
        sleep(1)
        // Auf dem iPad mit Tastatur kam der erste Tipp manchmal nicht an: dann direkt auf den Schalter rechts.
        if element.value as? String == vorher { element.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap(); sleep(1) }
        XCTAssertNotEqual(element.value as? String, vorher, "\(kennung) schaltet nicht")
    }

    @MainActor
    private func waehle(_ text: String, in picker: String, app: XCUIApplication) {
        rolle(zu: picker, in: app)
        tippe(picker, in: app)
        if !app.buttons[text].firstMatch.waitForExistence(timeout: 3) { app.swipeUp(velocity: .slow) }
        tippe(text, in: app)
    }

    @MainActor
    func testGesundheitsfallAnlegenUndAbschliessen() throws {
        let app = starteApp(beispiel: true)
        themaOeffnen("gesundheit-oeffnen", titel: "Pflanzengesundheit", in: app)
        zeigt("Noch kein Gesundheitsfall", in: app)
        tippe("fall-anlegen", in: app)
        schreibe("Weißer Belag", in: "feld-titel", app: app)
        waehle("Tomate · Hochbeet Süd", in: "wahl-pflanze", app: app)
        tippe("sichern", in: app)
        tippe("fall-Weißer Belag", in: app)
        zeigt("Tomate · Hochbeet Süd", in: app)
        tippe("beobachtung-eintragen", in: app)
        schalte("symptom-belag", in: app)
        waehle("Ein Teil der Pflanze", in: "wahl-ausbreitung", app: app)
        tippe("sichern", in: app)
        zeigt("Weißer oder grauer Belag · Ein Teil der Pflanze", in: app)
        rolle(zu: "aehnlich-echter-mehltau", in: app)
        tippe("aehnlich-echter-mehltau", in: app)
        zeigt("mehlartiger Belag", in: app)
        let quelle = app.descendants(matching: .any)["schadbild-quelle"].firstMatch
        for _ in 0..<8 where !quelle.exists || !quelle.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(quelle.exists, "Quelle fehlt")
        bildschirmfoto("Schadbild", von: app)
        rolle(zu: "schadbild-uebernehmen", in: app)
        tippe("schadbild-uebernehmen", in: app)
        rolle(zu: "verdacht-Echter Mehltau", in: app)
        XCTAssertTrue(app.buttons["verdacht-Echter Mehltau"].firstMatch.exists, "Übernahme aus der Sammlung fehlt")
        let offen = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Die Ursache ist nicht bestätigt")).firstMatch
        let liste = app.collectionViews.containing(.button, identifier: "verdacht-eintragen").firstMatch        // auf dem iPad quer trifft ein Wisch über die ganze App die Seitenleiste
        for _ in 0..<10 where !offen.exists { liste.swipeDown(velocity: .slow) }       // der Hinweis steht oben
        XCTAssertTrue(offen.exists, "Hinweis auf die offene Ursache fehlt")
        rolle(zu: "verdacht-eintragen", in: app)
        tippe("verdacht-eintragen", in: app)
        schreibe("Falscher Mehltau", in: "feld-verdacht", app: app)
        schreibe("Gartenbuch", in: "feld-quelle", app: app)
        tippe("sichern", in: app)
        bildschirmfoto("Gesundheitsfall", von: app)
        rolle(zu: "fall-abschliessen", in: app)
        tippe("fall-abschliessen", in: app)
        waehle("Eingedämmt", in: "wahl-ausgang", app: app)
        tippe("sichern", in: app)
        rolle(zu: "fall-oeffnen", in: app)
        XCTAssertTrue(app.buttons["fall-oeffnen"].firstMatch.exists)
        zurueck(in: app)
        XCTAssertTrue(app.buttons["fall-Weißer Belag"].firstMatch.waitForNonExistence(timeout: 5), "Abgeschlossenes steht unter „Offen“")
        teil("Abgeschlossen", in: app)
        XCTAssertTrue(app.buttons["fall-Weißer Belag"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testPflanzenschutzmittelErstNachPruefung() throws {
        let app = starteApp(tagebuch: true)
        themaOeffnen("gesundheit-oeffnen", titel: "Pflanzengesundheit", in: app)
        tippe("fall-Gelbe Blätter an der Tomate", in: app)
        zeigt("Breitet sich aus", in: app)
        rolle(zu: "massnahme-eintragen", in: app)
        tippe("massnahme-eintragen", in: app)
        waehle("Pflanzenschutzmittel", in: "wahl-massnahme", app: app)
        schreibe("Mittel X", in: "feld-massnahme", app: app)
        XCTAssertFalse(schalter("massnahme-erledigt", in: app).isEnabled, "Erledigt geht schon vor der Prüfung")
        schalte("pruefung-zulassung", in: app)
        schalte("pruefung-etikett", in: app)
        schreibe("7 Tage", in: "feld-wartezeit", app: app)
        XCTAssertTrue(schalter("massnahme-erledigt", in: app).isEnabled)
        bildschirmfoto("Pflanzenschutz", von: app)
        tippe("sichern", in: app)
        rolle(zu: "massnahme-Mittel X", in: app)
        XCTAssertTrue(app.buttons["massnahme-Mittel X"].firstMatch.exists)
        rolle(zu: "nachkontrolle-planen", in: app)
        tippe("nachkontrolle-planen", in: app)
        tippe("sichern", in: app)
        rolle(zu: "nachkontrolle-arbeit", in: app)
        XCTAssertTrue(app.buttons["nachkontrolle-arbeit"].firstMatch.exists, "Nachkontrolle fehlt bei den Arbeiten")
    }

    @MainActor
    func testTagebuchMitFassungUndPapierkorb() throws {
        let app = starteApp(tagebuch: true)
        themaOeffnen("tagebuch-oeffnen", titel: "Gartentagebuch", in: app)
        zeigt("Heute vor einem Jahr", in: app)
        XCTAssertTrue(app.buttons["eintrag-Beete abgedeckt"].firstMatch.waitForExistence(timeout: 5))
        bildschirmfoto("Chronik", von: app)
        tippe("eintrag-anlegen", in: app)
        schreibe("Rosen geschnitten", in: "feld-titel", app: app)
        schreibe("Rosen, Schnitt", in: "feld-schlagwoerter", app: app)
        tippe("sichern", in: app)
        tippe("eintrag-Rosen geschnitten", in: app)
        zeigt("#Rosen #Schnitt", in: app)
        tippe("bearbeiten", in: app)
        schreibe(", Winter, ", in: "feld-schlagwoerter", app: app)      // die Einfügemarke steht mal vorn, mal hinten
        tippe("sichern", in: app)
        zeigt("#Winter", in: app)
        rolle(zu: "fassungen", in: app)
        tippe("fassungen", in: app)
        zeigt("#Rosen #Schnitt", in: app)
        zurueck(in: app)
        rolle(zu: "eintrag-loeschen", in: app)
        tippe("eintrag-loeschen", in: app)
        XCTAssertTrue(app.buttons["eintrag-Rosen geschnitten"].firstMatch.waitForNonExistence(timeout: 5))
        tippe("tagebuch-menue", in: app)
        tippeMenue("papierkorb-oeffnen", "Papierkorb", in: app)
        let zeile = app.descendants(matching: .any)["papierkorb-Rosen geschnitten"].firstMatch
        XCTAssertTrue(zeile.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["papierkorb-Alter Entwurf"].firstMatch.exists)
        bildschirmfoto("Papierkorb", von: app)
        zeile.swipeRight()
        tippe("Zurückholen", in: app)
        XCTAssertTrue(zeile.waitForNonExistence(timeout: 5))
        zurueck(in: app)
        XCTAssertTrue(app.buttons["eintrag-Rosen geschnitten"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testRueckblickUndExport() throws {
        let app = starteApp(tagebuch: true)
        themaOeffnen("tagebuch-oeffnen", titel: "Gartentagebuch", in: app)
        teil("Rückblick", in: app)
        waehle("Jahr", in: "wahl-zeitraum", app: app)
        let jahr = Calendar.current.component(.year, from: Date())
        zeigt(String(jahr), in: app)
        zeigt("Pflanzengesundheit", in: app)
        bildschirmfoto("Rueckblick", von: app)
        rolle(zu: "rueckblick-uebernehmen", in: app)
        tippe("rueckblick-uebernehmen", in: app)
        zeigt("Aus Mein Garten", in: app)
        tippe("sichern", in: app)
        teil("Chronik", in: app)
        rolle(zu: "eintrag-Rückblick \(jahr)", in: app)
        XCTAssertTrue(app.buttons["eintrag-Rückblick \(jahr)"].firstMatch.exists)
        tippe("tagebuch-menue", in: app)
        tippeMenue("tagebuch-export", "Als Markdown exportieren …", in: app)
        zeigt("schema: meingarten-tagebuch-1", in: app)
        bildschirmfoto("Export", von: app)
        tippe("Schließen", in: app)
    }

    @MainActor
    func testBarrierefreiheitGesundheitUndTagebuch() throws {
        continueAfterFailure = true
        let app = starteApp(tagebuch: true)
        themaOeffnen("gesundheit-oeffnen", titel: "Pflanzengesundheit", in: app)
        pruefeBarrierefreiheit("Gesundheit", in: app)
        tippe("fall-Gelbe Blätter an der Tomate", in: app)
        pruefeBarrierefreiheit("Fall", in: app)
        rolle(zu: "beobachtung-eintragen", in: app)
        tippe("beobachtung-eintragen", in: app)
        pruefeBarrierefreiheit("Beobachtung", in: app, fenster: true)
        tippe("Abbrechen", in: app)
        rolle(zu: "massnahme-eintragen", in: app)
        tippe("massnahme-eintragen", in: app)
        waehle("Pflanzenschutzmittel", in: "wahl-massnahme", app: app)
        pruefeBarrierefreiheit("Maßnahme", in: app, fenster: true)
        tippe("Abbrechen", in: app)
        zurueck(in: app)
        tippe("schadbilder-oeffnen", in: app)
        pruefeBarrierefreiheit("Schadbilder", in: app)
        rolle(zu: "schadbild-apfelschorf", in: app)
        tippe("schadbild-apfelschorf", in: app)
        pruefeBarrierefreiheit("Schadbild", in: app)
        themaOeffnen("tagebuch-oeffnen", titel: "Gartentagebuch", in: app)
        pruefeBarrierefreiheit("Chronik", in: app)
        rolle(zu: "eintrag-Tomaten", in: app)
        tippe("eintrag-Tomaten", in: app)
        pruefeBarrierefreiheit("Eintrag", in: app)
        zurueck(in: app)
        teil("Rückblick", in: app)
        pruefeBarrierefreiheit("Rückblick", in: app)
        tippe("tagebuch-menue", in: app)
        tippeMenue("papierkorb-oeffnen", "Papierkorb", in: app)
        pruefeBarrierefreiheit("Papierkorb", in: app)
    }
}
