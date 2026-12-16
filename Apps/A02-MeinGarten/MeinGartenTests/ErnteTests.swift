// Logik-Tests für Ernte und Gartenbestand, Etappe MG7. Eingaben sind erfunden.

import Foundation
import SwiftData
import Testing
@testable import MeinGarten

@MainActor private func neuerDienst() -> GartenDienst {
    GartenDienst(kontext: ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true).speicher))
}

private func tag(_ jahr: Int, _ monat: Int, _ tag: Int) -> Date {
    Calendar.current.date(from: DateComponents(year: jahr, month: monat, day: tag, hour: 12)) ?? .distantPast
}

@MainActor private func pflanze(_ name: String, in dienst: GartenDienst, beet: UUID? = nil) throws -> Pflanze {
    var e = PflanzeEntwurf(beet: beet)
    (e.name, e.sorte) = (name, "Muster")
    return try dienst.sichern(e)
}

@MainActor @discardableResult
private func ernte(_ name: String, _ menge: String, _ einheit: Mengeneinheit, am datum: Date = .now, verlust: String = "", in dienst: GartenDienst) throws -> Ernte {
    var e = ErnteEntwurf()
    (e.name, e.menge, e.einheit, e.datum, e.verlust) = (name, menge, einheit, datum, verlust)
    return try dienst.sichern(e)
}

@MainActor private func artikel(_ name: String, _ gruppe: Lagergruppe, _ menge: String, in dienst: GartenDienst,
                                _ anpassen: (inout LagerEntwurf) -> Void = { _ in }) throws -> Lagerartikel {
    var e = LagerEntwurf()
    (e.name, e.gruppe, e.einheit, e.menge) = (name, gruppe, gruppe.einheit, menge)
    anpassen(&e)
    return try dienst.sichern(e)
}

// MARK: - Mengen

@Test func mengenLesenUndSchreiben() {
    #expect(Menge.lesen("2,5") == 2.5 && Menge.lesen("1.000") == 1 && Menge.lesen("0,333") == 0.33)
    for falsch in ["", "0", "-1", "abc", "1000000", "0,001"] { #expect(Menge.lesen(falsch) == nil, "\(falsch)") }
    #expect(Menge.lesen("0", null: true) == 0)
    #expect(Mengeneinheit.packung.text(1) == "1 Packung" && Mengeneinheit.packung.text(2) == "2 Packungen")
    #expect(Mengeneinheit.kilogramm.text(1.25) == "1,25 kg")
}

@Test func stueckUndGewichtBleibenGetrennt() {
    var summe = Mengensumme()
    #expect(summe.leer && summe.text.isEmpty)
    summe.addieren(1.5, .kilogramm)
    summe.addieren(750, .gramm)
    summe.addieren(12, .stueck)
    summe.addieren(0, .bund)
    #expect(summe.text == "2,25 kg · 12 Stück")
    var klein = Mengensumme()
    klein.addieren(300, .gramm)
    klein.addieren(50, .gramm)
    #expect(klein.text == "350 g")
    klein.addieren(650, .gramm)
    #expect(klein.text == "1 kg")
    var genau = Mengensumme()
    genau.addieren(1234, .gramm)
    genau.addieren(4, .gramm)
    #expect(genau.text == "1,24 kg")                                     // auf zwei Stellen gerundet
}

// MARK: - Ernte

@MainActor @Test func teilweiseErntenUndVerwenden() throws {
    let dienst = neuerDienst()
    let tomate = try pflanze("Tomate", in: dienst)
    var e = ErnteEntwurf(tomate)
    #expect(!e.gueltig)                                                  // ohne Menge
    (e.menge, e.verlust, e.verlustgrund, e.qualitaet) = ("2", "0,5", " Fäule ", .gut)
    let erste = try dienst.sichern(e)
    #expect(erste.anzeigename == "Tomate" && erste.anzeigesorte == "Muster" && erste.verlustgrund == "Fäule")
    #expect(erste.rest == 2)                                             // der Verlust zählt nicht zur Menge
    #expect(tomate.pflanzenStatus == .aktiv)

    var v = VerwendungEntwurf()
    v.menge = "0,7"
    try dienst.verwenden(v, von: erste)
    (v.menge, v.art) = ("1,3", .haltbarGemacht)
    #expect(v.gelesen(rest: 1.29) == nil)
    try dienst.verwenden(v, von: erste)
    #expect(erste.rest == 0 && erste.verlauf.map(\.verwendungsart) == [.haltbarGemacht, .gegessen])
    v.menge = "0,01"
    #expect(throws: GartenDienst.Mengenfehler.self) { try dienst.verwenden(v, von: erste) }

    // Weniger als verwendet geht nicht, und die Einheit bleibt.
    var aendern = ErnteEntwurf(erste)
    aendern.menge = "1,9"
    #expect(!aendern.gueltig)
    (aendern.menge, aendern.einheit) = ("3", .stueck)
    try dienst.sichern(aendern, in: erste)
    #expect(erste.rest == 1 && erste.mengeneinheit == .kilogramm)

    try dienst.zuruecknehmen(try #require(erste.verlauf.first))
    #expect(erste.rest == 2.3)

    e.letzteErnte = true
    try dienst.sichern(e)
    #expect(tomate.pflanzenStatus == .abgeerntet && tomate.ernten?.count == 2)
    try dienst.loeschen(erste)
    #expect(try dienst.kontext.fetchCount(FetchDescriptor<Verwendung>()) == 0)
}

@MainActor @Test func ernteBleibtMitNamenErhalten() throws {
    let dienst = neuerDienst()
    var b = BeetEntwurf()
    b.name = "Hochbeet"
    let beet = try dienst.sichern(b)
    let salat = try pflanze("Salat", in: dienst, beet: beet.kennung)
    var e = ErnteEntwurf(salat)
    #expect(e.beet == beet.kennung)
    (e.menge, e.einheit) = ("3", .stueck)
    let eintrag = try dienst.sichern(e)
    var p = PflanzeEntwurf(salat)
    p.name = "Kopfsalat"
    try dienst.sichern(p, in: salat)
    #expect(eintrag.anzeigename == "Kopfsalat")                          // umbenannt
    try dienst.loeschen(salat)
    try dienst.loeschen(beet)
    let rest = try #require(dienst.ernten().first)
    #expect(rest.pflanze == nil && rest.beet == nil)
    #expect((rest.anzeigename, rest.anzeigesorte, rest.anzeigebeet) == ("Kopfsalat", "Muster", "Hochbeet"))
    // Bearbeiten lässt den Namen des gelöschten Beetes stehen.
    var spaeter = ErnteEntwurf(rest)
    spaeter.notiz = "früh"
    try dienst.sichern(spaeter, in: rest)
    #expect(rest.anzeigebeet == "Hochbeet" && rest.passt(zu: "hochb") && !rest.passt(zu: "Tomate"))
}

@MainActor @Test func vergleichNachPflanzeUndJahr() throws {
    let dienst = neuerDienst()
    try ernte("Tomate", "2", .kilogramm, am: tag(2025, 8, 1), in: dienst)
    try ernte("tomate", "500", .gramm, am: tag(2025, 9, 1), verlust: "100", in: dienst)
    try ernte("Tomate", "4", .stueck, am: tag(2025, 12, 31), in: dienst)
    try ernte("Tomate", "3", .kilogramm, am: tag(2026, 8, 1), in: dienst)
    try ernte("Apfel", "20", .stueck, am: tag(2026, 10, 1), in: dienst)
    let uebersicht = Ernteuebersicht(try dienst.ernten())
    #expect(uebersicht.pflanzen.map(\.name) == ["Apfel", "Tomate"])
    let jahre = try #require(uebersicht.pflanzen.last).jahre
    #expect(jahre.map(\.jahr) == [2026, 2025] && jahre.map(\.ernten) == [1, 3])
    #expect(jahre.map(\.summe.text) == ["3 kg", "2,5 kg · 4 Stück"])
    #expect(jahre[0].verlust.leer && jahre[1].verlust.text == "100 g")
    #expect(Ernteuebersicht([]).pflanzen.isEmpty)
}

// MARK: - Gartenbestand

@MainActor @Test func zugangVerbrauchUndInventur() throws {
    let dienst = neuerDienst()
    let duenger = try artikel("Hornspäne", .duenger, "5", in: dienst) { $0.mindestbestand = "2" }
    #expect(duenger.mengeneinheit == .kilogramm && !duenger.unterMindestbestand && duenger.hinweise(am: .now).isEmpty)

    var verbrauch = BuchungEntwurf(.verbrauch)
    for falsch in ["", "0", "5,1", "-1"] {
        verbrauch.menge = falsch
        #expect(throws: GartenDienst.Mengenfehler.self) { try dienst.buchen(verbrauch, bei: duenger) }
    }
    verbrauch.menge = "3,3"
    try dienst.buchen(verbrauch, bei: duenger)
    #expect(duenger.menge == 1.7 && duenger.hinweise(am: .now) == ["Wird knapp"])

    var inventur = BuchungEntwurf(.inventur)
    inventur.menge = "1,5"
    try dienst.buchen(inventur, bei: duenger)
    #expect(duenger.menge == 1.5 && duenger.verlauf.first?.menge == -0.2)
    inventur.menge = "0"
    try dienst.buchen(inventur, bei: duenger)
    #expect(duenger.menge == 0 && duenger.hinweise(am: .now) == ["Aufgebraucht"])
    var zugang = BuchungEntwurf(.zugang)
    zugang.menge = "10"
    try dienst.buchen(zugang, bei: duenger)
    #expect(duenger.menge == 10 && duenger.anfangsbestand == 5)

    // Nur die neueste Buchung lässt sich zurücknehmen; die Einheit bleibt jetzt fest.
    #expect(throws: GartenDienst.Mengenfehler.self) { try dienst.zuruecknehmen(try #require(duenger.verlauf.last)) }
    try dienst.zuruecknehmen(try #require(duenger.verlauf.first))
    #expect(duenger.menge == 0 && duenger.verlauf.count == 3)
    var aendern = LagerEntwurf(duenger)
    (aendern.einheit, aendern.name, aendern.menge) = (.sack, "Hornmehl", "99")
    try dienst.sichern(aendern, in: duenger)
    #expect(duenger.name == "Hornmehl" && duenger.mengeneinheit == .kilogramm && duenger.menge == 0)
    try dienst.loeschen(duenger)
    #expect(try dienst.kontext.fetchCount(FetchDescriptor<Lagerbewegung>()) == 0)
}

@MainActor @Test func haltbarkeitMitVorwarnung() throws {
    let dienst = neuerDienst()
    let saat = try artikel("Radieschen", .saatgut, "1", in: dienst) { ($0.begrenztHaltbar, $0.haltbarBis) = (true, tag(2026, 6, 30)) }
    #expect(saat.haltbarkeit(am: tag(2026, 5, 30)) == .inOrdnung)
    #expect(saat.haltbarkeit(am: tag(2026, 5, 31)) == .baldAbgelaufen)
    #expect(saat.haltbarkeit(am: tag(2026, 6, 30)) == .baldAbgelaufen)    // am letzten Tag noch haltbar
    #expect(saat.haltbarkeit(am: tag(2026, 7, 1)) == .abgelaufen)
    var alles = BuchungEntwurf(.abgang)
    alles.menge = "1"
    try dienst.buchen(alles, bei: saat)
    #expect(saat.haltbarkeit(am: tag(2026, 7, 1)) == .inOrdnung)          // nichts mehr da
}

@MainActor @Test func keimtestUndAusleihe() throws {
    let dienst = neuerDienst()
    let saat = try artikel("Radieschen", .saatgut, "2", in: dienst)
    var t = KeimtestEntwurf()
    for (alle, gut) in [("10", ""), ("10", "11"), ("0", "0"), ("10", "-1"), ("1,5", "1")] {
        (t.geprueft, t.gekeimt) = (alle, gut)
        #expect(t.werte == nil)
    }
    (t.geprueft, t.gekeimt) = ("12", "7")
    try dienst.eintragen(t, bei: saat)
    #expect(saat.tests.first?.prozent == 58 && saat.menge == 2 && saat.verlauf.isEmpty)

    let schere = try artikel("Schere", .werkzeug, "1", in: dienst)
    var a = AusleiheEntwurf()
    #expect(!a.gueltig)
    a.an = " Nachbarin "
    try dienst.verleihen(a, artikel: schere)
    #expect(schere.hinweise(am: .now) == ["Verliehen an Nachbarin"] && schere.menge == 1)
    #expect(throws: GartenDienst.Mengenfehler.self) { try dienst.verleihen(a, artikel: schere) }
    try dienst.zurueckgeben(try #require(schere.offeneAusleihe))
    #expect(schere.offeneAusleihe == nil && schere.verleihungen.count == 1 && schere.hinweise(am: .now).isEmpty)
}

// MARK: - Sicherung und ältere Daten

@MainActor @Test func sicherungMitErnteUndGartenbestand() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    Beispielgarten.anlegen(in: quelle.kontext)
    let letzte = try #require(quelle.ernten().first)
    try quelle.fotosHinzufuegen([.init(daten: Data([1, 2]), aufgenommenAm: nil)], zu: letzte)
    try quelle.zurueckgeben(try #require(quelle.lagerartikel().compactMap(\.offeneAusleihe).first))
    var verbrauch = BuchungEntwurf(.verbrauch)
    verbrauch.menge = "1"
    for a in try quelle.lagerartikel() where a.name == "Pflanzerde" { try quelle.buchen(verbrauch, bei: a) }

    let daten = try GartenSicherung.exportieren(quelle.kontext)
    for _ in 1...2 { try GartenSicherung.wiederherstellen(daten, datenVersion: GartenSicherung.datenVersion, in: ziel.kontext) }
    // Noch einmal gesichert kommt dasselbe heraus, samt allen Verknüpfungen. Die Reihenfolge gleicher Zeiten ist offen.
    func zeilen(_ d: GartenDienst) throws -> [String: Set<String>] {
        let wurzel = try #require(JSONSerialization.jsonObject(with: GartenSicherung.exportieren(d.kontext)) as? [String: [Any]])
        return try wurzel.mapValues { liste in
            Set(try liste.map { String(decoding: try JSONSerialization.data(withJSONObject: $0, options: .sortedKeys), as: UTF8.self) })
        }
    }
    let (vorher, nachher) = (try zeilen(quelle), try zeilen(ziel))
    #expect(vorher == nachher)
    #expect(nachher["ernten"]?.count == 4 && nachher["verwendungen"]?.count == 1 && nachher["artikel"]?.count == 5)
    #expect(nachher["lagerbewegungen"]?.count == 2 && nachher["keimtests"]?.count == 1 && nachher["ausleihen"]?.count == 1)
    #expect(try ziel.ernten().first?.bilder.first?.bild == Data([1, 2]))

    try ziel.allesLoeschen()
    let leer = try GartenSicherung.inhalt(ziel.kontext)
    #expect(leer.ernten?.isEmpty == true && leer.verwendungen?.isEmpty == true && leer.artikel?.isEmpty == true)
    #expect(leer.lagerbewegungen?.isEmpty == true && leer.keimtests?.isEmpty == true && leer.ausleihen?.isEmpty == true && leer.fotos?.isEmpty == true)
}

/// Sicherungen aus MG6 (Version 4) kennen weder Ernte noch Gartenbestand.
@MainActor @Test func sicherungAusMG6LaesstSichLesen() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    let rose = try pflanze("Rose", in: quelle)
    try quelle.fotosHinzufuegen([.init(daten: Data([7]), aufgenommenAm: nil)], zu: rose)
    try ernte("Wird ersetzt", "1", .stueck, in: ziel)
    var alt = try #require(JSONSerialization.jsonObject(with: GartenSicherung.exportieren(quelle.kontext)) as? [String: Any])
    for neu in ["ernten", "verwendungen", "artikel", "lagerbewegungen", "keimtests", "ausleihen"] { #expect(alt.removeValue(forKey: neu) != nil) }
    try GartenSicherung.wiederherstellen(JSONSerialization.data(withJSONObject: alt), datenVersion: 4, in: ziel.kontext)
    #expect(try ziel.pflanzen().first?.bilder.first?.bild == Data([7]))
    #expect(try ziel.ernten().isEmpty)
}

/// Datenmodell von MG5 und MG6, soweit es sich mit MG7 ändert.
private enum StandMG6 {
    @Model final class Beet {
        var kennung: UUID = UUID()
        var name: String = ""
        var art: String = "beet"
        var typen: String = ""
        var groesse: Double?
        var lage: String?
        var hoehe: Double?
        var ziel: String = ""
        var zugang: String = ""
        var notiz: String = ""
        var favorit: Bool = false
        var archiviertAm: Date?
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
        var steckbrief: String = ""
        var beet: Beet?
        @Relationship(deleteRule: .cascade, inverse: \Pflanzenfoto.pflanze) var fotos: [Pflanzenfoto]?
        init() {}
    }

    @Model final class Pflanzenfoto {
        var kennung: UUID = UUID()
        var aufgenommenAm: Date = Date.now
        @Attribute(.externalStorage) var bild: Data = Data()
        var pflanze: Pflanze?
        init() {}
    }
}

@MainActor @Test func datenAusMG6BleibenErhalten() throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "GartenMG6-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let datei = ordner.appending(path: "Test.store")
    do {
        let schema = Schema([StandMG6.Beet.self, StandMG6.Pflanze.self, StandMG6.Pflanzenfoto.self], version: Schema.Version(1, 0, 0))
        let kontext = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(
            schema: schema, url: datei, cloudKitDatabase: .none)))
        let beet = StandMG6.Beet(), rose = StandMG6.Pflanze(), foto = StandMG6.Pflanzenfoto()
        kontext.insert(beet)
        kontext.insert(rose)
        kontext.insert(foto)
        (beet.name, rose.name, rose.beet) = ("Rosenbeet", "Rose", beet)
        (foto.bild, foto.pflanze) = (Data([1, 2, 3]), rose)
        try kontext.save()
    }
    let schema = Schema(versionedSchema: Speicher.EigeneDatenV1.self)
    let dienst = GartenDienst(kontext: ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(
        schema: schema, url: datei, cloudKitDatabase: .none))))
    let rose = try #require(dienst.pflanzen().first)
    #expect(rose.name == "Rose" && rose.beet?.name == "Rosenbeet" && rose.bilder.first?.bild == Data([1, 2, 3]))
    #expect(try dienst.ernten().isEmpty && dienst.lagerartikel().isEmpty)
    var e = ErnteEntwurf(rose)
    (e.menge, e.einheit) = ("1", .bund)
    try dienst.sichern(e)
    #expect(rose.ernten?.count == 1 && rose.beet?.ernten?.count == 1)
}
