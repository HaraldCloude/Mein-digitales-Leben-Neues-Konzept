// Logik-Tests für eigene Aufgaben, Serien, Vorlagen und Sicherung (Etappe ML2). Nur erfundene Daten.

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

private func tag(_ t: Int, _ monat: Int = 12, jahr: Int = 2026, stunde: Int = 12) -> Date {
    zeit.kalender.date(from: DateComponents(year: jahr, month: monat, day: t, hour: stunde))!
}

@MainActor private func neuerDienst() -> AufgabenDienst {
    AufgabenDienst(kontext: ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true).speicher), zeit: zeit)
}

private func entwurf(_ titel: String, am datum: Date? = nil, _ wiederholung: Wiederholung = .einmalig) -> AufgabeEntwurf {
    var e = AufgabeEntwurf(titel: titel, faelligAm: datum)
    e.wiederholung = wiederholung
    return e
}

@MainActor @Test func schnelleAufgabeBrauchtNurEinenTitel() throws {
    let dienst = neuerDienst()
    #expect(!AufgabeEntwurf(titel: "  ").gueltig)
    let aufgabe = try dienst.sichern(entwurf(" Blumen kaufen "))
    #expect(aufgabe.titel == "Blumen kaufen")
    #expect(aufgabe.faelligAm == nil)
    #expect(aufgabe.stufe == .normal)
    #expect(aufgabe.dauer == 15)
    #expect(aufgabe.stand == .offen)
}

@MainActor @Test func abhakenUndRueckgaengig() throws {
    let dienst = neuerDienst()
    var e = entwurf("Belege", am: tag(13))
    e.checkliste = [Checkpunkt(titel: "Rechnungen"), Checkpunkt(titel: "  ")]
    let aufgabe = try dienst.sichern(e)
    #expect(aufgabe.checkliste.count == 1)                                  // leere Schritte entfallen
    try dienst.schalte(aufgabe.checkliste[0], bei: aufgabe)
    try dienst.setze(.wartend, bei: aufgabe)
    try dienst.abhaken(aufgabe, jetzt: tag(15))
    #expect(aufgabe.erledigtAm == tag(15))
    try dienst.rueckgaengig(try #require(dienst.abschluesse().first))
    #expect(aufgabe.erledigtAm == nil)
    #expect(aufgabe.faelligAm == tag(13))
    #expect(aufgabe.stand == .wartend)
    #expect(aufgabe.checkliste[0].erledigt)
    #expect(try dienst.abschluesse().isEmpty)
}

@MainActor @Test func serieBehaeltIhrenTakt() throws {
    let dienst = neuerDienst()
    let aufgabe = try dienst.sichern(entwurf("Müll", am: tag(14), .wochen(1)))
    // Einmal verschoben und spät erledigt: Der nächste Termin ist wieder ein Montag.
    try dienst.aufMorgen(aufgabe, jetzt: tag(15))
    #expect(aufgabe.faelligAm == tag(16))
    let erster = try dienst.abhaken(aufgabe, jetzt: tag(17))
    #expect(aufgabe.faelligAm == tag(21))
    #expect(aufgabe.erledigtAm == nil)
    // Einen künftigen Termin überspringen.
    try dienst.abhaken(aufgabe, uebersprungen: true, jetzt: tag(18))
    #expect(aufgabe.faelligAm == tag(28))
    #expect(aufgabe.verlauf.first?.uebersprungen == true)
    // Nur der letzte Eintrag lässt sich zurücknehmen.
    try dienst.rueckgaengig(try #require(dienst.abschluesse().first { $0.kennung == erster }))
    #expect(aufgabe.faelligAm == tag(28))
    try dienst.rueckgaengig(try #require(aufgabe.verlauf.first))
    #expect(aufgabe.faelligAm == tag(21))
}

@MainActor @Test func serieAbDemAbhakenUndVersaeumteTermine() throws {
    let dienst = neuerDienst()
    var e = entwurf("Filter reinigen", am: tag(1), .tage(10))
    let fest = try dienst.sichern(e)
    #expect(dienst.versaeumt(fest, jetzt: tag(22)) == 2)                     // 11. und 21.
    e.abErledigung = true
    let frei = try dienst.sichern(e)
    #expect(dienst.versaeumt(frei, jetzt: tag(22)) == 0)
    try dienst.abhaken(fest, jetzt: tag(22))
    try dienst.abhaken(frei, jetzt: tag(22))
    #expect(fest.faelligAm == tag(31))
    #expect(frei.faelligAm == tag(1, 1, jahr: 2027))
}

@MainActor @Test func bearbeitenLaesstDenTaktStehen() throws {
    let dienst = neuerDienst()
    let aufgabe = try dienst.sichern(entwurf("Miete prüfen", am: tag(31, 1), .monate(1)))
    try dienst.abhaken(aufgabe, jetzt: tag(31, 1))
    #expect(aufgabe.faelligAm == tag(28, 2))
    var e = AufgabeEntwurf(aufgabe)
    e.notiz = "Neuer Text"
    try dienst.sichern(e, in: aufgabe)
    try dienst.abhaken(aufgabe, jetzt: tag(28, 2))
    #expect(aufgabe.faelligAm == tag(31, 3))                                // nicht der 28. März
    e = AufgabeEntwurf(aufgabe)
    (e.wiederholung, e.mitTermin) = (.einmalig, false)
    try dienst.sichern(e, in: aufgabe)
    #expect(aufgabe.faelligAm == nil)
    #expect(aufgabe.rhythmus == .einmalig)
}

@MainActor @Test func ansichtenUndReihenfolge() throws {
    let dienst = neuerDienst()
    func anlegen(_ titel: String, _ datum: Date?, _ stufe: Prioritaet = .normal) throws {
        var e = entwurf(titel, am: datum)
        e.prioritaet = stufe
        try dienst.sichern(e)
    }
    try anlegen("B normal", tag(15))
    try anlegen("A normal", tag(15))
    try anlegen("Wichtig", tag(15), .sehrHoch)
    try anlegen("Alt", tag(1))
    try anlegen("Siebter Tag", tag(21))
    try anlegen("Achter Tag", tag(22))
    try anlegen("Irgendwann", nil)
    try dienst.setze(.wartend, bei: try #require(dienst.aufgaben().first { $0.titel == "Irgendwann" }))
    func titel(_ sicht: Aufgabensicht) throws -> [[String]] {
        Aufgabenliste.abschnitte(try dienst.aufgaben(), sicht: sicht, jetzt: tag(15), zeit: zeit).map { $0.aufgaben.map(\.titel) }
    }
    let heute = ["Wichtig", "A normal", "B normal"]
    #expect(try titel(.heute) == [["Alt"], heute])
    #expect(try titel(.siebenTage) == [["Alt"], heute, ["Siebter Tag"]])
    #expect(try titel(.alle) == [["Alt"], heute, ["Siebter Tag", "Achter Tag"], ["Irgendwann"]])
    #expect(try titel(.ohneTermin) == [["Irgendwann"]])
    #expect(try titel(.wartend) == [["Irgendwann"]])
    let alt = try #require(dienst.aufgaben().first { $0.titel == "Alt" })
    #expect(Aufgabenliste.passt(alt, suche: " al ", kategorie: nil))
    #expect(!Aufgabenliste.passt(alt, suche: "", kategorie: .garten))
}

@MainActor @Test func vorlagen() throws {
    #expect(Vorlagenkatalog.gruppen.count == 16)
    #expect(Set(Vorlagenkatalog.gruppen.flatMap(\.vorlagen).map(\.titel)).count == 48)
    let dienst = neuerDienst()
    var e = entwurf("Wochenputz", am: tag(15), .wochen(2))
    (e.prioritaet, e.kategorie, e.dauer, e.checkliste) = (.hoch, .haushalt, 90, [Checkpunkt(titel: "Bad", erledigt: true)])
    try dienst.alsVorlage(try dienst.sichern(e))
    var neu = AufgabeEntwurf()
    neu.uebernehmen(try #require(dienst.vorlagen().first))
    #expect(neu.titel == "Wochenputz" && neu.prioritaet == .hoch && neu.kategorie == .haushalt && neu.dauer == 90)
    #expect(neu.wiederholung == .wochen(2) && neu.mitTermin)
    #expect(neu.checkliste.map(\.titel) == ["Bad"] && neu.checkliste[0].erledigt == false)
}

@MainActor @Test func loeschenBehaeltDenVerlauf() throws {
    let dienst = neuerDienst()
    let aufgabe = try dienst.sichern(entwurf("Müll", am: tag(14), .wochen(1)))
    try dienst.abhaken(aufgabe, jetzt: tag(14))
    try dienst.loeschen(aufgabe)
    #expect(try dienst.aufgaben().isEmpty)
    #expect(try dienst.abschluesse().map(\.titel) == ["Müll"])
    try Speicher.leeren(dienst.kontext)
    #expect(try dienst.abschluesse().isEmpty)
}

@MainActor @Test func sicherungHinUndZurueck() throws {
    let dienst = neuerDienst()
    var e = entwurf("Belege", am: tag(14), .monate(3))
    (e.notiz, e.prioritaet, e.kategorie, e.checkliste) = ("Ordner", .niedrig, .finanzen, [Checkpunkt(titel: "Spenden", erledigt: true)])
    let aufgabe = try dienst.sichern(e)
    try dienst.alsVorlage(aufgabe)
    try dienst.abhaken(aufgabe, jetzt: tag(14))
    let einmalig = try dienst.sichern(entwurf("Einmal"))
    try dienst.abhaken(einmalig, jetzt: tag(15))
    let daten = try LebenSicherung.exportieren(dienst.kontext)

    let ziel = neuerDienst()
    try ziel.sichern(entwurf("Wird ersetzt"))
    try LebenSicherung.wiederherstellen(daten, datenVersion: 1, in: ziel.kontext)
    // Verglichen wird ohne Bruchteile von Sekunden und unabhängig von der Reihenfolge gleicher Zeiten.
    func geordnet(_ inhalt: LebenSicherung.Inhalt) throws -> LebenSicherung.Inhalt {
        var i = inhalt
        i.aufgaben.sort { $0.kennung.uuidString < $1.kennung.uuidString }
        i.abschluesse.sort { $0.kennung.uuidString < $1.kennung.uuidString }
        return i
    }
    let leser = JSONDecoder()
    leser.dateDecodingStrategy = .iso8601
    let vorher = try geordnet(leser.decode(LebenSicherung.Inhalt.self, from: daten))
    #expect(try geordnet(LebenSicherung.inhalt(ziel.kontext)) == vorher)
    #expect(vorher.aufgaben.count == 2 && vorher.abschluesse.count == 2 && vorher.vorlagen.count == 1)
    #expect(try ziel.abschluesse().allSatisfy { $0.aufgabe != nil })

    // Eine unlesbare Sicherung verändert nichts.
    #expect(throws: (any Error).self) { try LebenSicherung.wiederherstellen(Data("{}".utf8), datenVersion: 1, in: ziel.kontext) }
    #expect(try ziel.aufgaben().count == 2)
}

/// Die Datei liegt im eigenen Ordner der App, nicht im gemeinsamen der App-Gruppe (D106).
@Test func speicherLiegtNichtInDerAppGruppe() {
    #expect(!Speicher.konfiguration(fluechtig: false).url.path.contains("Group Containers"))
}

@Test func aufgabenDerAppsBisZumEndeDerAnsicht() {
    let meldung = Meldungen(app: .meinGarten, geschriebenAm: tag(15), aufgaben: [
        Tagesaufgabe(id: "1", titel: "Gießen", faelligAm: tag(15)),
        Tagesaufgabe(id: "2", titel: "Hecke", faelligAm: tag(20)),
    ])
    #expect(FaelligeAufgabe.auswahl([meldung], jetzt: tag(15), zeit: zeit).map(\.aufgabe.titel) == ["Gießen"])
    #expect(FaelligeAufgabe.auswahl([meldung], jetzt: tag(15), bis: tag(22), zeit: zeit).map(\.aufgabe.titel) == ["Gießen", "Hecke"])
}
