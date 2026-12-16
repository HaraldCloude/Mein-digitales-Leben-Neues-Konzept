// Logik-Tests für Anbaukalender, Anbauplan, Fruchtfolge, Mischkultur, Anzucht und Datei-Import, Etappe MG8. Eingaben sind erfunden.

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

@MainActor private func beet(_ name: String = "Testbeet", in dienst: GartenDienst) throws -> Beet {
    let b = Beet()
    b.name = name
    dienst.kontext.insert(b)
    try dienst.kontext.save()
    return b
}

@MainActor @discardableResult
private func anbau(_ name: String, _ beet: Beet, _ von: Date, _ bis: Date? = nil, _ stand: Anbaustand = .beendet, in dienst: GartenDienst) throws -> Anbau {
    var e = AnbauEntwurf(beet: beet.kennung, beginn: von)
    (e.name, e.mitEnde, e.ende, e.stand) = (name, bis != nil, bis ?? von, stand)
    return try dienst.sichern(e)
}

private let bibliothek = Bibliothek(eigene: [])
private func art(_ name: String) throws -> Steckbrief { try #require(bibliothek.finde(name)) }

// MARK: - Zeiten

@Test func zeitfensterRechnenUndSchreiben() {
    #expect(Zeitfenster.drittel(tag(2026, 1, 1)) == 1 && Zeitfenster.drittel(tag(2026, 3, 20)) == 8)
    #expect(Zeitfenster.drittel(tag(2026, 3, 31)) == 9 && Zeitfenster.drittel(tag(2026, 12, 31)) == 36)
    let f = Zeitfenster(von: 11, bis: 19)
    #expect(f.text == "Mitte April bis Anfang Juli")
    #expect([4, 5, 7].allSatisfy(f.beruehrt) && ![3, 8].contains(where: f.beruehrt))
    #expect(Zeitfenster(von: 9, bis: 9).text == "Ende März" && Zeitfenster(von: 7, bis: 9).text == "März")
    let offen = Zeitfenster(von: 7, bis: nil)
    #expect(offen.text == "ab März" && offen.beruehrt(monat: 3) && !offen.beruehrt(monat: 4) && offen.enthaelt(20))
    let winter = Zeitfenster(von: 31, bis: 6)                              // über den Jahreswechsel
    #expect(winter.beruehrt(monat: 12) && winter.beruehrt(monat: 2) && !winter.beruehrt(monat: 6))
}

@Test func anbaudatenSindVollstaendigVerknuepft() {
    let daten = Anbaudaten.mitgeliefert
    #expect(daten.arten.count == 32 && daten.nachbarn.count == 396)
    for a in daten.arten {
        #expect(bibliothek[a.id] != nil, "\(a.id)")
        #expect(!a.quellen.isEmpty && a.quellen.allSatisfy { $0.adresse != nil })
        for z in a.zeiten ?? [] { #expect((1...36).contains(z.von) && (1...36).contains(z.bis ?? 1)) }
    }
    for n in daten.nachbarn {
        #expect(bibliothek[n.a] != nil && bibliothek[n.b] != nil && n.a != n.b, "\(n.a) \(n.b)")
        let quellen = (n.gut ?? []) + (n.schlecht ?? [])
        #expect(!quellen.isEmpty && quellen.allSatisfy(daten.nachbarquellen.indices.contains))
    }
}

@Test func eigeneAngabenGehenVor() throws {
    var tomate = try art("Tomate")
    #expect(Anbauangaben(tomate).text(.vorkultur) == "Ende März" && !Anbauangaben(tomate).istEigen(.vorkultur))
    #expect(Anbauangaben(tomate).text(.aussaat) == nil)                    // unbekannt, nicht geraten
    tomate.vorkultur = Monatsspanne(von: 2, bis: 3)
    #expect(Anbauangaben(tomate).text(.vorkultur) == "Februar bis März" && Anbauangaben(tomate).istEigen(.vorkultur))
    var moehre = try art("Möhre")
    #expect(Anbauangaben(moehre).pausenText == "3 bis 4 Jahre")
    moehre.anbaupause = 1
    #expect(Anbauangaben(moehre).pausenText == "1 Jahr")
}

@Test func zeithinweisNurAusserhalb() throws {
    let kartoffel = try art("Kartoffel")
    #expect(Anbauberatung.zeithinweis(kartoffel, beginn: tag(2026, 4, 10)) == nil)
    #expect(Anbauberatung.zeithinweis(kartoffel, beginn: tag(2026, 9, 10))?.contains("März bis April") == true)
    #expect(Anbauberatung.zeithinweis(try art("Tomate"), beginn: tag(2026, 12, 1)) == nil)      // keine Angabe
    #expect(Anbauberatung.zeithinweis(nil, beginn: .now) == nil)
}

// MARK: - Fruchtfolge

@MainActor @Test func fruchtfolgeWarntNurMitQuelle() throws {
    let dienst = neuerDienst(), b = try beet(in: dienst)
    try anbau("Möhre", b, tag(2024, 4, 1), in: dienst)
    let beratung = Anbauberatung(bibliothek: bibliothek, jetzt: tag(2026, 6, 1))
    let sellerie = try art("Sellerie")
    // 4 Jahre Pause: 2028 ist noch zu früh, 2029 nicht mehr.
    let fund = try #require(beratung.wiederholung(sellerie, jahr: 2026, in: b))
    #expect(fund.zuFrueh && fund.jahre == 2 && fund.vorher == "Möhre")
    #expect(beratung.wiederholung(sellerie, jahr: 2028, in: b)?.zuFrueh == true)
    #expect(beratung.wiederholung(sellerie, jahr: 2029, in: b) == nil)
    #expect(beratung.wiederholung(sellerie, jahr: 2024, in: b) == nil)     // dasselbe Jahr zählt nicht
    #expect(beratung.wiederholung(try art("Kartoffel"), jahr: 2026, in: b) == nil)

    // Ohne genannte Pause nur eine Feststellung, kein Urteil.
    try anbau("Tomate", b, tag(2025, 5, 20), in: dienst)
    let kartoffel = try #require(beratung.wiederholung(try art("Kartoffel"), jahr: 2026, in: b))
    #expect(!kartoffel.zuFrueh && kartoffel.pause == nil && kartoffel.text.hasPrefix("Im Jahr davor"))
    #expect(beratung.wiederholung(try art("Kartoffel"), jahr: 2029, in: b) == nil)
}

@MainActor @Test func fruchtfolgeZeigtVierJahreUndPflanzen() throws {
    let dienst = neuerDienst(), b = try beet(in: dienst)
    try anbau("Möhre", b, tag(2023, 4, 1), in: dienst)
    try anbau("Zwiebel", b, tag(2022, 4, 1), in: dienst)                   // älter als vier Jahre
    try anbau("Spinat", b, tag(2025, 4, 1), nil, .ausgefallen, in: dienst)
    try anbau("Kartoffel", b, tag(2027, 4, 1), nil, .geplant, in: dienst)
    for (name, datum) in [("Tomate", tag(2026, 5, 20)), ("Rose", tag(2026, 5, 20))] {
        var e = PflanzeEntwurf(beet: b.kennung)
        e.name = name
        let p = try dienst.sichern(e)
        p.gepflanztAm = datum
    }
    let folge = Anbauberatung(bibliothek: bibliothek, jetzt: tag(2026, 6, 1)).fruchtfolge(in: b)
    #expect(folge.map(\.jahr) == [2027, 2026, 2025, 2024, 2023])
    #expect(folge.map { $0.kulturen.map(\.name) } == [["Kartoffel"], ["Tomate"], [], [], ["Möhre"]])
}

// MARK: - Mischkultur

@Test func nachbarnAusQuellenUndEigenenAngaben() throws {
    let (kartoffel, tomate, gurke) = (try art("Kartoffel"), try art("Tomate"), try art("Gurke"))
    #expect(Anbauberatung.nachbarn(kartoffel, tomate)?.urteil == .schlecht)
    #expect(Anbauberatung.nachbarn(tomate, kartoffel)?.urteil == .schlecht)
    #expect(Anbauberatung.nachbarn(kartoffel, try art("Zwiebel"))?.urteil == .gut)
    #expect(Anbauberatung.nachbarn(tomate, try art("Aubergine"))?.urteil == .umstritten)
    #expect(Anbauberatung.nachbarn(tomate, tomate) == nil)
    var eigene = gurke
    eigene.guteNachbarn = ["Kartoffeln"]                                   // Mehrzahl
    let fund = try #require(Anbauberatung.nachbarn(eigene, kartoffel))
    #expect(fund.urteil == .gut && fund.eigen)
    eigene.guteNachbarn = ["Kartoffelkäfer"]
    #expect(Anbauberatung.nachbarn(eigene, kartoffel)?.urteil == .schlecht)
}

@MainActor @Test func nachbarnNurGleichzeitig() throws {
    let dienst = neuerDienst(), b = try beet(in: dienst)
    let beratung = Anbauberatung(bibliothek: bibliothek, jetzt: tag(2026, 4, 1))
    try anbau("Kartoffel", b, tag(2026, 4, 1), tag(2026, 7, 10), .angebaut, in: dienst)
    let tomate = try anbau("Tomate", b, tag(2026, 8, 1), nil, .geplant, in: dienst)
    #expect(beratung.nachbarschaften(in: b).isEmpty)
    tomate.beginn = tag(2026, 5, 20)
    #expect(beratung.nachbarschaften(in: b).map(\.urteil) == [.schlecht])
    tomate.beginn = tag(2027, 5, 20)
    #expect(beratung.nachbarschaften(in: b).isEmpty)
    tomate.beginn = tag(2026, 5, 20)
    tomate.stand = Anbaustand.beendet.rawValue
    #expect(beratung.nachbarschaften(in: b).isEmpty)
}

// MARK: - Plan und Anzucht

@MainActor @Test func anbauPruefenPflanzenLoeschen() throws {
    let dienst = neuerDienst(), b = try beet(in: dienst)
    var e = AnbauEntwurf(beginn: tag(2026, 5, 1))
    e.name = " Gurke "
    #expect(!e.gueltig)                                                    // ohne Beet
    e.beet = b.kennung
    (e.mitEnde, e.ende) = (true, tag(2026, 4, 1))
    #expect(!e.gueltig)
    e.ende = tag(2026, 9, 1)
    for falsch in ["0", "1,5", "x"] { e.anzahl = falsch; #expect(!e.gueltig) }
    e.anzahl = "3"
    let gurke = try dienst.sichern(e)
    #expect(gurke.name == "Gurke" && gurke.jahr == 2026 && AnbauEntwurf(gurke).anzahl == "3")

    let p = try dienst.pflanzen(gurke)
    #expect(p.anzahl == 3 && p.beet?.kennung == b.kennung && gurke.anbaustand == .angebaut)
    #expect(throws: GartenDienst.Anbaufehler.self) { try dienst.pflanzen(gurke) }
    #expect(Anbauberatung(bibliothek: bibliothek).kulturen(in: b).count == 1)            // nicht doppelt
    try dienst.loeschen(p)
    #expect(gurke.pflanze == nil)
    try dienst.loeschen(b)
    #expect(gurke.beet == nil && gurke.anzeigebeet == "Testbeet")
    try dienst.loeschen(gurke)
    #expect(try dienst.anbauten().isEmpty)
}

@MainActor @Test func anzuchtVonDerSaatBisInsBeet() throws {
    let dienst = neuerDienst(), b = try beet(in: dienst)
    var l = LagerEntwurf()
    (l.name, l.gruppe, l.einheit, l.menge) = ("Tomate", .saatgut, .stueck, "30")
    let saat = try dienst.sichern(l)
    var e = AnzuchtEntwurf()
    e.waehlen(saat)
    (e.gesaet, e.verbrauch) = ("20", "31")
    #expect(e.name == "Tomate" && !e.gueltig(bestand: saat.menge))
    #expect(throws: GartenDienst.Anbaufehler.self) { try dienst.sichern(e) }
    e.verbrauch = "20"
    let a = try dienst.sichern(e)
    #expect(saat.menge == 10 && saat.verlauf.first?.menge == -20 && a.keimquote == nil)
    var aenderung = AnzuchtEntwurf(a)
    aenderung.ort = "Frühbeet"
    try dienst.sichern(aenderung, in: a)
    #expect(saat.menge == 10 && a.ort == "Frühbeet")                       // Ändern bucht nicht noch einmal

    var s = AnzuchtstandEntwurf(a)
    for (gekeimt, verloren) in [("21", ""), ("", ""), ("10", "11"), ("-1", "")] {
        (s.gekeimt, s.verloren) = (gekeimt, verloren)
        #expect(s.werte == nil)
    }
    (s.gekeimt, s.verloren, s.pikiert) = ("15", "3", true)
    try dienst.eintragen(s, bei: a)
    #expect(a.keimquote == 75 && a.uebrig == 12 && a.pikiertAm != nil)
    #expect(AnzuchtEntwurf(a).gesaetGelesen == 20)
    var zuWenig = AnzuchtEntwurf(a)
    zuWenig.gesaet = "14"
    #expect(zuWenig.gesaetGelesen == nil)

    var aus = AuspflanzenEntwurf(a)
    aus.anzahl = "13"
    #expect(throws: GartenDienst.Anbaufehler.self) { try dienst.auspflanzen(aus, aus: a) }
    (aus.anzahl, aus.beet) = ("10", b.kennung)
    let p = try dienst.auspflanzen(aus, aus: a)
    #expect(p.anzahl == 10 && p.beet?.name == "Testbeet" && a.uebrig == 2 && a.laeuft)
    s = AnzuchtstandEntwurf(a)
    s.verloren = "6"                                                       // 6 weg + 10 im Beet > 15
    #expect(s.werte == nil)
    try dienst.beenden(a, true)
    #expect(!a.laeuft)
    try dienst.loeschen(saat)
    #expect(a.saatgut == nil && a.anzeigesaatgut.contains("Tomate"))
}

// MARK: - Dateien

@Test func dateiMitEigenschaftenUndUnterueberschriften() throws {
    let text = """
    ---
    tags: [garten]
    Familie: Doldenblütler
    Abstand: 5 cm
    ---
    # Musterrübe
    ## Anbau
    - Vorziehen: Februar
    - Auspflanzen: Mai bis Juni
    - Anbaupause: 4 Jahre
    ## Mischkultur
    - Gute Nachbarn: Zwiebeln, Lauch
    - Schlechte Nachbarn: Dill
    ## Aussaat
    März bis Mai
    """
    let funde = Angabenleser.datei(text, dateiname: "x")
    #expect(funde.map(\.steckbrief.name) == ["Musterrübe"])
    let s = try #require(funde.first?.steckbrief)
    #expect(s.abstand == "5 cm" && s.anbaupause == 4 && s.guteNachbarn == ["Zwiebeln", "Lauch"] && s.schlechteNachbarn == ["Dill"])
    #expect(s.vorkultur == Monatsspanne(von: 2, bis: 2) && s.pflanzung == Monatsspanne(von: 5, bis: 6) && s.aussaat == Monatsspanne(von: 3, bis: 5))
    #expect(funde[0].nichtErkannt.isEmpty && !funde[0].ausFliesstext)
}

@Test func dateiOhneAngabenBleibtLeer() {
    #expect(Angabenleser.datei("", dateiname: "x").isEmpty)
    #expect(Angabenleser.datei("Heute war das Wetter schön.", dateiname: "x").isEmpty)
    #expect(Angabenleser.datei("---\n---\n# A\n- Höhe: 10 cm\n# B\n- Höhe: 20 cm", dateiname: "x").map(\.steckbrief.name) == ["A", "B"])
}

/// Erfundene Notiz im Aufbau einer Obsidian-Sammlung.
private let notiz = """
---
aliases:
  - Testrübe
  - Muster vulgaris
type: pflanze
botanisch: Muster vulgaris
familie: Testgewächs
gruppe: gemüse
wuchs: halbstrauch
hoehe_cm: "40-100"
licht:
  - sonne
  - halbschatten
boden:
  - trocken
  - frisch
bluete: [11, 12, 1]
winterhart: nein
insektenfreundlich: true
giftig: true
essbar: false
status: wunschliste
bezugsquelle:
  - "[[Musterhandel]]"
tags:
  - garten
  - lichtkeimer
---

# Musterrübe

## Beschreibung

Rübe (*Muster vulgaris*), Testgewächs (Testaceae), siehe [[Anderes|das andere]].

## Standort

- Sonnig
- Lockerer Boden

## Pflanzen

### Aussaatzeit

- **Vorkultur innen:** Nicht üblich – oder im März
- **Direktsaat Freiland:** Mitte Mai bis Anfang Juli; Reihenabstand 40 cm, auf 25–35 cm vereinzeln

### Pflanzzeit

Frühjahr.

### Erntezeit

September bis November.

## Pflege

- Rückschnitt im Frühjahr
- Nur alle 3–4 Jahre auf dieselbe Fläche

## Erfahrungen

## Quellen

- https://example.org/a
- https://example.org/b
"""

@Test func notizAusObsidianLesen() throws {
    let funde = Angabenleser.datei(notiz, dateiname: "Musterrübe")
    #expect(funde.count == 1)
    let p = try #require(funde.first), s = p.steckbrief
    #expect(s.name == "Musterrübe" && s.botanisch == "Muster vulgaris" && s.weitereNamen == ["Testrübe"])
    #expect(s.familieDeutsch == "Testgewächse" && s.familie == "Testaceae" && s.gruppe == .gemuese && s.lebensdauer == .halbstrauch)
    #expect(s.hoeheVon == 40 && s.hoeheBis == 100 && s.licht == .sonnig && s.wasser == .trocken)
    #expect(s.bluete == Monatsspanne(von: 11, bis: 1) && s.winterhaerte == "nicht winterhart")
    #expect(s.vorkultur == nil && s.aussaat == Monatsspanne(von: 5, bis: 7) && s.pflanzung == nil && s.ernte == Monatsspanne(von: 9, bis: 11))
    #expect(s.abstand == "25 bis 35 cm, Reihenabstand 40 cm" && s.anbaupause == 3)
    #expect(s.boden == "Lockerer Boden" && s.schnitt == "Rückschnitt im Frühjahr" && s.quelleLink == "https://example.org/a")
    let text = try #require(s.notiz)
    for teil in ["insektenfreundlich, giftig, lichtkeimer", "Bezugsquelle: Musterhandel", "Rübe (Muster vulgaris)", "siehe das andere", "• Sonnig", "https://example.org/b"] {
        #expect(text.contains(teil), "\(teil)")
    }
    #expect(!text.contains("essbar") && !text.contains("Erfahrungen") && !text.contains("**") && !text.contains("[["))
    #expect(p.nichtErkannt == ["status: wunschliste"])
}

@Test func vorhandeneGemeinsamWaehlen() throws {
    let funde = ["Tomate", "Möhre", "Musterrübe"].flatMap { Angabenleser.datei("---\ntype: pflanze\nhoehe_cm: 33\n---\n# \($0)", dateiname: "x") }
    var vorschau = Importvorschau(pflanzen: funde, bibliothek: bibliothek)
    #expect(vorschau.ergebnis.map(\.name) == ["Musterrübe"] && vorschau.wahlFuerVorhandene == .nichts)
    vorschau.wahlFuerVorhandene = .ersetzen
    #expect(vorschau.ergebnis.map(\.hoeheBis) == [33, 33, 33])
    vorschau.wahl[funde[0].id] = .nichts
    #expect(vorschau.wahlFuerVorhandene == nil && vorschau.ergebnis.count == 2)
}

// MARK: - Sicherung und ältere Daten

@MainActor @Test func sicherungMitAnbauUndAnzucht() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    Beispielgarten.anlegen(in: quelle.kontext)
    let geplant = try #require(quelle.anbauten().last)
    try quelle.pflanzen(geplant)
    let daten = try GartenSicherung.exportieren(quelle.kontext)
    for _ in 1...2 { try GartenSicherung.wiederherstellen(daten, datenVersion: GartenSicherung.datenVersion, in: ziel.kontext) }
    // Die Datei kennt nur ganze Sekunden, deshalb beide Seiten als Datei vergleichen.
    func zeilen(_ d: GartenDienst, _ teil: String) throws -> Set<String> {
        let wurzel = try #require(JSONSerialization.jsonObject(with: GartenSicherung.exportieren(d.kontext)) as? [String: [Any]])
        return Set(try #require(wurzel[teil]).map { String(decoding: try JSONSerialization.data(withJSONObject: $0, options: .sortedKeys), as: UTF8.self) })
    }
    #expect(try zeilen(quelle, "anbauten").count == 6 && zeilen(quelle, "anzuchten").count == 2)
    for teil in ["anbauten", "anzuchten"] { #expect(try zeilen(quelle, teil) == zeilen(ziel, teil)) }
    #expect(try ziel.anbauten().contains { $0.pflanze != nil && $0.beet != nil })
    try ziel.allesLoeschen()
    #expect(try ziel.anbauten().isEmpty && ziel.anzuchten().isEmpty)
}

/// Sicherungen aus MG7 (Version 5) kennen weder Anbauplan noch Anzucht.
@MainActor @Test func sicherungAusMG7LaesstSichLesen() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    Beispielgarten.anlegen(in: quelle.kontext)
    try anbau("Wird ersetzt", try beet(in: ziel), .now, in: ziel)
    var alt = try #require(JSONSerialization.jsonObject(with: GartenSicherung.exportieren(quelle.kontext)) as? [String: Any])
    for neu in ["anbauten", "anzuchten"] { #expect(alt.removeValue(forKey: neu) != nil) }
    try GartenSicherung.wiederherstellen(JSONSerialization.data(withJSONObject: alt), datenVersion: 5, in: ziel.kontext)
    #expect(try ziel.anbauten().isEmpty && ziel.ernten().count == quelle.ernten().count)
}

/// Datenmodell von MG7, soweit es sich mit MG8 ändert.
private enum StandMG7 {
    @Model final class Beet {
        var kennung: UUID = UUID()
        var name: String = ""
        @Relationship(deleteRule: .nullify, inverse: \Pflanze.beet) var pflanzen: [Pflanze]?
        init() {}
    }

    @Model final class Pflanze {
        var kennung: UUID = UUID()
        var name: String = ""
        var beet: Beet?
        init() {}
    }

    @Model final class Lagerartikel {
        var kennung: UUID = UUID()
        var name: String = ""
        var gruppe: String = "verbrauch"
        var menge: Double = 0
        @Relationship(deleteRule: .cascade, inverse: \Keimtest.artikel) var keimtests: [Keimtest]?
        init() {}
    }

    @Model final class Keimtest {
        var kennung: UUID = UUID()
        var geprueft: Int = 10
        var gekeimt: Int = 0
        var artikel: Lagerartikel?
        init() {}
    }
}

@MainActor @Test func datenAusMG7BleibenErhalten() throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "GartenMG7-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let datei = ordner.appending(path: "Test.store")
    do {
        let schema = Schema([StandMG7.Beet.self, StandMG7.Pflanze.self, StandMG7.Lagerartikel.self, StandMG7.Keimtest.self], version: Schema.Version(1, 0, 0))
        let kontext = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(
            schema: schema, url: datei, cloudKitDatabase: .none)))
        let beet = StandMG7.Beet(), tomate = StandMG7.Pflanze(), saat = StandMG7.Lagerartikel(), test = StandMG7.Keimtest()
        kontext.insert(beet)
        kontext.insert(tomate)
        kontext.insert(saat)
        kontext.insert(test)
        (beet.name, tomate.name, tomate.beet) = ("Hochbeet", "Tomate", beet)
        (saat.name, saat.gruppe, saat.menge, test.gekeimt, test.artikel) = ("Radieschen", "saatgut", 2, 8, saat)
        try kontext.save()
    }
    let schema = Schema(versionedSchema: Speicher.EigeneDatenV1.self)
    let dienst = GartenDienst(kontext: ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(
        schema: schema, url: datei, cloudKitDatabase: .none))))
    let beet = try #require(dienst.beete().first), saat = try #require(dienst.lagerartikel().first)
    #expect(beet.pflanzen?.first?.name == "Tomate" && saat.menge == 2 && saat.tests.first?.prozent == 80)
    #expect(try dienst.anbauten().isEmpty && dienst.anzuchten().isEmpty)
    try anbau("Möhre", beet, .now, nil, .geplant, in: dienst)
    var e = AnzuchtEntwurf()
    e.waehlen(saat)
    e.gesaet = "10"
    try dienst.sichern(e)
    #expect(beet.anbauten?.count == 1 && saat.anzuchten?.count == 1)
}
