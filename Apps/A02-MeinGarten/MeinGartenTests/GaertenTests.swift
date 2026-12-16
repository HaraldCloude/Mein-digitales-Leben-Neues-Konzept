// Logik-Tests für Gärten, Bereiche, Beettypen, Vorlagen und Archiv (Etappe MG4). Nur erfundene Daten.

import Foundation
import LifeConnect
import SwiftData
import Testing
@testable import MeinGarten

@MainActor private func neuerDienst() -> GartenDienst {
    GartenDienst(kontext: ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true).speicher))
}

private func garten(_ name: String, _ groesse: String = "", favorit: Bool = false) -> GartenEntwurf {
    var e = GartenEntwurf()
    (e.name, e.groesse, e.favorit) = (name, groesse, favorit)
    return e
}

private func bereich(_ art: BereichsArt, _ groesse: String = "", in eltern: UUID? = nil) -> BereichEntwurf {
    var e = BereichEntwurf(eltern: eltern)
    (e.art, e.groesse) = (art, groesse)
    return e
}

private func beet(_ name: String, _ groesse: String = "", garten: Garten, bereich: Gartenbereich? = nil) -> BeetEntwurf {
    var e = BeetEntwurf(garten: garten.kennung, bereich: bereich?.kennung)
    (e.name, e.groesse) = (name, groesse)
    return e
}

// MARK: - Kataloge

@Test func katalogeVollstaendig() {
    #expect(GartenArt.allCases.count == 15)                              // 16 mit dem Suchwort „Schrebergarten“
    #expect(GartenArt.kleingarten.suchwoerter.contains("Schrebergarten"))
    #expect(BereichsArt.allCases.count == 24)
    #expect(BeetTyp.allCases.count == 25)                                // 24 und „Rasen“ aus MG1
    #expect(BeetTyp.Merkmal.allCases.flatMap(\.typen).count == 25)
    #expect(MitgelieferteVorlage.alle.count == 23)                       // dazu das leere Formular
    #expect(Set(MitgelieferteVorlage.alle.map(\.name)).count == 23)
}

@Test func mehrereTypenZugleich() {
    let text = BeetTyp.text([.schattenbeet, .hochbeet])
    #expect(BeetTyp.aus(text) == [.hochbeet, .schattenbeet])
    #expect(BeetTyp.aus("hochbeet,gibtEsNicht") == [.hochbeet])
    #expect(BeetTyp.aus("").isEmpty)
}

// MARK: - Gärten und Bereiche

@MainActor @Test func gartenOeffnenOhneAenderungBehaeltAlles() throws {
    let dienst = neuerDienst()
    var e = garten("Hausgarten", "450", favorit: true)
    (e.arten, e.adresse, e.licht, e.ausrichtung) = ([.hausgarten, .ziergarten], "Musterweg 1", .sonne, .suedwest)
    (e.mikroklima, e.zugang, e.wetterort, e.notiz) = ("windig", "Tor links", "Musterstadt", "Notiz")
    let g = try dienst.sichern(e)
    #expect(GartenEntwurf(g) == e)
    #expect(g.beschreibung == "Hausgarten, Ziergarten · 450 m²")
    try dienst.sichern(garten("Balkon"))
    try dienst.sichern(garten("Acker"))
    #expect(try dienst.gaerten().map(\.name) == ["Hausgarten", "Acker", "Balkon"])   // Favoriten zuerst
}

@MainActor @Test func bereicheOhneKreis() throws {
    let dienst = neuerDienst()
    let g = try dienst.sichern(garten("G"))
    let a = try dienst.sichern(bereich(.gemuese), garten: g)
    let b = try dienst.sichern(bereich(.kompost, in: a.kennung), garten: g)
    let c = try dienst.sichern(bereich(.lager, in: b.kennung), garten: g)
    #expect(a.name == "Gemüsebereich")                                   // ohne Namen zählt die Art
    #expect(a.mitNachfahren == [a.kennung, b.kennung, c.kennung])
    #expect(g.obersteBereiche.alsBaum().map(\.tiefe) == [0, 1, 2])
    for ziel in [a, c] {                                                 // weder in sich selbst noch in einem Nachfahren
        var e = BereichEntwurf(a)
        e.eltern = ziel.kennung
        try dienst.sichern(e, in: a, garten: g)
        #expect(a.eltern == nil)
    }
}

@MainActor @Test func bereichLoeschenRuecktInhaltNachOben() throws {
    let dienst = neuerDienst()
    let g = try dienst.sichern(garten("G"))
    let a = try dienst.sichern(bereich(.gemuese), garten: g)
    let b = try dienst.sichern(bereich(.kraeuter, in: a.kennung), garten: g)
    let c = try dienst.sichern(bereich(.kompost, in: b.kennung), garten: g)
    let beet = try dienst.sichern(beet("Beet", garten: g, bereich: b))
    let arbeit = try dienst.sichern(ArbeitEntwurf(zuordnung: .bereich(b.kennung)))
    #expect(arbeit.wofuer == "Kräuterbereich" && arbeit.imGarten == g)
    try dienst.loeschen(b)
    #expect(c.eltern == a && beet.bereich == a)
    #expect(arbeit.bereich == nil && arbeit.garten == g)
}

@MainActor @Test func bereichMussImSelbenGartenLiegen() throws {
    let dienst = neuerDienst()
    let g = try dienst.sichern(garten("G")), h = try dienst.sichern(garten("H"))
    let a = try dienst.sichern(bereich(.gemuese), garten: g)
    let b = try dienst.sichern(beet("Beet", garten: g, bereich: a))
    #expect(b.bereich == a)
    var e = BeetEntwurf(b)
    e.garten = h.kennung
    try dienst.sichern(e, in: b)
    #expect(b.garten == h && b.bereich == nil)
}

@MainActor @Test func gartenLoeschenBehaeltPflanzenUndArbeiten() throws {
    let dienst = neuerDienst()
    Beispielgarten.anlegen(in: dienst.kontext)
    let haus = try #require(try dienst.gaerten().first)
    try dienst.loeschen(haus)
    #expect(try dienst.gaerten().map(\.name) == ["Balkon"])
    #expect(try dienst.beete().isEmpty && dienst.bereiche().isEmpty)
    #expect(try dienst.pflanzen().count == 4 && dienst.arbeiten().count == 4)
    #expect(try dienst.arbeiten().allSatisfy { $0.wofuer == nil })
}

@MainActor @Test func gartenDuplizieren() throws {
    let dienst = neuerDienst()
    Beispielgarten.anlegen(in: dienst.kontext)
    let haus = try #require(try dienst.gaerten().first)
    let kopie = try dienst.duplizieren(haus)
    #expect(kopie.name == "Hausgarten (Kopie)" && !kopie.favorit)
    #expect(kopie.obersteBereiche.alsBaum().map { "\($0.bereich.name) \($0.tiefe)" }
        == haus.obersteBereiche.alsBaum().map { "\($0.bereich.name) \($0.tiefe)" })
    #expect(kopie.aktiveBeete.count == 2 && kopie.aktiveBeete.allSatisfy { $0.bereich?.garten == kopie && $0.aktivePflanzen.isEmpty })
    #expect(haus.aktiveBeete.count == 2 && (haus.bereiche ?? []).count == 3)
}

// MARK: - Flächen

@MainActor @Test func flaechenOhneDoppelteUndUnbekannte() throws {
    let dienst = neuerDienst()
    let g = try dienst.sichern(garten("G", "100"))
    #expect(Flaechen(g).leer)
    let nutz = try dienst.sichern(bereich(.gemuese, "40"), garten: g)
    try dienst.sichern(bereich(.kompost, "5", in: nutz.kennung), garten: g)      // steckt schon in den 40
    try dienst.sichern(beet("Im Nutzgarten", "10", garten: g, bereich: nutz))
    let schatten = try dienst.sichern(bereich(.schatten, "80"), garten: g)       // überlagert, zählt nicht
    try dienst.sichern(beet("Im Schatten", "6", garten: g, bereich: schatten))
    try dienst.sichern(beet("Frei", "4", garten: g))
    var f = Flaechen(g)
    #expect(f.belegt == 50 && f.rest == 50 && f.ohneGroesse == 0 && !f.zuViel)
    #expect(Flaechen(nutz).belegt == 15)

    try dienst.sichern(beet("Unbekannt", garten: g))
    let rasen = try dienst.sichern(bereich(.rasen), garten: g)
    try dienst.sichern(beet("Im Rasen", "51", garten: g, bereich: rasen))
    f = Flaechen(g)
    #expect(f.belegt == 101 && f.ohneGroesse == 2 && f.zuViel)
    #expect(Flaechen(try dienst.sichern(garten("Leer"))).gesamt == nil)
}

// MARK: - Archiv

@MainActor @Test func archivBehaeltDatenUndArbeitenRuhen() throws {
    let dienst = neuerDienst()
    Beispielgarten.anlegen(in: dienst.kontext)
    let haus = try #require(try dienst.gaerten().first)
    let hochbeet = try #require(try dienst.beete().first { $0.name == "Hochbeet Süd" })
    let bald = Date()
    #expect(try Aufgabenmeldung.aufgaben(dienst.arbeiten(), jetzt: bald).count == 4)
    try dienst.archivieren(hochbeet, true)
    #expect(haus.aktiveBeete.map(\.name) == ["Kräuterbeet"])
    #expect(try Aufgabenmeldung.aufgaben(dienst.arbeiten(), jetzt: bald).count == 2)
    #expect((hochbeet.pflanzen ?? []).count == 2)
    try dienst.archivieren(haus, true)
    #expect(try Aufgabenmeldung.aufgaben(dienst.arbeiten(), jetzt: bald).isEmpty)
    #expect(try dienst.standardGarten().name == "Balkon")
    try dienst.archivieren(haus, false)
    try dienst.archivieren(hochbeet, false)
    #expect(try Aufgabenmeldung.aufgaben(dienst.arbeiten(), jetzt: bald).count == 4)
}

// MARK: - Vorlagen

@MainActor @Test func vorlagen() throws {
    let dienst = neuerDienst()
    var e = BeetEntwurf()
    e.anwenden(try #require(MitgelieferteVorlage.alle.first { $0.name == "Hochbeet Gemüse" }))
    #expect(e.name == "Hochbeet Gemüse" && e.typen == [.hochbeet, .gemuese])
    (e.name, e.groesse, e.hoehe, e.zugang) = ("Mein Hochbeet", "2,5", "80", "von allen Seiten")
    let vorlage = try dienst.alsVorlage(dienst.sichern(e))
    var neu = BeetEntwurf()
    neu.name = "Zweites"
    neu.anwenden(vorlage)
    #expect(neu.name == "Zweites")                                       // ein eingetragener Name bleibt
    #expect(neu.typen == e.typen && neu.groesse == "2,5" && neu.hoehe == "80" && neu.zugang == e.zugang)
    try dienst.loeschen(vorlage)
    #expect(try dienst.vorlagen().isEmpty && dienst.beete().count == 1)
}

// MARK: - Wetterort

@MainActor @Test func frostNurAmWetterortDesGartens() throws {
    let dienst = neuerDienst()
    var berg = garten("Berg"), tal = garten("Tal")
    (berg.wetterort, tal.wetterort) = ("Bergdorf", "Talstadt")
    func rose(_ g: Garten?) throws -> Pflanze {
        var e = PflanzeEntwurf(beet: try g.map { try dienst.sichern(beet("Beet", garten: $0)).kennung })
        (e.name, e.frostempfindlich) = ("Rose", true)
        return try dienst.sichern(e)
    }
    let wetter = GartenWetter.aktuell([
        GartenKurzinfo(ort: "Bergdorf", giessenLiter: 0, begruendung: "", frost: "Frost", stand: Date()),
        GartenKurzinfo(ort: "Talstadt", giessenLiter: 5, begruendung: "", frost: nil, stand: Date()),
    ])
    #expect(try rose(dienst.sichern(berg)).frostGefahr(wetter))
    #expect(try !rose(dienst.sichern(tal)).frostGefahr(wetter))
    #expect(try rose(dienst.sichern(garten("Ohne Ort"))).frostGefahr(wetter))   // ohne Zuordnung zählt jeder Ort
    #expect(try rose(nil).frostGefahr(wetter))
}

// MARK: - Sicherung und Übernahme von MG3

@MainActor @Test func sicherungMitGaerten() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    Beispielgarten.anlegen(in: quelle.kontext)
    let hochbeet = try #require(try quelle.beete().first { $0.name == "Hochbeet Süd" })
    try quelle.alsVorlage(hochbeet)
    try quelle.archivieren(hochbeet, true)
    try GartenSicherung.wiederherstellen(GartenSicherung.exportieren(quelle.kontext), datenVersion: 3, in: ziel.kontext)
    let vorher = try GartenSicherung.inhalt(quelle.kontext), nachher = try GartenSicherung.inhalt(ziel.kontext)
    // Zeitpunkte verlieren in der Datei ihre Sekundenbruchteile; verglichen wird deshalb ohne sie.
    func gaerten(_ i: GartenSicherung.Inhalt) -> [GartenSicherung.GesicherterGarten]? {
        i.gaerten?.map { var g = $0; g.angelegtAm = .distantPast; return g }
    }
    func bereiche(_ i: GartenSicherung.Inhalt) -> [GartenSicherung.GesicherterBereich]? {
        i.bereiche?.map { var b = $0; b.angelegtAm = .distantPast; return b }
    }
    #expect(gaerten(nachher) == gaerten(vorher))
    #expect(bereiche(nachher) == bereiche(vorher) && nachher.bereiche?.count == 3)
    #expect(nachher.beete.map(\.bereich) == vorher.beete.map(\.bereich))
    #expect(nachher.beete.map(\.typen) == vorher.beete.map(\.typen))
    #expect(nachher.beete.map { $0.archiviertAm != nil } == [true, false])
    #expect(nachher.vorlagen?.map(\.name) == ["Hochbeet Süd"])
    #expect(nachher.arbeiten?.map(\.garten) == vorher.arbeiten?.map(\.garten))
}

/// Datenmodell, wie es in MG2 und MG3 gespeichert wurde.
private enum StandMG3 {
    @Model final class Beet {
        var kennung: UUID = UUID()
        var name: String = ""
        var art: String = "beet"
        var groesse: Double?
        var lage: String?
        var notiz: String = ""
        var angelegtAm: Date = Date.now
        @Relationship(deleteRule: .nullify, inverse: \Pflanze.beet) var pflanzen: [Pflanze]?
        @Relationship(deleteRule: .nullify, inverse: \Gartenarbeit.beet) var arbeiten: [Gartenarbeit]?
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
        @Relationship(deleteRule: .nullify, inverse: \Gartenarbeit.pflanze) var arbeiten: [Gartenarbeit]?
        init() {}
    }

    @Model final class Gartenarbeit {
        var kennung: UUID = UUID()
        var titel: String = ""
        var art: String = "sonstiges"
        var faelligAm: Date = Date.now
        var wiederholung: String = "einmalig"
        var erinnern: Bool = true
        var abgeschlossen: Bool = false
        var angelegtAm: Date = Date.now
        var beet: Beet?
        var pflanze: Pflanze?
        @Relationship(deleteRule: .nullify, inverse: \Erledigung.arbeit) var erledigungen: [Erledigung]?
        init() {}
    }

    @Model final class Erledigung {
        var kennung: UUID = UUID()
        var titel: String = ""
        var wofuer: String?
        var erledigtAm: Date = Date.now
        var warFaelligAm: Date = Date.now
        var arbeit: Gartenarbeit?
        init() {}
    }
}

@MainActor @Test func datenAusMG3BekommenEinenGarten() throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "GartenMG3-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let datei = ordner.appending(path: "Test.store")
    do {
        let schema = Schema([StandMG3.Beet.self, StandMG3.Pflanze.self, StandMG3.Gartenarbeit.self, StandMG3.Erledigung.self],
                            version: Schema.Version(1, 0, 0))
        let kontext = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(
            schema: schema, url: datei, cloudKitDatabase: .none)))
        let hoch = StandMG3.Beet(), einfach = StandMG3.Beet(), rose = StandMG3.Pflanze()
        let arbeit = StandMG3.Gartenarbeit(), eintrag = StandMG3.Erledigung()
        for modell in [hoch, einfach] { kontext.insert(modell) }
        kontext.insert(rose)
        kontext.insert(arbeit)
        kontext.insert(eintrag)
        (hoch.name, hoch.art, hoch.groesse, einfach.name) = ("Hoch", "hochbeet", 2.5, "Einfach")
        (rose.name, rose.beet) = ("Rose", hoch)
        (arbeit.titel, arbeit.beet) = ("Gießen", einfach)
        (eintrag.titel, eintrag.arbeit) = ("Gießen", arbeit)
        try kontext.save()
    }
    let schema = Schema(versionedSchema: Speicher.EigeneDatenV1.self)
    let dienst = GartenDienst(kontext: ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(
        schema: schema, url: datei, cloudKitDatabase: .none))))
    try dienst.ergaenzen()
    try dienst.ergaenzen()                                               // ein zweiter Start ändert nichts mehr
    #expect(try dienst.gaerten().map(\.name) == ["Mein Garten"])
    let beete = try dienst.beete()
    #expect(beete.map(\.name) == ["Einfach", "Hoch"])
    #expect(beete.allSatisfy { $0.garten?.name == "Mein Garten" })
    #expect(beete[1].beetTypen == [.hochbeet] && beete[1].groesse == 2.5 && beete[0].beetTypen.isEmpty)
    #expect(try dienst.pflanzen().first?.beet == beete[1])
    #expect(try dienst.arbeiten().first?.imGarten?.name == "Mein Garten")
    #expect(try dienst.erledigungen().first?.arbeit != nil)
}
