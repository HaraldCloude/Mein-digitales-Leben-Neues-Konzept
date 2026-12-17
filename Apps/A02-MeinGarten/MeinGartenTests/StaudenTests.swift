// Logik-Tests für Blühkalender, Standort und Kombinationen, Etappe MG11. Eingaben sind erfunden.

import Foundation
import SwiftData
import Testing
@testable import MeinGarten

@MainActor private func neuerDienst() -> GartenDienst {
    GartenDienst(kontext: ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true).speicher))
}

private func tag(_ jahr: Int, _ monat: Int, _ tag: Int) -> Date {
    Calendar.current.date(from: DateComponents(year: jahr, month: monat, day: tag, hour: 12))!
}

private func staude(_ name: String, _ bluete: (Int, Int)?, licht: Lichtbedarf? = nil, wasser: Wasserbedarf? = nil, farben: [Bluetenfarbe]? = nil, botanisch: String = "Exemplum x") -> Steckbrief {
    var s = Steckbrief(id: name, name: name, botanisch: botanisch)
    (s.gruppe, s.licht, s.wasser, s.bluetenfarben) = (.stauden, licht, wasser, farben)
    s.bluete = bluete.map { Monatsspanne(von: $0.0, bis: $0.1) }
    return s
}

@MainActor private func pflanze(_ name: String, beet: UUID? = nil, in dienst: GartenDienst) throws -> Pflanze {
    var e = PflanzeEntwurf(beet: beet)
    e.name = name
    return try dienst.sichern(e)
}

// MARK: - Werte

@Test func farbenUndGestaltungLesen() {
    #expect(Bluetenfarbe.lesen("rosa bis weiß, selten blauviolett") == [.rosa, .weiss, .blau, .violett])
    #expect(Bluetenfarbe.lesen("Pink, creme") == [.rosa, .weiss] && Bluetenfarbe.lesen("bunt").isEmpty)
    #expect(Angabenleser.pruefen(.bluetenfarben, "bunt") == nil && Angabenleser.pruefen(.bluetenfarben, "Goldgelb") == "gelb")
    #expect(Angabenleser.dichte("6 bis 8 Stück je m²") == 6 && Angabenleser.dichte("0") == nil && Angabenleser.dichte("2,5") == 2.5 && Angabenleser.dichte("viele") == nil)
    #expect(Angabenleser.geselligkeit("2") == "II" && Angabenleser.geselligkeit("i–iii") == "I–III" && Angabenleser.geselligkeit("VI") == nil && Angabenleser.geselligkeit("1 bis 2") == "I–II")
    #expect(Laubart.lesen("Wintergrün") == .wintergruen && Laubart.lesen("kahl") == nil)

    let gelesen = Angabenleser.lesen("Blütenfarbe: violett\nLebensbereich: GR 2\nStück pro m²: 7\nLaub: immergrün")
    #expect(Dictionary(uniqueKeysWithValues: gelesen.map { ($0.feld, $0.wert) }) == [.bluetenfarben: "violett", .lebensbereich: "GR 2", .dichte: "7", .laub: "immergrün"])

    var s = staude("A", nil)
    #expect(s.dichteAngenommen == nil)
    s.abstand = "40 cm"
    #expect(s.dichteAngenommen?.wert == 6.25)
    s.dichte = 5
    #expect(s.dichteAngenommen?.wert == 5)
    #expect(staude("B", nil, botanisch: "Dryopteris filix-mas").istFarn && !s.istFarn)
}

// MARK: - Blühkalender

@Test func kalenderSortiertUndFindetLuecken() {
    let k = Bluehkalender([staude("Winterling", (11, 2)), staude("Mai", (5, 6)), staude("Aster", (9, 10)), staude("Märzenblume", (3, 4))].map(Bluehzeile.init))
    #expect(k.bekannt.map(\.name) == ["Märzenblume", "Mai", "Aster", "Winterling"])
    #expect(k.jeMonat == [1, 1, 1, 1, 1, 1, 0, 0, 1, 1, 1, 1] && k.luecken == [7, 8])
    #expect(k.lueckenText.contains("Juli und August"))
}

@Test func lueckenNurBeiGenugAngaben() {
    let bekannt = (1...4).map { staude("B\($0)", (4, 5)) }
    #expect(Bluehkalender(Array(bekannt.prefix(2)).map(Bluehzeile.init)).luecken == nil)
    #expect(Bluehkalender((bekannt + [staude("U", nil)]).map(Bluehzeile.init)).luecken == [3, 6, 7, 8, 9, 10])          // 4 von 5 genügen
    let wenig = Bluehkalender((bekannt + [staude("U", nil), staude("V", nil)]).map(Bluehzeile.init))
    #expect(wenig.luecken == nil && wenig.lueckenText.contains("4 von 6"))
    // Farne blühen nicht und zählen deshalb nicht als unbekannt.
    let farn = Bluehkalender((bekannt + [staude("F", nil, botanisch: "Athyrium filix-femina")]).map(Bluehzeile.init))
    #expect(farn.unbekannt.isEmpty && farn.farne.count == 1 && farn.luecken != nil)
}

@MainActor @Test func beobachtungenBleibenGetrennt() throws {
    let dienst = neuerDienst(), p = try pflanze("Christrose", in: dienst)
    let vorher = try #require(p.steckbrief(in: Bibliothek(eigene: []))?.bluete)
    var e = BluehEntwurf()
    (e.beginn, e.verblueht, e.ende) = (tag(2024, 12, 20), true, tag(2025, 2, 3))
    let b = try dienst.sichern(e, bei: p)
    #expect(b.monate(in: 2024) == [12] && b.monate(in: 2025) == [1, 2] && b.monate(in: 2026).isEmpty && b.jahr == 2024)
    let bibliothek = Bibliothek(eigene: [])
    let z = try #require(Bluehkalender.zeilen([p], bibliothek, jahr: 2025).first)
    #expect(z.monate == [1, 2] && !z.zeit.isEmpty)
    #expect(Bluehkalender.zeilen([p], bibliothek, jahr: nil).first?.zeit == vorher.text)
    #expect(try dienst.eigeneSteckbriefe().isEmpty)

    // Ohne Ende: im laufenden Jahr bis heute, später nur der erste Monat.
    (e.beginn, e.verblueht) = (tag(2025, 5, 2), false)
    let offen = try dienst.sichern(e, bei: p)
    #expect(offen.monate(in: 2025, jetzt: tag(2025, 7, 1)) == [5, 6, 7] && offen.monate(in: 2025, jetzt: tag(2026, 7, 1)) == [5])

    (e.beginn, e.verblueht, e.ende) = (tag(2025, 5, 2), true, tag(2025, 5, 1))
    #expect(!e.gueltig)
    e.ende = tag(2026, 5, 20)
    #expect(!e.gueltig)
    #expect(throws: GartenDienst.Staudenfehler.self) { try dienst.sichern(e, bei: p) }
    (e.beginn, e.verblueht) = (Date().addingTimeInterval(3 * 86_400), false)
    #expect(!e.gueltig)

    try dienst.loeschen(p)
    #expect(try dienst.beobachtungen().isEmpty)
}

@MainActor @Test func gleicheArtenStehenInEinerZeile() throws {
    let dienst = neuerDienst()
    let alle = try [pflanze("Maiglöckchen", in: dienst), pflanze("Convallaria majalis", in: dienst), pflanze("Tomate", in: dienst), pflanze("Unbekanntes Kraut", in: dienst)]
    let zeilen = Bluehkalender.zeilen(alle, Bibliothek(eigene: []), jahr: nil)
    #expect(Set(zeilen.map(\.name)) == ["Maiglöckchen", "Unbekanntes Kraut"])          // Gemüse zählt nicht mit
    #expect(zeilen.first { $0.name == "Unbekanntes Kraut" }?.monate.isEmpty == true)
}

// MARK: - Standort

@Test func sucheBehauptetNichtsBeiFehlendenAngaben() {
    let suche = Staudensuche(licht: [.schattig], wasser: [.maessig])
    #expect(suche.urteil(staude("A", nil, licht: .schattig, wasser: .maessig)) == .passt)
    #expect(suche.urteil(staude("B", nil, licht: .schattig)) == .teilsUnbekannt)
    #expect(suche.urteil(staude("C", nil, licht: .sonnig)) == .passtNicht)               // ein klares Nein wiegt mehr als eine Lücke
    #expect(Staudensuche().urteil(staude("D", nil)) == .passt)
    let farn = staude("F", nil, botanisch: "Asplenium scolopendrium")
    #expect(Staudensuche(farben: [.weiss]).urteil(farn) == .passtNicht && Staudensuche(verwandt: ["farn"]).urteil(farn) == .passt)
    #expect(Staudensuche(monate: [1]).urteil(staude("W", (11, 2))) == .passt)
}

@Test func ideenSindEindeutigUndFindenEtwas() {
    #expect(Set(Gestaltungsidee.alle.map(\.id)).count == Gestaltungsidee.alle.count && Gestaltungsidee.alle.count == 22)
    let stauden = Bibliothek.mitgeliefert.filter { $0.gruppe == .stauden }
    for idee in Gestaltungsidee.alle {
        #expect(!idee.suche.leer && stauden.contains { idee.suche.urteil($0) != .passtNicht }, "\(idee.name)")
    }
}

@MainActor @Test func standortVergleichtNurBekanntes() throws {
    let dienst = neuerDienst()
    func beet(_ name: String, _ lage: BeetLage?) throws -> UUID {
        var e = BeetEntwurf()
        (e.name, e.lage) = (name, lage)
        return try dienst.sichern(e).kennung
    }
    let schatten = try beet("Schatten", .schatten), ohne = try beet("Ohne", nil)
    let alle = try [pflanze("Scharfer Mauerpfeffer", beet: schatten, in: dienst), pflanze("Buschwindröschen", beet: schatten, in: dienst),
                    pflanze("Gewöhnliche Haselwurz", beet: schatten, in: dienst), pflanze("Christrose", beet: ohne, in: dienst),
                    pflanze("Prachtkerze", beet: schatten, in: dienst), pflanze("Woll-Ziest", in: dienst)]
    let p = Standortpruefung(alle, Bibliothek(eigene: []))
    #expect(p.hinweise.map(\.name) == ["Scharfer Mauerpfeffer", "Buschwindröschen"] && p.hinweise.map(\.deutlich) == [true, false])
    #expect(p.passend == 1 && p.ungeprueft.count == 3)
}

// MARK: - Kombinationen

@Test func stueckzahlMitSichtbarerRundung() {
    var t = Mischungsteil(name: "A", steckbrief: "A", anteil: 30, dichte: 6)
    let r = t.rechnung(flaeche: 4, nil)
    #expect(r.stueck == 8 && r.text.contains("7,2, aufgerundet 8"))
    #expect(t.rechnung(flaeche: 5, nil).stueck == 9)                                       // 9,0 bleibt 9
    #expect(t.rechnung(flaeche: nil, nil).stueck == nil)
    t.dichte = nil
    #expect(t.rechnung(flaeche: 4, nil).stueck == nil)
    var s = staude("A", nil)
    s.abstand = "50 cm"
    #expect(t.rechnung(flaeche: 10, s).stueck == 12 && t.rechnung(flaeche: 10, s).text.contains("Pflanzabstand"))
    t.anteil = nil
    #expect(t.rechnung(flaeche: 10, s).stueck == nil)
    t.stueck = 3
    #expect(t.rechnung(flaeche: nil, nil).stueck == 3)

    var e = TeilEntwurf(Mischungsteil(name: "B"))
    #expect(e.gueltig && e.werte.anteil == nil)
    e.anteil = "120"
    #expect(!e.gueltig)
    (e.anteil, e.dichte) = ("33,5", "0")
    #expect(!e.gueltig)
    (e.dichte, e.fest) = ("7", true)
    #expect(!e.gueltig)                                                                   // feste Zahl fehlt
    e.stueck = "4"
    #expect(e.gueltig && e.werte.stueck == 4 && e.werte.anteil == nil)
}

@Test func entwurfUebernimmtIdeeUndBeetOhneZuUeberschreiben() {
    var e = MischungEntwurf()
    e.waehlen(idee: "steingarten")
    #expect(e.name == "Steingarten" && e.licht == .sonnig && e.wasser == .trocken && e.gueltig)
    e.waehlen(idee: "weiss")
    #expect(e.name == "Weißes Beet" && e.licht == .sonnig)
    e.name = "Mein Beet"
    e.waehlen(idee: "herbst")
    #expect(e.name == "Mein Beet")
    let beet = Beet()
    (beet.groesse, beet.lage) = (3.5, "schatten")
    e.waehlen(beet: beet)
    #expect(e.flaeche == "3,5" && e.licht == .sonnig && e.werte.beet == beet.kennung)
    e.flaeche = "0"
    #expect(!e.gueltig)
}

@MainActor @Test func kombinationAendertDenGartenNicht() throws {
    let dienst = neuerDienst()
    Beispielgarten.anlegen(in: dienst.kontext)
    Beispielgarten.stauden(in: dienst.kontext)
    let vorher = try (dienst.pflanzen().count, dienst.pflanzgruppen().count, dienst.wuensche().count)
    let m = try #require(dienst.mischungen().first), bibliothek = Bibliothek(eigene: [])
    #expect(m.werte.stueckzahl(in: bibliothek) == (9 + 13 + 20 + 3, 1))
    #expect(m.werte.hoehen(in: bibliothek).bekannt.first?.name == "Buschwindröschen" || m.werte.hoehen(in: bibliothek).bekannt.first?.name == "Kriechender Günsel")
    let kopie = try dienst.kopieren(m)
    #expect(kopie.name == "\(m.name) 2" && kopie.kennung != m.kennung && kopie.werte.teile.count == 5)
    #expect(Set(kopie.werte.teile.map(\.id)).isDisjoint(with: m.werte.teile.map(\.id)))
    #expect(try dienst.kopieren(m).name == "\(m.name) 3")
    #expect(try dienst.pflanzen().count == vorher.0 && dienst.pflanzgruppen().count == vorher.1 && dienst.wuensche().count == vorher.2)

    let w = m.werte
    try dienst.aufDieWunschliste([w.teile[0], w.teile[4]], aus: w, bibliothek)
    let neu = try dienst.wuensche().filter { $0.notiz.contains(w.name) }
    #expect(neu.count == 2 && neu.first { $0.name == "Große Sterndolde" }?.anzahl == 9)
    #expect(neu.first { $0.name == "Buschwindröschen" }.map { $0.anzahl == 1 && $0.notiz.contains("offen") } == true)
    #expect(try dienst.pflanzen().count == vorher.0)
    try dienst.loeschen(m)
    #expect(try dienst.mischungen().count == 2 && dienst.wuensche().count == vorher.2 + 2)
}

// MARK: - Sicherung

@MainActor @Test func sicherungMitStauden() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    Beispielgarten.anlegen(in: quelle.kontext)
    Beispielgarten.stauden(in: quelle.kontext)
    var eigen = try #require(Bibliothek.mitgeliefert.first { $0.name == "Christrose" })
    (eigen.dichte, eigen.geselligkeit, eigen.lebensbereich, eigen.winterbild) = (7, "II", "GR 2", "blüht")
    try quelle.sichern([eigen])
    let daten = try GartenSicherung.exportieren(quelle.kontext)
    for _ in 1...2 { try GartenSicherung.wiederherstellen(daten, datenVersion: GartenSicherung.datenVersion, in: ziel.kontext) }
    #expect(try ziel.mischungen().map(\.werte) == quelle.mischungen().map(\.werte) && ziel.mischungen().count == 1)
    let blueten = try ziel.beobachtungen()
    #expect(try blueten.count == 3 && blueten.allSatisfy { $0.pflanze != nil } && blueten.map(\.kennung) == quelle.beobachtungen().map(\.kennung))
    #expect(try ziel.eigeneSteckbriefe().compactMap(\.steckbrief).contains(eigen))

    // Eine Sicherung aus MG10 kennt beides nicht.
    var alt = try #require(JSONSerialization.jsonObject(with: daten) as? [String: Any])
    (alt["blueten"], alt["mischungen"]) = (nil, nil)
    try GartenSicherung.wiederherstellen(JSONSerialization.data(withJSONObject: alt), datenVersion: 8, in: ziel.kontext)
    #expect(try ziel.beobachtungen().isEmpty && ziel.mischungen().isEmpty && !ziel.pflanzen().isEmpty)

    try quelle.allesLoeschen()
    #expect(try quelle.beobachtungen().isEmpty && quelle.mischungen().isEmpty)
}

/// Datenmodell von MG10, soweit es sich mit MG11 ändert.
private enum StandMG10 {
    @Model final class Pflanze {
        var kennung: UUID = UUID()
        var name: String = ""
        var anzahl: Int = 1
        init() {}
    }
}

@MainActor @Test func datenAusMG10BleibenErhalten() throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "GartenMG10-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let datei = ordner.appending(path: "Test.store")
    do {
        let schema = Schema([StandMG10.Pflanze.self], version: Schema.Version(1, 0, 0))
        let kontext = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: datei, cloudKitDatabase: .none)))
        let p = StandMG10.Pflanze()
        kontext.insert(p)
        (p.name, p.anzahl) = ("Alte Staude", 4)
        try kontext.save()
    }
    let schema = Schema(versionedSchema: Speicher.EigeneDatenV1.self)
    let dienst = GartenDienst(kontext: ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: datei, cloudKitDatabase: .none))))
    let p = try #require(dienst.pflanzen().first)
    #expect(p.name == "Alte Staude" && p.anzahl == 4 && (p.blueten ?? []).isEmpty)
    var e = BluehEntwurf()
    e.beginn = tag(2025, 6, 1)
    try dienst.sichern(e, bei: p)
    #expect(p.blueten?.count == 1)
}
