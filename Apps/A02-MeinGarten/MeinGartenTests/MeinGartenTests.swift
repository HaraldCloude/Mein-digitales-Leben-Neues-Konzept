// Logik-Tests für Mein Garten (Swift Testing), Etappe MG1. Nur erfundene Daten, nur Arbeitsspeicher.

import Foundation
import LifeBackup
import SwiftData
import Testing
@testable import MeinGarten

@MainActor private func neuerKontext() -> ModelContext {
    ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true).speicher)
}

private func beetEntwurf(_ name: String) -> BeetEntwurf {
    var e = BeetEntwurf()
    (e.name, e.typen, e.groesse, e.lage, e.notiz) = (name, [.hochbeet], "2,5", .sonne, "Neue Erde im Frühjahr")
    return e
}

private func pflanzeEntwurf(_ name: String, beet: UUID? = nil) -> PflanzeEntwurf {
    var e = PflanzeEntwurf(beet: beet)
    (e.name, e.sorte, e.anzahl, e.frostempfindlich) = (name, "Roma", "3", true)
    (e.gepflanzt, e.gepflanztAm) = (true, Date(timeIntervalSince1970: 1_778_000_000))
    return e
}

// MARK: - Eingabe

@Test(arguments: [("2,5", 2.5), ("2.5", 2.5), (" 12 ", 12), ("1.250,75", 1250.75)])
func zahlenLesen(text: String, zahl: Double) { #expect(Zahleneingabe.lesen(text) == zahl) }

@Test(arguments: ["", "abc", "2,5,5", "nan", "inf"])
func ungueltigeZahlen(text: String) { #expect(Zahleneingabe.lesen(text) == nil) }

@Test func zahlenSchreiben() {
    #expect(Zahleneingabe.text(2.5) == "2,5")
    #expect(Zahleneingabe.text(1250) == "1250")
}

@Test func pflichtfelderUndGrenzen() {
    var beet = BeetEntwurf()
    #expect(!beet.gueltig)
    beet.name = "   "
    #expect(!beet.gueltig)
    beet.name = "Beet"
    #expect(beet.gueltig)                       // Größe ist freiwillig
    for falsch in ["0", "-1", "zwei"] { beet.groesse = falsch; #expect(!beet.gueltig) }

    var pflanze = PflanzeEntwurf()
    pflanze.name = "Tomate"
    #expect(pflanze.gueltig)
    for falsch in ["", "0", "-2", "1,5", "100000"] { pflanze.anzahl = falsch; #expect(!pflanze.gueltig) }
}

// MARK: - Anlegen, ändern, löschen

@MainActor @Test func beetMitPflanzeAnlegenUndAendern() throws {
    let dienst = GartenDienst(kontext: neuerKontext())
    let beet = try dienst.sichern(beetEntwurf(" Hochbeet Süd "))
    let pflanze = try dienst.sichern(pflanzeEntwurf("Tomate", beet: beet.kennung))
    #expect(beet.name == "Hochbeet Süd")
    #expect(beet.beschreibung == "Hochbeet · 2,5 m² · Sonne")
    #expect(beet.aktivePflanzen.map(\.name) == ["Tomate"])

    var entwurf = PflanzeEntwurf(pflanze)
    #expect(entwurf == pflanzeEntwurf("Tomate", beet: beet.kennung))    // nichts geht beim Öffnen verloren
    entwurf.status = .abgeerntet
    entwurf.gepflanzt = false
    try dienst.sichern(entwurf, in: pflanze)
    #expect(try dienst.pflanzen().count == 1)                          // geändert, nicht doppelt
    #expect(pflanze.gepflanztAm == nil)
    #expect(beet.aktivePflanzen.isEmpty)
}

@MainActor @Test func beetLoeschenBehaeltPflanzen() throws {
    let dienst = GartenDienst(kontext: neuerKontext())
    let beet = try dienst.sichern(beetEntwurf("Beet"))
    try dienst.sichern(pflanzeEntwurf("Tomate", beet: beet.kennung))
    try dienst.loeschen(beet)
    #expect(try dienst.beete().isEmpty)
    #expect(try dienst.pflanzen().map(\.name) == ["Tomate"])
    #expect(try dienst.pflanzen().first?.beet == nil)
}

@MainActor @Test func suche() throws {
    let dienst = GartenDienst(kontext: neuerKontext())
    let beet = try dienst.sichern(beetEntwurf("Kräuterbeet"))
    let pflanze = try dienst.sichern(pflanzeEntwurf("Tomate", beet: beet.kennung))
    for treffer in ["", "toma", "ROMA", "kräuter", "krauter"] { #expect(pflanze.passt(zu: treffer)) }
    #expect(!pflanze.passt(zu: "Gurke"))
}

/// Echte Datei auf dem Gerät: Nach einem Neustart ist alles noch da.
@MainActor @Test func datenBleibenNachNeustart() throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "Garten-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: ordner) }
    func oeffnen() throws -> ModelContext {
        let schema = Schema(versionedSchema: Speicher.EigeneDatenV1.self)
        return ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(
            schema: schema, url: ordner.appending(path: "Test.store"), cloudKitDatabase: .none)))
    }
    do {
        let dienst = GartenDienst(kontext: try oeffnen())
        let beet = try dienst.sichern(beetEntwurf("Beet"))
        try dienst.sichern(pflanzeEntwurf("Tomate", beet: beet.kennung))
    }
    #expect(try GartenDienst(kontext: oeffnen()).pflanzen().first?.beet?.name == "Beet")
}

// MARK: - Sicherung

@MainActor @Test func sicherungVerschluesseltHinUndZurueck() throws {
    let quelle = neuerKontext(), ziel = neuerKontext()
    let dienst = GartenDienst(kontext: quelle)
    let beet = try dienst.sichern(beetEntwurf("Hochbeet"))
    try dienst.sichern(pflanzeEntwurf("Tomate", beet: beet.kennung))
    try dienst.sichern(pflanzeEntwurf("Apfelbaum"))
    let datei = try Sicherungsdatei.erstellen(inhalt: GartenSicherung.exportieren(quelle), appNummer: "A02",
                                              appName: "Mein Garten", datenVersion: GartenSicherung.datenVersion,
                                              passwort: "Testpasswort 123")
    #expect(datei.range(of: Data("Tomate".utf8)) == nil)               // nicht im Klartext

    try GartenDienst(kontext: ziel).sichern(beetEntwurf("Wird ersetzt"))
    let gelesen = try Sicherungsdatei.lesen(datei, passwort: "Testpasswort 123", appNummer: "A02",
                                            hoechsteDatenVersion: GartenSicherung.datenVersion)
    try GartenSicherung.wiederherstellen(gelesen.inhalt, datenVersion: gelesen.datenVersion, in: ziel)
    let nachher = try GartenSicherung.inhalt(ziel)
    #expect(nachher.beete.map(\.name) == ["Hochbeet"])
    #expect(nachher.pflanzen.map(\.beet) == [nil, beet.kennung])        // Apfelbaum, Tomate
    #expect(nachher.pflanzen.map(\.kennung) == (try GartenSicherung.inhalt(quelle)).pflanzen.map(\.kennung))
}

@MainActor @Test func kaputteSicherungAendertNichts() throws {
    let kontext = neuerKontext()
    try GartenDienst(kontext: kontext).sichern(beetEntwurf("Beet"))
    #expect(throws: (any Error).self) {
        try GartenSicherung.wiederherstellen(Data("{}".utf8), datenVersion: 1, in: kontext)
    }
    #expect(try GartenDienst(kontext: kontext).beete().count == 1)
}

@MainActor @Test func allesLoeschen() throws {
    let kontext = neuerKontext()
    Beispielgarten.anlegen(in: kontext)
    let dienst = GartenDienst(kontext: kontext)
    #expect(try dienst.beete().count == 2)
    #expect(try dienst.pflanzen().count == 4)
    #expect(try dienst.arbeiten().count == 3)
    try dienst.abhaken(dienst.arbeiten()[0])
    try dienst.allesLoeschen()
    #expect(try dienst.arbeiten().isEmpty)
    #expect(try dienst.erledigungen().isEmpty)
    #expect(try dienst.gaerten().isEmpty && dienst.bereiche().isEmpty)
    #expect(try dienst.beete().isEmpty)
    #expect(try dienst.pflanzen().isEmpty)
}

// MARK: - Sprungziele

@Test func sprungziele() throws {
    #expect(Bereich.aus(try #require(URL(string: "meingarten://Pflanzen"))) == .pflanzen)
    #expect(Bereich.aus(try #require(URL(string: "meingarten://ernte"))) == .ernte)
    #expect(Bereich.aus(try #require(URL(string: "meingarten://irgendwas"))) == .arbeiten)
    #expect(Bereich.aus(try #require(URL(string: "meinwetter://pflanzen"))) == .arbeiten)
}
