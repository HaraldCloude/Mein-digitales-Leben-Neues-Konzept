// Logik-Tests für Gartenarbeiten, Verlauf und Erinnerungen (Etappe MG2). Nur erfundene Daten.

import Foundation
import LifeConnect
import LifeNotify
import LifeTime
import SwiftData
import Testing
@testable import MeinGarten

private let zeit: Zeitangaben = {
    var k = Calendar(identifier: .gregorian)
    k.timeZone = TimeZone(identifier: "Europe/Berlin")!
    return Zeitangaben(kalender: k)
}()

private func tag(_ t: Int, _ monat: Int = 12, jahr: Int = 2026, stunde: Int = 12) -> Date {
    zeit.kalender.date(from: DateComponents(year: jahr, month: monat, day: t, hour: stunde))!
}

@MainActor private func neuerDienst() -> GartenDienst {
    GartenDienst(kontext: ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true).speicher), zeit: zeit)
}

private func entwurf(_ titel: String, am datum: Date, _ rhythmus: ArbeitEntwurf.Rhythmus = .einmalig) -> ArbeitEntwurf {
    var e = ArbeitEntwurf()
    (e.titel, e.faelligAm, e.rhythmus) = (titel, datum, rhythmus)
    return e
}

// MARK: - Eingabe

@Test func titelUndWochentage() {
    var e = ArbeitEntwurf()
    #expect(e.gueltig && e.endgueltigerTitel == "Gießen")               // ohne Titel zählt die Art
    e.art = .sonstiges
    #expect(!e.gueltig)
    e.titel = "Zaun streichen"
    e.rhythmus = .wochentage
    #expect(!e.gueltig)
    e.wochentage = [2]
    #expect(e.gueltig)
}

@MainActor @Test func oeffnenOhneAenderungBehaeltAlles() throws {
    let dienst = neuerDienst()
    var beet = BeetEntwurf()
    beet.name = "Hochbeet"
    let kennung = try dienst.sichern(beet).kennung
    var e = entwurf("Gießen", am: tag(15), .wochen)
    (e.abstand, e.zuordnung, e.erinnern) = (2, .beet(kennung), false)
    let arbeit = try dienst.sichern(e)
    #expect(ArbeitEntwurf(arbeit) == e)
    #expect(arbeit.wofuer == "Hochbeet")
}

// MARK: - Abhaken

@MainActor @Test func abhakenUndRueckgaengig() throws {
    let dienst = neuerDienst()
    let arbeit = try dienst.sichern(entwurf("Gießen", am: tag(10), .tage))
    try dienst.abhaken(arbeit, jetzt: tag(12, stunde: 19))
    #expect(arbeit.faelligAm == tag(15))
    try dienst.abhaken(arbeit, jetzt: tag(15))
    #expect(arbeit.faelligAm == tag(18))
    #expect(arbeit.verlauf.count == 2)

    try dienst.rueckgaengig(try #require(arbeit.verlauf.last))          // nur das letzte Abhaken lässt sich zurücknehmen
    #expect(arbeit.verlauf.count == 2)
    try dienst.rueckgaengig(try #require(arbeit.verlauf.first))
    #expect(arbeit.faelligAm == tag(15))
    #expect(arbeit.verlauf.count == 1)
}

@MainActor @Test func einmaligeArbeitNurNochImVerlauf() throws {
    let dienst = neuerDienst()
    let arbeit = try dienst.sichern(entwurf("Zaun streichen", am: tag(10)))
    try dienst.abhaken(arbeit, jetzt: tag(10))
    #expect(arbeit.abgeschlossen)
    try dienst.rueckgaengig(try #require(arbeit.verlauf.first))
    #expect(!arbeit.abgeschlossen)
}

@MainActor @Test func loeschenBehaeltVerlaufUndArbeiten() throws {
    let dienst = neuerDienst()
    var b = BeetEntwurf(); b.name = "Beet"
    let beet = try dienst.sichern(b)
    var p = PflanzeEntwurf(); p.name = "Rose"
    let pflanze = try dienst.sichern(p)
    var jaeten = entwurf("Jäten", am: tag(10)); jaeten.zuordnung = .beet(beet.kennung)
    var schneiden = entwurf("Schneiden", am: tag(11)); schneiden.zuordnung = .pflanze(pflanze.kennung)
    try dienst.abhaken(dienst.sichern(jaeten), jetzt: tag(10))
    try dienst.sichern(schneiden)
    try dienst.loeschen(beet)
    try dienst.loeschen(pflanze)
    #expect(try dienst.arbeiten().map(\.wofuer) == [nil, nil])
    for arbeit in try dienst.arbeiten() { try dienst.loeschen(arbeit) }
    let verlauf = try dienst.erledigungen()
    #expect(verlauf.map(\.titel) == ["Jäten"])
    #expect(verlauf.first?.wofuer == "Beet")
}

// MARK: - Erinnerungen

private func plan(_ arbeiten: [(String, Date)], jetzt: Date, minuten: Int = 480) -> [GeplanteMitteilung] {
    Erinnerungsplan.berechnen(arbeiten.map { .init(titel: $0.0, faelligAm: $0.1) }, uhrzeitMinuten: minuten, jetzt: jetzt, zeit: zeit)
}

@Test func eineMitteilungAmTagMitAllenFaelligen() {
    let p = plan([("Gießen", tag(15)), ("Jäten", tag(13)), ("Düngen", tag(17))], jetzt: tag(15, stunde: 7))
    #expect(p.count == 30)                                              // jeden Tag höchstens eine
    #expect(p[0].zeitpunkt.day == 15 && p[0].zeitpunkt.hour == 8)
    #expect(p[0].mitteilung.titel == "2 Gartenarbeiten sind fällig")
    #expect(p[0].mitteilung.text == "Jäten, Gießen")
    #expect(p[2].mitteilung.titel == "3 Gartenarbeiten sind fällig")
    #expect(p[0].mitteilung.sprungziel?.absoluteString == "meingarten://arbeiten")
}

@Test func nachDerUhrzeitErstMorgenUndNichtsOhneArbeit() {
    #expect(plan([("Gießen", tag(15))], jetzt: tag(15, stunde: 9)).first?.zeitpunkt.day == 16)
    #expect(plan([], jetzt: tag(15)).isEmpty)
    #expect(plan([("Gießen", tag(20))], jetzt: tag(15)).first?.zeitpunkt.day == 20)
    let abends = plan([("Gießen", tag(15))], jetzt: tag(15), minuten: 19 * 60 + 30)
    #expect(abends.first?.zeitpunkt.day == 15 && abends.first?.zeitpunkt.minute == 30)
}

@Test func ferneTermineUndObergrenze() {
    let fern = plan([("Hecke schneiden", tag(1, 10, jahr: 2027))], jetzt: tag(15))
    #expect(fern.count == 1 && fern[0].zeitpunkt.month == 10)
    let viele = plan((0..<100).map { ("Arbeit \($0)", tag(15).addingTimeInterval(Double($0) * 86_400)) }, jetzt: tag(15))
    #expect(viele.count == Erinnerungsplan.hoechstens)
    #expect(Erinnerungsplan.text(["a", "b", "c", "d", "e"]) == "a, b, c und 2 weitere")
}

@Test func faelligkeitsTexte() {
    #expect(faelligText(tag(15), jetzt: tag(15), zeit: zeit) == "Heute")
    #expect(faelligText(tag(12), jetzt: tag(15), zeit: zeit) == "seit Sa. 12.12.")
    #expect(faelligText(tag(2, 1, jahr: 2027), jetzt: tag(15), zeit: zeit) == "Sa. 02.01.")
    #expect(faelligText(tag(15, jahr: 2027), jetzt: tag(15), zeit: zeit).contains("2027"))
}

// MARK: - Sicherung und Umstellung von MG1

@MainActor @Test func sicherungMitArbeitenUndVerlauf() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    Beispielgarten.anlegen(in: quelle.kontext)
    try quelle.abhaken(quelle.arbeiten()[0], jetzt: tag(15))
    let daten = try GartenSicherung.exportieren(quelle.kontext)
    try GartenSicherung.wiederherstellen(daten, datenVersion: 2, in: ziel.kontext)
    #expect(try GartenSicherung.exportieren(ziel.kontext).count == daten.count)
    #expect(try ziel.arbeiten().count == 3)
    #expect(try ziel.erledigungen().first?.arbeit != nil)
}

@MainActor @Test func alteSicherungOhneArbeiten() throws {
    let dienst = neuerDienst()
    let alt = #"{"beete":[{"kennung":"7E0E7B3C-0D5B-4E0B-9E43-0A6C7D3F1A11","name":"Beet","art":"beet","notiz":"","angelegtAm":"2026-12-15T10:00:00Z"}],"pflanzen":[]}"#
    try GartenSicherung.wiederherstellen(Data(alt.utf8), datenVersion: 1, in: dienst.kontext)
    #expect(try dienst.beete().count == 1)
    #expect(try dienst.beete().first?.garten?.name == "Mein Garten")      // seit MG4 gehört jedes Beet zu einem Garten
    #expect(try dienst.arbeiten().isEmpty)
}

/// Datenmodell, wie es in MG1 gespeichert wurde.
private enum StandMG1 {
    @Model final class Beet {
        var kennung: UUID = UUID()
        var name: String = ""
        var art: String = "beet"
        var groesse: Double?
        var lage: String?
        var notiz: String = ""
        var angelegtAm: Date = Date.now
        @Relationship(deleteRule: .nullify, inverse: \Pflanze.beet) var pflanzen: [Pflanze]?
        init() {}
    }

    @Model final class Pflanze {
        var kennung: UUID = UUID()
        var name: String = ""
        var sorte: String = ""
        var anzahl: Int = 1
        var gepflanztAm: Date?
        var status: String = "aktiv"
        var frostempfindlich: Bool = false
        var notiz: String = ""
        var angelegtAm: Date = Date.now
        var beet: Beet?
        init() {}
    }
}

@MainActor @Test func datenAusMG1BleibenErhalten() throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "GartenMG1-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let datei = ordner.appending(path: "Test.store")
    do {
        let schema = Schema([StandMG1.Beet.self, StandMG1.Pflanze.self], version: Schema.Version(1, 0, 0))
        let kontext = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(
            schema: schema, url: datei, cloudKitDatabase: .none)))
        let beet = StandMG1.Beet(), pflanze = StandMG1.Pflanze()
        kontext.insert(beet)
        kontext.insert(pflanze)
        (beet.name, pflanze.name, pflanze.beet) = ("Altes Beet", "Alte Rose", beet)
        try kontext.save()
    }
    let schema = Schema(versionedSchema: Speicher.EigeneDatenV1.self)
    let dienst = GartenDienst(kontext: ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(
        schema: schema, url: datei, cloudKitDatabase: .none))), zeit: zeit)
    #expect(try dienst.pflanzen().first?.beet?.name == "Altes Beet")
    try dienst.sichern(entwurf("Gießen", am: tag(15)))
    #expect(try dienst.arbeiten().count == 1)
}

// MARK: - Austausch mit Mein Wetter und Mein Leben (Etappe MG3)

private func testAblage() -> OrdnerAblage {
    OrdnerAblage(ordner: FileManager.default.temporaryDirectory.appending(path: "Garten-\(UUID().uuidString)", directoryHint: .isDirectory))
}

@Test func gartenwetterGiltNurHeute() throws {
    let ablage = testAblage()
    #expect(GartenWetter.lesen(OrdnerAblage(ordner: nil)) == .keinZugang)
    #expect(GartenWetter.lesen(ablage, jetzt: tag(15), zeit: zeit) == .nichtAktuell)
    var m = Meldungen(app: .meinWetter, geschriebenAm: tag(15))
    m.garten = [GartenKurzinfo(ort: "B", giessenLiter: 0, begruendung: "nass", frost: "Frost", stand: tag(15, stunde: 7)),
                GartenKurzinfo(ort: "A", giessenLiter: 10, begruendung: "trocken", frost: nil, stand: tag(14, stunde: 20))]
    try ablage.schreiben(m)
    let heute = GartenWetter.lesen(ablage, jetzt: tag(15), zeit: zeit)
    #expect(heute.infos.map(\.ort) == ["B"])
    #expect(heute.frost)
    #expect(GartenWetter.lesen(ablage, jetzt: tag(16), zeit: zeit) == .nichtAktuell)
}

@MainActor @Test func arbeitenAnMeinLebenMelden() throws {
    let dienst = neuerDienst(), ablage = testAblage()
    var b = BeetEntwurf(); b.name = "Hochbeet"
    var giessen = entwurf("Gießen", am: tag(1)); giessen.zuordnung = .beet(try dienst.sichern(b).kennung)   // lange überfällig
    try dienst.sichern(giessen)
    try dienst.sichern(entwurf("Jäten", am: tag(20)))
    try dienst.sichern(entwurf("Hecke", am: tag(1, 3, jahr: 2027)))                                         // zu weit weg
    try dienst.abhaken(dienst.sichern(entwurf("Fertig", am: tag(15))), jetzt: tag(15))
    Aufgabenmeldung.melden(Aufgabenmeldung.aufgaben(try dienst.arbeiten(), jetzt: tag(15), zeit: zeit), ablage: ablage, jetzt: tag(15))
    let datei = try #require(ablage.lesenAlle().first)
    #expect(datei.appNummer == "A02")
    #expect(datei.aufgaben.map(\.titel) == ["Gießen (Hochbeet)", "Jäten"])
    #expect(datei.aufgaben.first?.sprungziel?.adresse?.absoluteString == "meingarten://arbeiten")
}

/// Im Ordner der App-Gruppe läge die Datei neben der gleichnamigen von Mein Wetter (D106).
@Test func speicherLiegtNichtInDerAppGruppe() {
    let pfad = Speicher.konfiguration(fluechtig: false).url.path()
    #expect(pfad.hasPrefix(URL.applicationSupportDirectory.path()))
    #expect(!pfad.contains("AppGroup") && !pfad.contains("Group%20Containers"))
}
