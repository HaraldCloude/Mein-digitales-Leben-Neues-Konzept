// Logik-Tests für Pflanzengesundheit, Gartentagebuch, Rückblicke und Export, Etappe MG12. Eingaben sind erfunden.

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

// MARK: - Gesundheit

@MainActor @Test func pflanzenschutzmittelNurNachPruefung() throws {
    var m = Massnahme(art: .chemisch, text: "Mittel X")
    #expect(!m.freigegeben && m.fehlendePruefungen == ["Zulassung für diese Pflanze", "Etikett", "Wartezeit"])
    (m.zulassungGeprueft, m.etikettGelesen, m.wartezeit) = (true, true, "  ")
    #expect(!m.freigegeben && m.fehlendePruefungen == ["Wartezeit"])
    m.wartezeit = "entfällt"
    #expect(m.freigegeben && Massnahme(art: .mechanisch, text: "absammeln").freigegeben)

    let dienst = neuerDienst()
    var f = Fallwerte(titel: "Läuse")
    f.massnahmen = [Massnahme(art: .chemisch, text: "Mittel Y", erledigtAm: .now)]
    #expect(throws: GartenDienst.Tagebuchfehler.nichtFreigegeben) { try dienst.sichern(f) }
    f.massnahmen[0].erledigtAm = nil
    #expect(throws: GartenDienst.Tagebuchfehler.ungueltig) { try dienst.sichern(Fallwerte(titel: "  ")) }
    let fall = try dienst.sichern(f)
    #expect(fall.werte.hinweise.contains("Prüfe zuerst vorbeugende, mechanische oder biologische Möglichkeiten."))
    #expect(fall.werte.hinweise.contains("Wartezeit unbekannt: Vor der Ernte auf dem Etikett nachsehen."))
}

@Test func verlaufUndHinweise() {
    var f = Fallwerte(titel: "Flecken")
    #expect(f.trend == nil && f.hinweise.isEmpty)
    f.beobachtungen = [Beobachtung(datum: tag(2026, 6, 1), symptome: [.flecken], ausbreitung: .einzeln),
                       Beobachtung(datum: tag(2026, 6, 5), symptome: [.welk]),
                       Beobachtung(datum: tag(2026, 6, 9), symptome: [.flecken, .gelbeBlaetter], ausbreitung: .ganz)]
    #expect(f.trend == .breitetSichAus && f.symptome == [.flecken, .welk, .gelbeBlaetter] && f.verlauf.first?.datum == tag(2026, 6, 9))
    f.beobachtungen.append(Beobachtung(datum: tag(2026, 6, 20), ausbreitung: .teil, notiz: "besser"))
    #expect(f.trend == .gehtZurueck)
    f.verdachte = [Verdacht(name: "Mehltau", stand: .vermutet)]
    #expect(f.hinweise.contains { $0.hasPrefix("Die Ursache ist nicht bestätigt") } && f.zusammenfassung.contains("Verdacht: Mehltau"))
    f.massnahmen = [Massnahme(art: .hygiene, text: "Blätter ab", erledigtAm: tag(2026, 6, 25)), Massnahme(art: .vorbeugen, text: "Abstand", angelegtAm: tag(2026, 6, 1))]
    #expect(f.hinweise.contains { $0.hasPrefix("Nach der letzten Maßnahme") } && f.massnahmenGeordnet.map(\.text) == ["Abstand", "Blätter ab"])
    f.verdachte[0].stand = .bestaetigt
    (f.abgeschlossenAm, f.ausgang) = (tag(2026, 7, 1), .gesund)
    #expect(f.hinweise.isEmpty && f.zusammenfassung == "Gelbe oder blasse Blätter, Flecken auf Blättern, Welk · Mehltau · Wieder gesund")
    #expect(!Beobachtung().gueltig() && Beobachtung(notiz: "x").gueltig() && !Beobachtung(datum: .now.addingTimeInterval(86_400), symptome: [.welk]).gueltig())
}

@MainActor @Test func fallMitOrtUndNachkontrolle() throws {
    let dienst = neuerDienst()
    Beispielgarten.anlegen(in: dienst.kontext)
    let tomate = try #require(dienst.pflanzen().first { $0.name == "Tomate" })
    let fall = try dienst.sichern(Fallwerte(titel: "Gelbe Blätter", pflanze: tomate.kennung, beet: tomate.beet?.kennung))
    #expect(fall.werte.ortName == "Tomate · Hochbeet Süd")
    let vorher = try dienst.arbeiten().count
    try dienst.nachkontrolle(fall, am: tag(2030, 1, 10))
    let arbeit = try #require(dienst.arbeiten().first { $0.kennung == fall.werte.nachkontrolle })
    #expect(try dienst.arbeiten().count == vorher + 1)
    #expect(arbeit.arbeitsArt == .kontrollieren && arbeit.pflanze === tomate && arbeit.titel == "Nachkontrolle: Gelbe Blätter" && arbeit.rhythmus == .einmalig)
    try dienst.fotosHinzufuegen([Fotowerkzeug.Foto(daten: Data([1, 2, 3]), aufgenommenAm: nil)], zu: fall.kennung)
    #expect(try dienst.bilder(zu: fall.kennung).count == 1)
    // Gelöscht werden Fall und Fotos; die Nachkontrolle bleibt bei den Arbeiten.
    try dienst.loeschen(fall)
    #expect(try dienst.faelle().isEmpty && dienst.bilder(zu: fall.kennung).isEmpty && dienst.arbeiten().contains { $0.kennung == arbeit.kennung })
}

// MARK: - Tagebuch

@Test func schlagwoerterLesen() {
    #expect(Eintragswerte.schlagwoerter(aus: "Tomaten, #Regen  ernte;tomaten ,, #") == ["Tomaten", "Regen", "ernte"])
    #expect(Eintragswerte(text: "## Erster Frost\nmehr").ueberschrift == "Erster Frost" && Eintragswerte(titel: " Titel ").ueberschrift == "Titel")
    let w = Eintragswerte(titel: "Frost", text: "kalt", schlagwoerter: ["Winter"], bezugName: "Hochbeet")
    #expect(w.passt(zu: "winter") && w.passt(zu: "hochbeet") && w.passt(zu: "") && !w.passt(zu: "Sommer"))
}

@MainActor @Test func aenderungenBehaltenFruehereFassungen() throws {
    let dienst = neuerDienst()
    #expect(throws: GartenDienst.Tagebuchfehler.ungueltig) { try dienst.sichern(Eintragswerte(titel: " ", text: "\n")) }
    let e = try dienst.sichern(Eintragswerte(titel: "Frost", text: "kalt"), jetzt: tag(2026, 12, 1))
    var w = e.werte
    w.text = "sehr kalt"
    try dienst.sichern(w, in: e, jetzt: tag(2026, 12, 2))
    #expect(e.fassungen == [Fassung(geaendertAm: tag(2026, 12, 1), titel: "Frost", text: "kalt", schlagwoerter: [])])
    w.datum = tag(2026, 11, 30)
    try dienst.sichern(w, in: e, jetzt: tag(2026, 12, 3))
    #expect(e.fassungen.count == 1 && e.datum == tag(2026, 11, 30) && e.geaendertAm == tag(2026, 12, 3))
    w.schlagwoerter = ["Winter"]
    try dienst.sichern(w, in: e, jetzt: tag(2026, 12, 4))
    #expect(e.fassungen.map(\.text) == ["kalt", "sehr kalt"] && e.fassungen.last?.geaendertAm == tag(2026, 12, 3))
}

@MainActor @Test func papierkorbNachDreissigTagen() throws {
    let dienst = neuerDienst()
    let alt = try dienst.sichern(Eintragswerte(titel: "Alt")), neu = try dienst.sichern(Eintragswerte(titel: "Neu")), bleibt = try dienst.sichern(Eintragswerte(titel: "Bleibt"))
    try dienst.fotosHinzufuegen([Fotowerkzeug.Foto(daten: Data([9]), aufgenommenAm: nil)], zu: alt.kennung)
    try dienst.inDenPapierkorb(alt, jetzt: tag(2026, 11, 1))
    try dienst.inDenPapierkorb(neu, jetzt: tag(2026, 11, 20))
    #expect(Papierkorb.restTage(geloeschtAm: tag(2026, 11, 20), jetzt: tag(2026, 12, 1)) == 19)
    #expect(Papierkorb.restTage(geloeschtAm: tag(2026, 11, 1), jetzt: tag(2026, 12, 5)) == 0)
    try dienst.papierkorbAufraeumen(jetzt: tag(2026, 12, 1))
    #expect(try dienst.eintraege().map(\.titel).sorted() == ["Bleibt", "Neu"] && dienst.bilder(zu: alt.kennung).isEmpty)
    try dienst.zurueckholen(neu)
    try dienst.papierkorbAufraeumen(jetzt: tag(2027, 6, 1))
    #expect(try dienst.eintraege().count == 2 && neu.geloeschtAm == nil && bleibt.geloeschtAm == nil)
}

// MARK: - Rückblick

@Test func zeitraeumeUndJahreszeiten() {
    let k = Calendar(identifier: .gregorian)
    func z(_ art: Zeitraumart, _ d: Date) -> Rueckblickzeitraum { Rueckblickzeitraum(art: art, anker: d) }
    #expect(z(.saison, tag(2027, 1, 15)).titel(k) == "Winter 2026/27" && z(.saison, tag(2026, 12, 3)).titel(k) == "Winter 2026/27")
    #expect(z(.saison, tag(2026, 4, 1)).titel(k) == "Frühling 2026" && z(.saison, tag(2026, 11, 30)).titel(k) == "Herbst 2026")
    let winter = z(.saison, tag(2027, 2, 10)).intervall(k)
    #expect(winter.start == k.date(from: DateComponents(year: 2026, month: 12, day: 1)) && winter.end == k.date(from: DateComponents(year: 2027, month: 3, day: 1)))
    #expect(z(.saison, tag(2026, 12, 3)).verschoben(1, k).titel(k) == "Frühling 2027" && z(.saison, tag(2026, 4, 3)).verschoben(-1, k).titel(k) == "Winter 2025/26")
    #expect(z(.monat, tag(2026, 1, 31)).verschoben(1, k).intervall(k).start == k.date(from: DateComponents(year: 2026, month: 2, day: 1)))
    #expect(z(.jahr, tag(2026, 5, 5)).titel(k) == "2026" && z(.jahr, tag(2026, 5, 5)).vorjahr(k).titel(k) == "2025")
    #expect(z(.woche, tag(2026, 12, 16)).intervall(k).duration == 7 * 86_400)
    #expect(z(.monat, tag(2027, 1, 1)).istZukunft(jetzt: tag(2026, 12, 17), k) && !z(.monat, tag(2026, 12, 31)).istZukunft(jetzt: tag(2026, 12, 17), k))
}

@MainActor @Test func rueckblickZaehltNurErledigtes() throws {
    let dienst = neuerDienst()
    Beispielgarten.anlegen(in: dienst.kontext)
    Beispielgarten.gesundheitUndTagebuch(in: dienst.kontext)
    let jetzt = Date.now, jahr = DateInterval(start: jetzt.addingTimeInterval(-365 * 86_400), end: jetzt.addingTimeInterval(60))
    let ereignisse = try dienst.ereignisse(in: jahr)
    // Fällige, nicht erledigte Arbeiten sind geplant und zählen nicht.
    #expect(try ereignisse.filter { $0.art == .arbeit }.count == dienst.erledigungen().filter { jahr.contains($0.erledigtAm) }.count)
    #expect(ereignisse.contains { $0.art == .gesundheit && $0.text == "Gelbe Blätter an der Tomate bemerkt" })
    #expect(ereignisse.contains { $0.art == .gesundheit && $0.text == "Schnecken im Hochbeet abgeschlossen: Eingedämmt" })
    #expect(try ereignisse.filter { $0.art == .ernte }.count == dienst.ernten().filter { jahr.contains($0.datum) }.count)

    let blick = Rueckblick(titel: "Test", ereignisse: ereignisse + [Gartenereignis(art: .ernte, datum: jetzt.addingTimeInterval(-400 * 86_400), text: "alt")], in: jahr,
                           vorjahr: [Gartenereignis(art: .arbeit, datum: .distantPast, text: "x")])
    #expect(!blick.ereignisse.contains { $0.text == "alt" } && blick.vergleich(.ernte, anzahl: 1) == "Vorjahr 0" && blick.vergleich(.arbeit, anzahl: 1) == "Vorjahr 1")
    let v = blick.vorschlag
    #expect(v.titel == "Rückblick Test" && v.schlagwoerter == ["Rückblick"] && v.verweise == blick.ereignisse && v.text.contains("- Pflanzengesundheit: "))
    // Erst das Sichern legt den Eintrag an.
    let vorher = try dienst.eintraege().count
    try dienst.sichern(v)
    #expect(try dienst.eintraege().count == vorher + 1)
    #expect(Rueckblick(titel: "Leer", ereignisse: [], in: jahr).vorschlag.text == "- In diesem Zeitraum ist nichts eingetragen.")
}

// MARK: - Export und Sicherung

@Test func markdownFuerObsidian() throws {
    let id = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
    var w = Eintragswerte(id: id, datum: tag(2026, 12, 17), titel: "Frost: \"weiß\"", text: "Kalt.", schlagwoerter: ["Winter", "Frost"], bezugName: "Hochbeet Süd")
    w.verweise = [Gartenereignis(art: .ernte, datum: tag(2026, 12, 10), text: "Grünkohl 1 kg")]
    let md = Tagebuchexport.markdown(w, fotos: ["a.jpg"])
    #expect(md == """
    ---
    id: 00000000-0000-0000-0000-000000000001
    datum: 2026-12-17
    schema: meingarten-tagebuch-1
    tags: ["Winter", "Frost"]
    bezug: "Hochbeet Süd"
    ---

    # Frost: "weiß"

    Kalt.

    ![[a.jpg]]

    ## Aus Mein Garten
    - 2026-12-10 Ernten: Grünkohl 1 kg

    """)
    #expect(Tagebuchexport.yaml("a\"b\\c\nd") == "\"a\\\"b\\\\c d\"" && Tagebuchexport.dateiname("Frost: \"weiß\" / Nacht") == "Frost weiß Nacht" && Tagebuchexport.dateiname("..//") == "Eintrag")
    let zweiter = Eintragswerte(datum: tag(2026, 12, 17), titel: "Frost: weiß")
    let ohne = Tagebuchexport.dateien([w, zweiter], bilder: [id: [.init(kennung: UUID(), daten: Data([1]))]], mitFotos: false)
    #expect(ohne.map(\.name) == ["2026-12-17 Frost weiß.md", "2026-12-17 Frost weiß 2.md"])
    let mit = Tagebuchexport.dateien([w], bilder: [id: [.init(kennung: UUID(), daten: Data([1]))]], mitFotos: true)
    #expect(mit.map(\.name) == ["2026-12-17 Frost weiß Foto 1.jpg", "2026-12-17 Frost weiß.md"])
    #expect(String(decoding: try #require(mit.last).inhalt, as: UTF8.self).contains("![[2026-12-17 Frost weiß Foto 1.jpg]]"))
}

@MainActor @Test func sicherungMitGesundheitUndTagebuch() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    Beispielgarten.anlegen(in: quelle.kontext)
    Beispielgarten.gesundheitUndTagebuch(in: quelle.kontext)
    let fall = try #require(quelle.faelle().first)
    try quelle.fotosHinzufuegen([Fotowerkzeug.Foto(daten: Data([7, 7]), aufgenommenAm: tag(2026, 6, 1))], zu: fall.kennung)
    let daten = try GartenSicherung.exportieren(quelle.kontext)
    for _ in 1...2 { try GartenSicherung.wiederherstellen(daten, datenVersion: GartenSicherung.datenVersion, in: ziel.kontext) }
    #expect(try Set(ziel.faelle().map(\.werte.titel)) == Set(quelle.faelle().map(\.werte.titel)) && ziel.faelle().count == 2)
    #expect(try ziel.faelle().first { $0.kennung == fall.kennung }?.werte == fall.werte)
    let e = try ziel.eintraege(), q = try quelle.eintraege()
    #expect(e.count == q.count && e.map(\.werte) == q.map(\.werte) && e.map(\.fassungen) == q.map(\.fassungen) && e.filter { $0.geloeschtAm != nil }.count == 1)
    #expect(try ziel.bilder(zu: fall.kennung).map(\.bild) == [Data([7, 7])])

    // Eine Sicherung aus MG11 kennt nichts davon.
    var alt = try #require(JSONSerialization.jsonObject(with: daten) as? [String: Any])
    (alt["faelle"], alt["tagebuch"], alt["bilder"]) = (nil, nil, nil)
    try GartenSicherung.wiederherstellen(JSONSerialization.data(withJSONObject: alt), datenVersion: 9, in: ziel.kontext)
    #expect(try ziel.faelle().isEmpty && ziel.eintraege().isEmpty && ziel.bilder(zu: fall.kennung).isEmpty && !ziel.pflanzen().isEmpty)

    try quelle.allesLoeschen()
    #expect(try quelle.faelle().isEmpty && quelle.eintraege().isEmpty && quelle.kontext.fetch(FetchDescriptor<Gartenbild>()).isEmpty)
}

/// Datenmodell von MG11, soweit es sich mit MG12 ändert.
private enum StandMG11 {
    @Model final class Beet {
        var kennung: UUID = UUID()
        var name: String = ""
        init() {}
    }
}

@MainActor @Test func datenAusMG11BleibenErhalten() throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "GartenMG11-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let datei = ordner.appending(path: "Test.store")
    do {
        let schema = Schema([StandMG11.Beet.self], version: Schema.Version(1, 0, 0))
        let kontext = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: datei, cloudKitDatabase: .none)))
        let b = StandMG11.Beet()
        kontext.insert(b)
        b.name = "Altes Beet"
        try kontext.save()
    }
    let schema = Schema(versionedSchema: Speicher.EigeneDatenV1.self)
    let dienst = GartenDienst(kontext: ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: datei, cloudKitDatabase: .none))))
    let beet = try #require(dienst.beete().first)
    #expect(beet.name == "Altes Beet")
    try dienst.sichern(Fallwerte(titel: "Neu", beet: beet.kennung))
    try dienst.sichern(Eintragswerte(titel: "Neu", bezug: .beet(beet.kennung)))
    #expect(try dienst.faelle().first?.werte.ortName == "Altes Beet" && dienst.eintraege().first?.werte.bezugName == "Altes Beet")
}

@Test func schadbilderMitQuelleUndAehnlichkeit() {
    let alle = Schadbilder.eintraege
    #expect(alle.count == 32)
    #expect(alle.allSatisfy { !$0.symptome.isEmpty && !$0.merkmal.isEmpty && $0.quelleAdresse?.host() == "de.wikipedia.org" })
    #expect(Set(alle.map(\.id)).count == alle.count)
    // Wer klebrige Blätter und Tiere sieht, bekommt zuerst Einträge mit beiden Symptomen, höchstens drei.
    let aehnlich = Schadbilder.aehnlich(zu: [.klebrig, .tiere])
    #expect(aehnlich.count == 3)
    #expect(aehnlich.allSatisfy { Set($0.symptome).isSuperset(of: [.klebrig, .tiere]) })
    #expect(Schadbilder.aehnlich(zu: [.sonstiges]).isEmpty)
    let v = alle.first { $0.id == "echter-mehltau" }!.verdacht
    #expect(v.art == .krankheit && v.stand == .vermutet && v.quelle == "Wikipedia: Echte Mehltaupilze")
}
