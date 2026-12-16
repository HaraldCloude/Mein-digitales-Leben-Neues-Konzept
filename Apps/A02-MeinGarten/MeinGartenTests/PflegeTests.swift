// Logik-Tests für Arbeitsvorlagen, Zeitmessung, Urlaubsvertretung, Wasser, Boden und Kompost, Etappe MG9. Eingaben sind erfunden.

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

@MainActor private func beet(_ name: String = "Testbeet", groesse: Double? = nil, garten: Garten? = nil, in dienst: GartenDienst) throws -> Beet {
    let b = Beet()
    dienst.kontext.insert(b)
    (b.name, b.groesse, b.garten) = (name, groesse, garten)
    try dienst.kontext.save()
    return b
}

@MainActor private func garten(_ name: String, in dienst: GartenDienst) throws -> Garten {
    var e = GartenEntwurf()
    e.name = name
    return try dienst.sichern(e)
}

@MainActor private func arbeit(_ titel: String, _ am: Date, _ rhythmus: ArbeitEntwurf.Rhythmus = .einmalig, in dienst: GartenDienst) throws -> Gartenarbeit {
    var e = ArbeitEntwurf()
    (e.titel, e.faelligAm, e.rhythmus) = (titel, am, rhythmus)
    return try dienst.sichern(e)
}

// MARK: - Vorlagen

@Test func vorlagenSindVollstaendig() {
    let alle = Arbeitsvorlage.mitgeliefert
    #expect(alle.count == 48 && Set(alle.map(\.id)).count == 48 && Set(alle.map(\.name)).count == 48)
    #expect(alle.allSatisfy { $0.gruppe != nil && !$0.schritte.isEmpty && $0.geplanteMinuten == 15 })
    #expect(Set(alle.compactMap(\.gruppe)) == Set(Vorlagengruppe.allCases))
    let schnitt = alle.filter { $0.schnittrecht == true }.map(\.name)
    #expect(Set(schnitt) == ["Erziehungsschnitt", "Erhaltungsschnitt", "Verjüngungsschnitt", "Heckenpflege", "Brutkontrolle"])
    #expect(alle.filter { $0.passt(zu: "gießkanne") }.contains { $0.name == "Pflanzen setzen" })
}

@Test func schutzzeitNachGesetz() {
    #expect(!Schnittrecht.schutzzeit(tag(2026, 2, 28)) && Schnittrecht.schutzzeit(tag(2026, 3, 1)))
    #expect(Schnittrecht.schutzzeit(tag(2026, 9, 30)) && !Schnittrecht.schutzzeit(tag(2026, 10, 1)))
}

@MainActor @Test func vorlageWirdInDieArbeitKopiert() throws {
    let dienst = neuerDienst()
    let mulchen = try #require(Arbeitsvorlage.mitgeliefert.first { $0.name == "Mulchen" })
    let a = try dienst.sichern(ArbeitEntwurf(mulchen))
    #expect(a.titel == "Mulchen" && a.vorlage == mulchen.id && zeilen(a.anleitung) == mulchen.schritte && a.geplanteMinuten == 15)

    var e = VorlagenEntwurf(mulchen)
    #expect(e.gueltig)
    (e.name, e.schritte, e.minuten) = (" Mein Mulch ", "Holen\n\n  Verteilen ", "0")
    #expect(!e.gueltig)
    e.minuten = "20"
    let eigene = try dienst.sichern(e)
    #expect(eigene.name == "Mein Mulch" && eigene.vorlage.schritte == ["Holen", "Verteilen"] && eigene.vorlage.eigen)
    let b = try dienst.sichern(ArbeitEntwurf(eigene.vorlage))
    #expect(try dienst.eigeneVorlagen().finde(b.vorlage)?.name == "Mein Mulch")
    try dienst.loeschen(eigene)
    #expect(try dienst.eigeneVorlagen().finde(b.vorlage) == nil && zeilen(b.anleitung) == ["Holen", "Verteilen"])
}

// MARK: - Zeit und Ausführung

@MainActor @Test func zeitLaeuftMitPausen() throws {
    let dienst = neuerDienst(), start = tag(2026, 5, 4)
    let a = try arbeit("Jäten", start, in: dienst)
    try dienst.zeitStarten(a, jetzt: start)
    try dienst.zeitStarten(a, jetzt: start.addingTimeInterval(60))            // läuft schon
    try dienst.zeitAnhalten(a, jetzt: start.addingTimeInterval(600))
    #expect(a.sekunden(start.addingTimeInterval(5_000)) == 600)
    try dienst.zeitStarten(a, jetzt: start.addingTimeInterval(1_000))
    #expect(a.sekunden(start.addingTimeInterval(1_300)) == 900)
    #expect(AusfuehrungEntwurf(a, jetzt: start.addingTimeInterval(1_300)).minuten == "15")
    #expect(a.sekunden(start) == 600)                                         // zurückgestellte Uhr
    try dienst.zeitVerwerfen(a)
    #expect(!a.gemesseneZeit && AusfuehrungEntwurf(a).minuten.isEmpty)
}

@MainActor @Test func teilweiseBleibtFaellig() throws {
    let dienst = neuerDienst()
    let a = try arbeit("Hecke", tag(2026, 10, 5), in: dienst)
    try dienst.zeitStarten(a, jetzt: tag(2026, 10, 5))
    var e = AusfuehrungEntwurf(a, jetzt: tag(2026, 10, 5).addingTimeInterval(1_800))
    (e.teilweise, e.personen, e.notiz) = (true, 2, " halb ")
    try dienst.erledigen(a, e)
    let eintrag = try #require(a.verlauf.first)
    #expect(!a.abgeschlossen && a.faelligAm == tag(2026, 10, 5) && !a.gemesseneZeit)
    #expect(eintrag.minuten == 30 && eintrag.personenMinuten == 60 && eintrag.notiz == "halb" && eintrag.teilweise)

    // Schlichtes Abhaken trägt keine Dauer ein.
    try dienst.abhaken(a, jetzt: tag(2026, 10, 6))
    #expect(a.abgeschlossen && a.verlauf.count == 2 && a.verlauf[0].minuten == nil)
    let zeit = Arbeitszeit(a.verlauf)
    #expect(zeit.erledigungen == 2 && zeit.mitDauer == 1 && zeit.minuten == 30 && zeit.personenMinuten == 60)
    #expect(throws: (any Error).self) { try dienst.erledigen(a, AusfuehrungEntwurf(a)) }
    try dienst.rueckgaengig(a.verlauf[0])
    #expect(!a.abgeschlossen && a.verlauf.count == 1)
}

@MainActor @Test func berichtigenMerktDieAenderung() throws {
    let dienst = neuerDienst()
    let a = try arbeit("Gießen", tag(2026, 6, 1), .tage, in: dienst)
    try dienst.abhaken(a, jetzt: tag(2026, 6, 1))
    let eintrag = try #require(a.verlauf.first), naechster = a.faelligAm
    try dienst.berichtigen(eintrag, AusfuehrungEntwurf(eintrag))
    #expect(eintrag.geaendertAm == nil)                                       // nichts geändert
    var e = AusfuehrungEntwurf(eintrag)
    e.minuten = "25"
    try dienst.berichtigen(eintrag, e, jetzt: tag(2026, 6, 2))
    #expect(eintrag.minuten == 25 && eintrag.geaendertAm == tag(2026, 6, 2) && a.faelligAm == naechster)
    #expect(["0", "-5", "1441", "abc", "1,5"].allSatisfy { !Minuteneingabe($0).gueltig } && Minuteneingabe(" ").gueltig)
    #expect(dauerText(45) == "45 min" && dauerText(60) == "1 h" && dauerText(125) == "2 h 5 min")
}

// MARK: - Urlaubsvertretung

@MainActor @Test func vertretungRechnetTermineWeiter() throws {
    let dienst = neuerDienst(), heute = tag(2026, 7, 1)
    var e = ArbeitEntwurf()
    (e.titel, e.faelligAm, e.rhythmus, e.abstand, e.anleitung) = ("Gießen", tag(2026, 6, 28), .tage, 3, "Kanne füllen\nLangsam gießen")
    let giessen = try dienst.sichern(e)
    _ = try arbeit("Rasen", tag(2026, 7, 12), in: dienst)
    _ = try arbeit("Vorher", tag(2026, 7, 3), in: dienst)
    _ = try arbeit("Später", tag(2026, 8, 1), in: dienst)
    let alle = try dienst.arbeiten()
    let plan = Vertretungsplan(alle, von: tag(2026, 7, 5), bis: tag(2026, 7, 14), jetzt: heute)
    #expect(plan.vorher == ["Vorher"] && Set(plan.posten.map(\.titel)) == ["Gießen", "Rasen"])
    // Überfällig: heute nachgeholt, dann alle drei Tage.
    let tage = try #require(plan.posten.first { $0.titel == "Gießen" }).tage
    #expect(tage.map { Calendar.current.component(.day, from: $0) } == [7, 10, 13])

    let text = plan.text(von: tag(2026, 7, 5), bis: tag(2026, 7, 14), auswahl: [giessen.kennung], mitAnleitung: true, hinweis: " Schlüssel im Topf ")
    #expect(text.contains("5. Juli 2026 bis 14. Juli 2026") && text.contains("Schlüssel im Topf") && text.contains("1. Kanne füllen"))
    #expect(!text.contains("Rasen"))
    #expect(!plan.text(von: heute, bis: heute, auswahl: [giessen.kennung], mitAnleitung: false, hinweis: "").contains("Kanne"))
    #expect(try dienst.arbeiten().allSatisfy { !$0.abgeschlossen && $0.verlauf.isEmpty })
}

// MARK: - Wasser und Boden

@MainActor @Test func wasserzufuhrJeBeet() throws {
    let dienst = neuerDienst(), g = try garten("Haus", in: dienst)
    let gross = try beet("Groß", groesse: 2.5, garten: g, in: dienst), ohne = try beet("Ohne Größe", garten: g, in: dienst)
    func eintrag(_ art: Wasserart, _ ort: UUID, _ menge: String, _ am: Date, _ quelle: Wasserquelle? = nil) throws {
        var e = WasserEntwurf(art, ort: ort)
        (e.menge, e.datum, e.quelle) = (menge, am, quelle)
        try dienst.sichern(e)
    }
    try eintrag(.gegossen, gross.kennung, "25", tag(2026, 7, 2), .regenwasser)
    try eintrag(.gegossen, ohne.kennung, "10", tag(2026, 7, 2))
    try eintrag(.gegossen, gross.kennung, "99", tag(2026, 6, 1))              // vor dem Zeitraum
    try eintrag(.regen, g.kennung, "6,5", tag(2026, 7, 3))
    let z = Wasserzufuhr(try dienst.wasser(), beete: [gross, ohne], ab: tag(2026, 7, 1))
    #expect(z.zeilen[0].gegossen == 10 && z.zeilen[0].regen == 6.5 && z.zeilen[0].summe == 16.5)
    #expect(z.zeilen[1].liter == 10 && z.zeilen[1].gegossen == nil && z.zeilen[1].summe == nil)
    #expect(z.liter == 35 && z.jeQuelle[.regenwasser] == 25 && z.jeQuelle[nil] == 10)

    var e = WasserEntwurf(.gegossen, ort: gross.kennung)
    e.menge = "0"
    #expect(!e.gueltig)
    e.art = .regen
    #expect(e.mengeGelesen == 0)
    #expect(throws: (any Error).self) { try dienst.sichern(e) }              // Regen braucht einen Garten
    #expect(try dienst.wasser().count == 4)
}

@MainActor @Test func messwerteMitGrenzen() throws {
    let dienst = neuerDienst(), b = try beet(in: dienst)
    var m = MessungEntwurf()
    for (text, gut) in [("6,5", true), ("14", true), ("14,1", false), ("-1", false), ("", false), ("sauer", false)] {
        m.wert = text
        #expect(m.gueltig == gut, "\(text)")
    }
    m.wert = "6,5"
    try dienst.eintragen(m, bei: b)
    m.groesse = .temperatur
    m.wert = "-3,5"
    #expect(m.einheit == "°C" && m.gueltig)
    try dienst.eintragen(m, bei: b)
    m.groesse = .sonstige
    (m.wert, m.tiefe) = ("2", "600")
    #expect(!m.gueltig)
    (m.eigenerName, m.tiefe) = ("Bor", "")
    #expect(m.gueltig)
    #expect(b.bodenKurz.contains("pH-Wert 6,5") && Set((b.messungen ?? []).map(\.reihe)).count == 2)
}

@MainActor @Test func duengungGehtNurMitDeckungVomBestandAb() throws {
    let dienst = neuerDienst(), b = try beet(in: dienst)
    var l = LagerEntwurf()
    (l.name, l.gruppe, l.einheit, l.menge) = ("Hornspäne", .duenger, .kilogramm, "2")
    let artikel = try dienst.sichern(l)
    var e = GabeEntwurf()
    e.waehlen(artikel)
    e.menge = "2,5"
    #expect(!e.gueltig(bestand: artikel.menge))
    #expect(throws: (any Error).self) { try dienst.eintragen(e, bei: b) }
    #expect(artikel.menge == 2 && (b.gaben ?? []).isEmpty)
    e.menge = "0,5"
    let gabe = try dienst.eintragen(e, bei: b)
    #expect(artikel.menge == 1.5 && artikel.verlauf.first?.menge == -0.5 && gabe.ausBestand && gabe.bezeichnung == "Hornspäne")
    try dienst.loeschen(gabe)
    #expect(artikel.menge == 1.5)

    var frei = GabeEntwurf()
    frei.art = .mulch
    #expect(try dienst.eintragen(frei, bei: b).mengeText == "Menge unbekannt")
}

@MainActor @Test func kompostPhaseNurVonHand() throws {
    let dienst = neuerDienst()
    var k = KompostEntwurf()
    #expect(!k.gueltig)
    (k.name, k.begonnenAm) = ("Haufen", tag(2020, 1, 1))
    let kompost = try dienst.sichern(k)
    var e = KompostereignisEntwurf()
    (e.art, e.wert) = (.temperatur, "101")
    #expect(!e.gueltig)
    e.wert = "55"
    try dienst.eintragen(e, bei: kompost)
    e.art = .reif                                                             // der alte Wert gehört nicht dazu
    #expect(try dienst.eintragen(e, bei: kompost).wert == nil)
    #expect(kompost.kompostphase == .befuellen && kompost.verlauf.count == 2)
    try dienst.loeschen(kompost)
    #expect(try dienst.komposte().isEmpty && dienst.kontext.fetchCount(FetchDescriptor<Kompostereignis>()) == 0)
}

@MainActor @Test func geloeschtesBeetLaesstEintraegeStehen() throws {
    let dienst = neuerDienst(), g = try garten("Haus", in: dienst), b = try beet("Altes Beet", groesse: 1, garten: g, in: dienst)
    var w = WasserEntwurf(.gegossen, ort: b.kennung)
    w.menge = "5"
    try dienst.sichern(w)
    var r = WasserEntwurf(.regen, ort: g.kennung)
    r.menge = "3"
    try dienst.sichern(r)
    var m = MessungEntwurf()
    m.wert = "7"
    try dienst.eintragen(m, bei: b)
    try dienst.eintragen(GabeEntwurf(), bei: b)
    try dienst.loeschen(g)
    #expect(try Set(dienst.wasser().map(\.ort)) == ["Altes Beet", "Haus"])
    #expect(try dienst.messungen().first?.beetName == "Altes Beet" && dienst.gaben().first?.beetName == "Altes Beet")
}

// MARK: - Sicherung und ältere Daten

private let neueTeile = ["arbeitsvorlagen", "wasser", "messungen", "gaben", "komposte", "kompostereignisse"]

@MainActor @Test func sicherungMitPflegeUndBoden() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    Beispielgarten.anlegen(in: quelle.kontext)
    try quelle.zeitStarten(try #require(quelle.arbeiten().first))
    let daten = try GartenSicherung.exportieren(quelle.kontext)
    for _ in 1...2 { try GartenSicherung.wiederherstellen(daten, datenVersion: GartenSicherung.datenVersion, in: ziel.kontext) }
    func teile(_ d: GartenDienst, _ teil: String) throws -> Set<String> {
        let wurzel = try #require(JSONSerialization.jsonObject(with: GartenSicherung.exportieren(d.kontext)) as? [String: [Any]])
        return Set(try #require(wurzel[teil]).map { String(decoding: try JSONSerialization.data(withJSONObject: $0, options: .sortedKeys), as: UTF8.self) })
    }
    for teil in neueTeile + ["arbeiten", "erledigungen", "beete"] {
        #expect(try !teile(quelle, teil).isEmpty && teile(quelle, teil) == teile(ziel, teil), "\(teil)")
    }
    try ziel.allesLoeschen()
    for teil in neueTeile { #expect(try teile(ziel, teil).isEmpty, "\(teil)") }
}

/// Sicherungen aus MG8 (Version 6) kennen weder Dauer noch Wasser, Boden oder Kompost.
@MainActor @Test func sicherungAusMG8LaesstSichLesen() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    Beispielgarten.anlegen(in: quelle.kontext)
    Beispielgarten.anlegen(in: ziel.kontext)
    var alt = try #require(JSONSerialization.jsonObject(with: GartenSicherung.exportieren(quelle.kontext)) as? [String: Any])
    for neu in neueTeile { #expect(alt.removeValue(forKey: neu) != nil) }
    for (teil, felder) in ["arbeiten": ["vorlage", "anleitung", "geplanteMinuten", "zeitSeit", "zeitGesammelt"],
                           "erledigungen": ["art", "minuten", "geplanteMinuten", "personen", "teilweise", "notiz", "geaendertAm"],
                           "beete": ["bodenart", "humus", "verdichtung", "wasserabzug", "bodennotiz"]] {
        alt[teil] = try #require(alt[teil] as? [[String: Any]]).map { $0.filter { !felder.contains($0.key) } }
    }
    try GartenSicherung.wiederherstellen(JSONSerialization.data(withJSONObject: alt), datenVersion: 6, in: ziel.kontext)
    #expect(try ziel.wasser().isEmpty && ziel.komposte().isEmpty && ziel.eigeneVorlagen().isEmpty)
    #expect(try ziel.arbeiten().count == quelle.arbeiten().count)
    #expect(try ziel.erledigungen().allSatisfy { $0.personen == 1 && !$0.teilweise && $0.minuten == nil })
}

/// Datenmodell von MG8, soweit es sich mit MG9 ändert.
private enum StandMG8 {
    @Model final class Beet {
        var kennung: UUID = UUID()
        var name: String = ""
        @Relationship(deleteRule: .nullify, inverse: \Gartenarbeit.beet) var arbeiten: [Gartenarbeit]?
        init() {}
    }

    @Model final class Gartenarbeit {
        var kennung: UUID = UUID()
        var titel: String = ""
        var beet: Beet?
        @Relationship(deleteRule: .nullify, inverse: \Erledigung.arbeit) var erledigungen: [Erledigung]?
        init() {}
    }

    @Model final class Erledigung {
        var kennung: UUID = UUID()
        var titel: String = ""
        var arbeit: Gartenarbeit?
        init() {}
    }
}

@MainActor @Test func datenAusMG8BleibenErhalten() throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "GartenMG8-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let datei = ordner.appending(path: "Test.store")
    do {
        let schema = Schema([StandMG8.Beet.self, StandMG8.Gartenarbeit.self, StandMG8.Erledigung.self], version: Schema.Version(1, 0, 0))
        let kontext = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: datei, cloudKitDatabase: .none)))
        let b = StandMG8.Beet(), a = StandMG8.Gartenarbeit(), e = StandMG8.Erledigung()
        kontext.insert(b); kontext.insert(a); kontext.insert(e)
        (b.name, a.titel, a.beet, e.titel, e.arbeit) = ("Altes Beet", "Alte Arbeit", b, "Alte Arbeit", a)
        try kontext.save()
    }
    let schema = Schema(versionedSchema: Speicher.EigeneDatenV1.self)
    let dienst = GartenDienst(kontext: ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: datei, cloudKitDatabase: .none))))
    let a = try #require(dienst.arbeiten().first)
    #expect(a.titel == "Alte Arbeit" && a.beet?.name == "Altes Beet" && a.beet?.bodenart == nil && !a.gemesseneZeit && a.anleitung.isEmpty)
    let e = try #require(a.verlauf.first)
    #expect(e.minuten == nil && e.personen == 1 && !e.teilweise && e.notiz.isEmpty)
}
