// Logik-Tests für Kalender, eigene Termine, Ferien und Sicherung (Etappe ML3). Nur erfundene Daten.

import Foundation
import LifeConnect
import LifeTime
import SwiftData
import Testing
@testable import MeinLeben

private let zeit: Zeitangaben = {
    var k = Calendar(identifier: .gregorian)
    k.timeZone = TimeZone(identifier: "Europe/Berlin")!
    return Zeitangaben(kalender: k)
}()

private func am(_ tag: Int, _ monat: Int = 12, _ jahr: Int = 2026, stunde: Int = 0, minute: Int = 0) -> Date {
    zeit.kalender.date(from: DateComponents(year: jahr, month: monat, day: tag, hour: stunde, minute: minute))!
}

@MainActor private func neuerDienst() -> TerminDienst {
    TerminDienst(kontext: ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true).speicher), zeit: zeit)
}

private func entwurf(_ titel: String, _ beginn: Date, _ ende: Date, ganztaegig: Bool = false, _ wiederholung: Wiederholung = .einmalig) -> TerminEntwurf {
    var e = TerminEntwurf(tag: beginn, jetzt: beginn, kalender: zeit.kalender)
    (e.titel, e.beginn, e.ende, e.ganztaegig) = (titel, beginn, ende, ganztaegig)
    e.takt.wiederholung = wiederholung
    return e
}

/// „15.12. Titel“ je Eintrag und Tag.
@MainActor private func tage(_ dienst: TerminDienst, von: Date, anzahl: Int) throws -> [String] {
    let tage = Kalenderraster.tage(ab: von, anzahl: anzahl, zeit.kalender)
    let jeTag = Kalenderdaten(eigene: try dienst.termine(), feiertage: false, zeit: zeit).jeTag(tage)
    return tage.flatMap { tag in (jeTag[tag] ?? []).map { "\(zeit.datumKurz(tag)) \($0.titel)" } }
}

@Test func entwurfPrueftZeitUndTitel() {
    var e = entwurf("Friseur", am(15, stunde: 10), am(15, stunde: 9))
    #expect(!e.gueltig(zeit.kalender))
    e.ganztaegig = true                                                     // derselbe Tag genügt
    #expect(e.gueltig(zeit.kalender))
    e.titel = "  "
    #expect(!e.gueltig(zeit.kalender))
    e = entwurf("Kurs", am(15, stunde: 9), am(15, stunde: 10), .wochen(1))
    (e.mitSerienende, e.serienende) = (true, am(14))
    #expect(!e.gueltig(zeit.kalender))
}

@MainActor @Test func mehrtaegigeUndNaechtlicheTermine() throws {
    let dienst = neuerDienst()
    try dienst.sichern(entwurf("Reise", am(18, stunde: 15), am(20, stunde: 9), ganztaegig: true))
    try dienst.sichern(entwurf("Nachtdienst", am(16, stunde: 22), am(17, stunde: 6)))
    try dienst.sichern(entwurf("Bis Mitternacht", am(15, stunde: 20), am(16)))
    #expect(try tage(dienst, von: am(14), anzahl: 8) == ["15.12. Bis Mitternacht", "16.12. Nachtdienst", "17.12. Nachtdienst",
                                                         "18.12. Reise", "19.12. Reise", "20.12. Reise"])
    // Auch wenn das Fenster mitten im Termin beginnt.
    #expect(try tage(dienst, von: am(20), anzahl: 1) == ["20.12. Reise"])
}

@MainActor @Test func serieEinzelnAbHierUndGanzAendern() throws {
    let dienst = neuerDienst()
    let kurs = try dienst.sichern(entwurf("Kurs", am(1, stunde: 19), am(1, stunde: 20), .wochen(1)))
    // Nur der 8. wird verschoben.
    var e = TerminEntwurf(kurs, vorkommen: am(8, stunde: 19), kalender: zeit.kalender)
    (e.titel, e.beginn, e.ende) = ("Kurs verlegt", am(9, stunde: 19), am(9, stunde: 20))
    try dienst.sichern(e, in: kurs, umfang: .nurDieser, vorkommen: am(8, stunde: 19))
    #expect(try tage(dienst, von: am(1), anzahl: 31) == ["01.12. Kurs", "09.12. Kurs verlegt", "15.12. Kurs", "22.12. Kurs", "29.12. Kurs"])
    // Ab dem 22. neuer Name.
    e = TerminEntwurf(kurs, vorkommen: am(22, stunde: 19), kalender: zeit.kalender)
    e.titel = "Kurs 2"
    let neu = try dienst.sichern(e, in: kurs, umfang: .abHier, vorkommen: am(22, stunde: 19))
    #expect(neu.kennung != kurs.kennung)
    #expect(try tage(dienst, von: am(15), anzahl: 17) == ["15.12. Kurs", "22.12. Kurs 2", "29.12. Kurs 2"])
    // Die ganze erste Serie, auch über „ab hier“ am ersten Termin.
    e = TerminEntwurf(kurs, kalender: zeit.kalender)
    e.titel = "Alt"
    try dienst.sichern(e, in: kurs, umfang: .abHier, vorkommen: am(1, stunde: 19))
    #expect(try dienst.termine().count == 3)
    #expect(try tage(dienst, von: am(1), anzahl: 16) == ["01.12. Alt", "09.12. Kurs verlegt", "15.12. Alt"])
}

@MainActor @Test func serieLoeschen() throws {
    let dienst = neuerDienst()
    let serie = try dienst.sichern(entwurf("Yoga", am(14, stunde: 8), am(14, stunde: 9), .tage(1)))
    try dienst.loeschen(serie, umfang: .nurDieser, vorkommen: am(15, stunde: 8))
    try dienst.loeschen(serie, umfang: .abHier, vorkommen: am(17, stunde: 8))
    #expect(try tage(dienst, von: am(14), anzahl: 10) == ["14.12. Yoga", "16.12. Yoga"])
    try dienst.loeschen(serie, umfang: .abHier, vorkommen: am(14, stunde: 8))
    #expect(try dienst.termine().isEmpty)
}

@MainActor @Test func festeWochentageBeginnenAmErstenGewaehltenTag() throws {
    let dienst = neuerDienst()
    // Dienstag gewählt, Serie montags und donnerstags
    let termin = try dienst.sichern(entwurf("Sport", am(15, stunde: 18), am(15, stunde: 19), .wochentage([2, 5])))
    #expect(termin.beginn == am(17, stunde: 18))
    #expect(termin.ende == am(17, stunde: 19))
}

@MainActor @Test func kalenderFuehrtAllesZusammen() throws {
    let feiertag = Termin(kennung: "x", titel: "Neujahrstag", beginn: am(1, 1, 2027), ende: am(2, 1, 2027), ganztaegig: true)
    let arzt = Termin(kennung: "y", titel: "Zahnarzt", beginn: am(1, 1, 2027, stunde: 9), ende: am(1, 1, 2027, stunde: 10), ganztaegig: false)
    let aufgabe = Aufgabe()
    (aufgabe.titel, aufgabe.faelligAm) = ("Belege", am(1, 1, 2027, stunde: 12))
    let daten = Kalenderdaten(apple: [feiertag, arzt], aufgaben: [aufgabe],
                              ferien: [Schulferien(land: .thueringen, name: "Weihnachtsferien", erster: "2026-12-23", letzter: "2027-01-02")], zeit: zeit)
    let jeTag = daten.jeTag([am(1, 1, 2027), am(2, 1, 2027), am(3, 1, 2027)])
    #expect(jeTag[am(1, 1, 2027)]?.map(\.titel) == ["Neujahr", "Weihnachtsferien Thüringen", "Belege", "Zahnarzt"])      // kein doppelter Feiertag
    #expect(jeTag[am(2, 1, 2027)]?.map(\.titel) == ["Weihnachtsferien Thüringen"])
    #expect(jeTag[am(3, 1, 2027)] == [])
    #expect(!Kalenderdaten.gleicherFeiertag("Karfreitag", "Geburtstag Musterfrau"))
    #expect(Kalenderdaten.gleicherFeiertag("1. Weihnachtsfeiertag", "1. Weihnachtstag"))
}

@Test func monatsrasterBeginntMontags() {
    let wochen = Kalenderraster.wochen(monat: am(15), zeit.kalender)
    #expect(wochen.count == 5)
    #expect(wochen.first?.first == am(30, 11))
    #expect(wochen.last?.last == am(3, 1, 2027))
    #expect(wochen.map { zeit.kalenderwoche($0[0]) } == [49, 50, 51, 52, 53])
}

@Test func ueberschneidungenStehenNebeneinander() {
    typealias P = Kalenderraster.Platz
    let h = { am(15, stunde: $0) }
    #expect(Kalenderraster.spalten([(h(9), h(11)), (h(10), h(12)), (h(11), h(13)), (h(14), h(15))])
        == [P(spalte: 0, spalten: 2), P(spalte: 1, spalten: 2), P(spalte: 0, spalten: 2), P(spalte: 0, spalten: 1)])
}

// MARK: - Ferien

private actor Zaehler {
    var laender: [Bundesland] = []
    func merke(_ land: Bundesland) { laender.append(land) }
}

private struct ZaehlAnbieter: Ferienanbieter {
    let zaehler: Zaehler
    func ferien(_ land: Bundesland, abJahr jahr: Int) async throws(WetterFehler) -> [Schulferien] {
        await zaehler.merke(land)
        if land == .bayern { throw .keineVerbindung }
        return [Schulferien(land: land, name: "Musterferien", erster: "\(jahr)-12-20", letzter: "\(jahr)-12-31")]
    }
}

@MainActor @Test func ferienNurAufWunschUndHoechstensDreiLaender() async throws {
    let name = "KalenderTests-\(UUID().uuidString)"
    let speicher = try #require(UserDefaults(suiteName: name))
    defer { speicher.removePersistentDomain(forName: name) }
    let zaehler = Zaehler()
    let wahl = KalenderEinstellungen(speicher: speicher, anbieter: ZaehlAnbieter(zaehler: zaehler))
    await wahl.ferienLaden(jetzt: am(15))
    #expect(await zaehler.laender.isEmpty)                                  // anfangs aus: keine Abfrage
    for land in [Bundesland.thueringen, .bayern, .sachsen, .hessen] { wahl.schalte(land) }
    #expect(wahl.werte.laender == [.thueringen, .bayern, .sachsen])
    await wahl.ferienLaden(jetzt: am(15))
    #expect(wahl.ferien.map(\.land) == [.thueringen, .sachsen])
    #expect(wahl.nichtGeladen == [.bayern])
    wahl.schalte(.bayern)
    // Gespeichert: ein neuer Start fragt erst nach 30 Tagen oder im neuen Jahr wieder.
    let neu = KalenderEinstellungen(speicher: speicher, anbieter: ZaehlAnbieter(zaehler: zaehler))
    #expect(neu.ferien.count == 2)
    await neu.ferienLaden(jetzt: am(20))
    #expect(await zaehler.laender.count == 3)
    await neu.ferienLaden(jetzt: am(2, 1, 2027))
    #expect(await zaehler.laender.count == 5)
    neu.allesZuruecksetzen()
    #expect(KalenderEinstellungen(speicher: speicher, anbieter: BeispielFerien()).werte == KalenderEinstellungen.Werte())
}

// MARK: - Sicherung

@MainActor @Test func sicherungMitTerminenUndAlteOhne() throws {
    let dienst = neuerDienst()
    var e = entwurf("Kurs", am(1, stunde: 19), am(1, stunde: 20), .wochen(1))
    (e.ort, e.mitSerienende, e.serienende) = ("Saal", true, am(29))
    let kurs = try dienst.sichern(e)
    try dienst.loeschen(kurs, umfang: .nurDieser, vorkommen: am(8, stunde: 19))
    let daten = try LebenSicherung.exportieren(dienst.kontext)

    let ziel = neuerDienst()
    try LebenSicherung.wiederherstellen(daten, datenVersion: LebenSicherung.datenVersion, in: ziel.kontext)
    #expect(try tage(ziel, von: am(1), anzahl: 31) == ["01.12. Kurs", "15.12. Kurs", "22.12. Kurs", "29.12. Kurs"])
    #expect(try ziel.termine().first?.ort == "Saal")

    // Sicherung aus ML2 (Version 1) kennt keine Termine und bleibt lesbar.
    var inhalt = try #require(try JSONSerialization.jsonObject(with: daten) as? [String: Any])
    #expect(inhalt.removeValue(forKey: "termine") != nil)
    try LebenSicherung.wiederherstellen(JSONSerialization.data(withJSONObject: inhalt), datenVersion: 1, in: ziel.kontext)
    #expect(try ziel.termine().isEmpty)
}

/// Ein Speicher aus ML2 (ohne Termine) lässt sich mit ML3 öffnen und behält seine Aufgaben.
@MainActor @Test func speicherAusML2BleibtErhalten() throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "ML2-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let datei = ordner.appending(path: "EigeneDaten.store")
    do {
        let alt = Schema([Aufgabe.self, Abschluss.self, Aufgabenvorlage.self])
        let speicher = try ModelContainer(for: alt, configurations: ModelConfiguration(schema: alt, url: datei, cloudKitDatabase: .none))
        _ = try AufgabenDienst(kontext: speicher.mainContext, zeit: zeit).sichern(AufgabeEntwurf(titel: "Alt", faelligAm: nil))
    }
    let neu = Schema(versionedSchema: Speicher.EigeneDatenV1.self)
    let speicher = try ModelContainer(for: neu, configurations: ModelConfiguration(schema: neu, url: datei, cloudKitDatabase: .none))
    #expect(try speicher.mainContext.fetch(FetchDescriptor<Aufgabe>()).map(\.titel) == ["Alt"])
    try TerminDienst(kontext: speicher.mainContext, zeit: zeit).sichern(entwurf("Neu", am(1), am(2)))
}
