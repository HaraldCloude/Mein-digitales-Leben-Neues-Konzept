// Logik-Tests für Bibliothek, Texterkennung, Bestand, Fotos und Wunschliste, Etappe MG5. Eingaben sind erfunden.

import CoreGraphics
import Foundation
import ImageIO
import LifeConnect
import SwiftData
import Testing
import UniformTypeIdentifiers
@testable import MeinGarten

@MainActor private func neuerDienst() -> GartenDienst {
    GartenDienst(kontext: ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true).speicher))
}

@MainActor private func pflanze(_ name: String, _ anzahl: Int, in dienst: GartenDienst) throws -> Pflanze {
    var e = PflanzeEntwurf()
    (e.name, e.anzahl) = (name, String(anzahl))
    return try dienst.sichern(e)
}

// MARK: - Bibliothek

@Test func bibliothekIstVollstaendigUndStimmig() throws {
    let alle = Bibliothek.mitgeliefert
    #expect(alle.count == 124)
    #expect(Set(alle.map(\.id)).count == 124)
    let anzahl = Dictionary(grouping: alle, by: \.gruppe).mapValues(\.count)
    #expect(anzahl == [.gemuese: 35, .kraeuter: 15, .obst: 10, .stauden: 53, .gehoelze: 11])
    for s in alle {
        #expect(!s.name.isEmpty && !s.botanisch.isEmpty && s.familie != nil && s.familieDeutsch != nil, "\(s.name)")
        #expect(s.wikidata != nil && s.wikipedia != nil && s.wikipediaStand != nil, "Quelle fehlt: \(s.name)")
        #expect((s.hoeheVon ?? 1) <= (s.hoeheBis ?? .max) && (s.hoeheVon == nil || s.hoeheBis != nil), "\(s.name)")
        #expect((s.blueteVon == nil) == (s.blueteBis == nil), "\(s.name)")
        for monat in [s.blueteVon, s.blueteBis].compactMap(\.self) { #expect((1...12).contains(monat)) }
        #expect(s.bluetenfarben?.isEmpty != true && !(s.istFarn && (s.bluetenfarben != nil || s.blueteVon != nil)), "\(s.name)")
        // Ohne Quelle bleibt es unbekannt.
        #expect(s.dichte == nil && s.geselligkeit == nil && s.lebensbereich == nil && s.winterbild == nil)
        #expect(s.abstand == nil && s.aussaat == nil && s.ernte == nil && s.boden == nil && s.schnitt == nil && s.winterhaerte == nil)
    }
}

@Test func giftlisteTrifftArtUndGattung() {
    #expect(Giftliste.eintraege.count == 55)
    #expect(Giftliste.eintrag(fuer: "Aconitum napellus")?.kategorie == 3)
    #expect(Giftliste.eintrag(fuer: "Digitalis lanata")?.botanisch == "Digitalis")      // die Liste nennt die ganze Gattung
    #expect(Giftliste.eintrag(fuer: "Heracleum lehmannianum") == nil)                   // nur einzelne Arten genannt
    #expect(Giftliste.eintrag(fuer: "Tropaeolum majus") == nil)
    #expect(Giftliste.eintrag(fuer: "") == nil)
    let treffer = Set(Bibliothek.mitgeliefert.filter { Giftliste.eintrag(fuer: $0.botanisch) != nil }.map(\.botanisch))
    #expect(treffer == ["Aconitum napellus", "Convallaria majalis", "Cucurbita pepo", "Phaseolus vulgaris", "Delphinium elatum",
                        "Digitalis purpurea", "Helleborus niger", "Sambucus nigra", "Taxus baccata"])
}

@Test func sucheFindetAlleNamen() {
    let bibliothek = Bibliothek(eigene: [])
    #expect(bibliothek.finde("apfelbaum")?.botanisch == "Malus domestica")
    #expect(bibliothek.finde("Solanum lycopersicum")?.name == "Tomate")
    #expect(bibliothek.finde("Tom") == nil)
    #expect(bibliothek.alle.filter { $0.passt(zu: "nachtschatten") }.count == 4)
    #expect(bibliothek.alle.filter { $0.passt(zu: "  ") }.count == 124)
    var filter = Bibliotheksfilter()
    #expect(!filter.aktiv)
    (filter.gruppe, filter.bluehtIm) = (.stauden, 2)
    let treffer = bibliothek.alle.filter { filter.passt($0, in: bibliothek) }
    #expect(treffer.contains { $0.botanisch == "Helleborus niger" } && treffer.allSatisfy { $0.bluete?.enthaelt(2) == true })
}

@MainActor @Test func eigeneFassungErsetztMitgelieferteUndLaesstSichVerwerfen() throws {
    let dienst = neuerDienst()
    let original = try #require(Bibliothek(eigene: []).finde("Tomate"))
    var entwurf = SteckbriefEntwurf(original)
    entwurf[.abstand] = "60 cm"
    try dienst.sichern([entwurf.steckbrief])
    try dienst.sichern([Steckbrief(id: "eigen", name: "Kapuzinerkresse")])
    var bibliothek = Bibliothek(eigene: try dienst.eigeneSteckbriefe())
    #expect(bibliothek.alle.count == 125)
    #expect(bibliothek[original.id]?.abstand == "60 cm")
    #expect(bibliothek.herkunft(original.id) == .angepasst)
    #expect(bibliothek.herkunft("eigen") == .eigen)
    try dienst.steckbriefLoeschen(original.id)
    bibliothek = Bibliothek(eigene: try dienst.eigeneSteckbriefe())
    #expect(bibliothek[original.id] == original)
}

@Test func steckbriefEntwurfVeraendertNurGeaendertes() throws {
    let moehre = try #require(Bibliothek.mitgeliefert.first { $0.hoeheInBluete == true })
    #expect(SteckbriefEntwurf(moehre).steckbrief == moehre)
    for s in Bibliothek.mitgeliefert { #expect(SteckbriefEntwurf(s).gueltig, "\(s.name)") }
    var e = SteckbriefEntwurf(moehre)
    e[.hoehe] = ""
    e[.botanisch] = "Exemplum majus"
    #expect(e.steckbrief.hoehe == nil && e.steckbrief.ipni == nil && e.steckbrief.familie == moehre.familie)
    e[.bluete] = "irgendwann"
    #expect(!e.gueltig)
    e[.bluete] = "Juli - Oktober"
    #expect(e.gueltig && e.steckbrief.bluete == Monatsspanne(von: 7, bis: 10))
    e[.quelleLink] = "javascript:alert(1)"
    #expect(!e.gueltig)
}

// MARK: - Texterkennung

@Test(arguments: [("Juli bis Oktober", 7, 10), ("Jun.–Aug.", 6, 8), ("im Mai", 5, 5), ("Mai, Juni, Juli", 5, 7), ("November bis Februar", 11, 2),
                  ("von Mai bis Juni, selten im April", 5, 6), ("schon im Mai, meist Juni bis Anfang August", 6, 8)])
func monateLesen(text: String, von: Int, bis: Int) { #expect(Angabenleser.monate(text) == Monatsspanne(von: von, bis: bis)) }

@Test func monateOhneFund() {
    #expect(Angabenleser.monate("im Sommer") == nil)
    #expect(Angabenleser.monate("Maiglöckchen im Juniper") == nil)
}

@Test(arguments: [("30 bis 300 cm", 30, 300), ("30-120 Zentimeter", 30, 120), ("0,5–2 m", 50, 200), ("0,5 m bis 2 m", 50, 200),
                  ("zwischen 30 und 90 cm", 30, 90), ("zwei bis drei Meter", 200, 300), ("30 bis 140, selten bis zu 200 cm", 30, 140),
                  ("meist 1 bis 1,5 (0,5 bis zu 3) Metern", 100, 150)])
func laengenbereichLesen(text: String, von: Int, bis: Int) { #expect(Angabenleser.laenge(text) == Laenge(von: von, bis: bis)) }

@Test func einzelneLaengeLesen() {
    #expect(Angabenleser.laenge("ca. 40 cm") == Laenge(von: 40, bis: 40))
    #expect(Angabenleser.laenge("bis zu 80 cm") == Laenge(von: nil, bis: 80))
    for falsch in ["5 Millimeter", "6 Pflanzen pro m²", "0 cm", "12", ""] { #expect(Angabenleser.laenge(falsch) == nil, "\(falsch)") }
    for text in ["bis 80 cm", "40 cm", "30 bis 120 cm", "1 bis 2,5 m", "bis 20 m", "30 bis 400 cm"] { #expect(Angabenleser.laenge(text)?.text == text) }
}

@Test func produktseiteErkennen() {
    let text = """
    Kapuzinerkresse 'Musterstolz'
    Die rankende Kapuzinerkresse bringt leuchtende Blüten.
    Wuchshöhe: ca. 30 - 40 cm
    Blütezeit:\u{00A0}Juli - Oktober
    Standort
    sonnig bis halbschattig
    Pflanzabstand: 25 cm
    Aussaat: April bis Mai direkt ins Beet
    Wasserbedarf: mittel
    Preis: 3,49 €
    """
    let angaben = Dictionary(uniqueKeysWithValues: Angabenleser.lesen(text).map { ($0.feld, $0.wert) })
    #expect(angaben == [.hoehe: "30 bis 40 cm", .bluete: "Juli bis Oktober", .licht: "sonnig", .abstand: "25 cm",
                        .aussaat: "April bis Mai", .wasser: "mäßig feucht"])
    #expect(Angabenleser.lesen("Lieferung in 3 Tagen. Alle Preise inkl. MwSt.").isEmpty)
}

@Test func produkttextInSaetzenErkennen() {
    let angaben = Angabenleser.lesen("Die Musterstaude blüht von Juni bis August und wird etwa 60 cm hoch. Sie ist winterhart. Der Pflanzabstand beträgt 30 cm.")
    let werte = Dictionary(uniqueKeysWithValues: angaben.map { ($0.feld, $0.wert) })
    #expect(werte[.bluete] == "Juni bis August" && werte[.hoehe] == "60 cm" && werte[.abstand] == "30 cm" && werte[.winterhaerte] != nil)
    #expect(angaben.allSatisfy { !$0.beleg.isEmpty })
}

@Test func artikelLiefertNurVerlaesslicheFelder() {
    let artikel = Pflanzenartikel(titel: "Musterkresse", stand: 1, text: """
        Die Musterkresse (Exemplum majus) gehört zur Familie der Kreuzblütler (Brassicaceae).
        Sie ist eine einjährige krautige Pflanze und erreicht Wuchshöhen von 30 bis 80 Zentimetern. Die Blütezeit reicht von Juli bis Oktober.
        In Nordamerika reicht die Blütezeit von März bis April. Die Aussaat erfolgt im Mai.
        """)
    let angaben = Angabenleser.lesen(artikel, treffer: Pflanzentreffer(titel: "Musterkresse", botanisch: "Exemplum majus", wikidata: "Q0"))
    #expect(angaben.map(\.feld) == [.botanisch, .familie, .lebensdauer, .hoehe, .bluete])
    #expect(angaben.map(\.wert) == ["Exemplum majus", "Kreuzblütler (Brassicaceae)", "einjährig", "30 bis 80 cm", "Juli bis Oktober"])
}

// MARK: - Markdown

private let markdownBeispiel = """
# Kapuzinerkresse
- Botanischer Name: Tropaeolum majus
- Höhe: 30 bis 300 cm
- Blütezeit: Juli bis Oktober
- Lieblingsfarbe: Orange

# Tomate
* **Pflanzabstand:** 60 cm
* **Höhe:** 200 cm

# Nur eine Überschrift
Text ohne Angaben.
"""

@Test func markdownLesen() throws {
    let pflanzen = Angabenleser.markdown(markdownBeispiel, dateiname: "Garten")
    #expect(pflanzen.map(\.steckbrief.name) == ["Kapuzinerkresse", "Tomate"])
    let kresse = try #require(pflanzen.first?.steckbrief)
    #expect((kresse.botanisch, kresse.hoeheVon, kresse.hoeheBis) == ("Tropaeolum majus", 30, 300))
    #expect(kresse.bluete == Monatsspanne(von: 7, bis: 10))
    #expect(pflanzen[0].nichtErkannt == ["Lieblingsfarbe: Orange"])
    #expect(pflanzen[1].steckbrief.abstand == "60 cm")
    // Ohne Überschrift zählt der Dateiname, Tabellen gehen auch.
    #expect(Angabenleser.markdown("| Angabe | Wert |\n|---|---|\n| Höhe | 40 cm |", dateiname: "Ringelblume").map(\.steckbrief.name) == ["Ringelblume"])
    #expect(Angabenleser.markdown("Nur Text.", dateiname: "x").isEmpty)
}

@Test func markdownHinUndZurueck() throws {
    for s in Bibliothek.mitgeliefert {
        let zurueck = try #require(Angabenleser.markdown(Angabenleser.markdown(s), dateiname: "x").first)
        #expect(zurueck.nichtErkannt.isEmpty && zurueck.steckbrief.name == s.name)
        for feld in Steckbrieffeld.allCases { #expect(Angabenleser.wert(feld, in: zurueck.steckbrief) == Angabenleser.wert(feld, in: s), "\(s.name) \(feld)") }
    }
}

@Test func importUeberschreibtNichtsOhneWahl() throws {
    let bibliothek = Bibliothek(eigene: [])
    var vorschau = Importvorschau(pflanzen: Angabenleser.markdown(markdownBeispiel, dateiname: ""), bibliothek: bibliothek)
    #expect(vorschau.ergebnis.map(\.name) == ["Kapuzinerkresse"])          // Tomate gibt es schon
    let tomate = vorschau.pflanzen[1], original = try #require(bibliothek.finde("Tomate"))
    vorschau.wahl[tomate.id] = .ergaenzen
    var neu = try #require(vorschau.ergebnis.last)
    #expect(neu.id == original.id && neu.abstand == "60 cm" && neu.botanisch == original.botanisch)
    vorschau.wahl[tomate.id] = .ersetzen
    neu = try #require(vorschau.ergebnis.last)
    #expect(neu.hoeheBis == 200 && neu.gruppe == .gemuese && neu.weitereNamen == original.weitereNamen)
}

// MARK: - Bestand

@MainActor @Test func zuUndAbgaengeBuchen() throws {
    let dienst = neuerDienst()
    let salat = try pflanze("Salat", 3, in: dienst)
    var zugang = BewegungEntwurf(zugang: true)
    (zugang.menge, zugang.art, zugang.notiz) = ("4", .gezogen, " aus eigener Saat ")
    try dienst.buchen(zugang, bei: salat)
    #expect((salat.anzahl, salat.anfangsbestand) == (7, 3))
    #expect(salat.verlauf.first?.notiz == "aus eigener Saat")

    var abgang = BewegungEntwurf(zugang: false)
    for falsch in ["8", "0", "-1", "", "1,5"] {
        abgang.menge = falsch
        #expect(abgang.aenderung(bestand: 7) == nil)
        #expect(throws: GartenDienst.Bestandsfehler.self) { try dienst.buchen(abgang, bei: salat) }
    }
    (abgang.menge, abgang.art) = ("7", .geerntet)
    try dienst.buchen(abgang, bei: salat)
    #expect(salat.anzahl == 0 && salat.pflanzenStatus == .abgeerntet)
    #expect(PflanzeEntwurf(salat).gueltig)                                // 0 Stück sind erlaubt, solange sie nicht mehr wächst

    try dienst.zuruecknehmen(try #require(salat.verlauf.first))
    #expect(salat.anzahl == 7 && salat.pflanzenStatus == .aktiv && salat.verlauf.count == 1)
}

@MainActor @Test func geaenderteAnzahlStehtImVerlauf() throws {
    let dienst = neuerDienst()
    let rose = try pflanze("Rose", 2, in: dienst)
    #expect(rose.verlauf.isEmpty)
    var e = PflanzeEntwurf(rose)
    e.notiz = "am Zaun"
    try dienst.sichern(e, in: rose)
    #expect(rose.verlauf.isEmpty)
    e.anzahl = "5"
    try dienst.sichern(e, in: rose)
    #expect(rose.verlauf.map(\.bewegungsart) == [.korrektur] && rose.verlauf.first?.menge == 3 && rose.anfangsbestand == 2)
}

@MainActor @Test func pflanzeLoeschenNimmtVerlaufUndFotosMit() throws {
    let dienst = neuerDienst()
    let rose = try pflanze("Rose", 2, in: dienst)
    try dienst.buchen(BewegungEntwurf(zugang: true), bei: rose)
    try dienst.fotosHinzufuegen([.init(daten: Data([1]), aufgenommenAm: nil)], zu: rose)
    try dienst.loeschen(rose)
    #expect(try dienst.kontext.fetchCount(FetchDescriptor<Bestandsbewegung>()) == 0)
    #expect(try dienst.kontext.fetchCount(FetchDescriptor<Pflanzenfoto>()) == 0)
}

// MARK: - Fotos

@Test func fotoWirdKleinerUndVerliertDenOrt() throws {
    let flaeche = try #require(CGContext(data: nil, width: 2400, height: 1200, bitsPerComponent: 8, bytesPerRow: 0,
                                         space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
    let daten = NSMutableData()
    let ziel = try #require(CGImageDestinationCreateWithData(daten, UTType.jpeg.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(ziel, try #require(flaeche.makeImage()), [
        kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 52.0, kCGImagePropertyGPSLatitudeRef: "N"],
        kCGImagePropertyExifDictionary: [kCGImagePropertyExifDateTimeOriginal: "2026:05:03 10:00:00"]
    ] as CFDictionary)
    #expect(CGImageDestinationFinalize(ziel))
    func angaben(_ d: Data) -> [CFString: Any] {
        CGImageSourceCreateWithData(d as CFData, nil).flatMap { CGImageSourceCopyPropertiesAtIndex($0, 0, nil) as? [CFString: Any] } ?? [:]
    }
    #expect(angaben(daten as Data)[kCGImagePropertyGPSDictionary] != nil)

    let foto = try #require(Fotowerkzeug.verkleinern(daten as Data))
    let danach = angaben(foto.daten)
    #expect(danach[kCGImagePropertyGPSDictionary] == nil)
    #expect((danach[kCGImagePropertyPixelWidth] as? Int, danach[kCGImagePropertyPixelHeight] as? Int) == (1600, 800))
    let tag = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: try #require(foto.aufgenommenAm))
    #expect((tag.year, tag.month, tag.day) == (2026, 5, 3))
    #expect(Fotowerkzeug.verkleinern(Data("kein Bild".utf8)) == nil)
}

// MARK: - Wunschliste

@MainActor @Test func wunschWirdErstMitUebernahmeZumBestand() throws {
    let dienst = neuerDienst()
    var beetEntwurf = BeetEntwurf()
    beetEntwurf.name = "Beerenbeet"
    let beet = try dienst.sichern(beetEntwurf)
    var e = WunschEntwurf(try #require(Bibliothek(eigene: []).finde("Himbeere")))
    (e.anzahl, e.beet, e.sorte) = ("2", beet.kennung, "Muster")
    let wunsch = try dienst.sichern(e)
    #expect(try dienst.pflanzen().isEmpty)
    #expect(wunsch.beschreibung == "Muster · 2 Stück")

    let himbeere = try dienst.sichern(PflanzeEntwurf(wunsch, beete: dienst.beete()), erfuellt: wunsch)
    #expect(try dienst.wuensche().isEmpty)
    #expect(himbeere.anzahl == 2 && himbeere.beet == beet && himbeere.steckbrief(in: Bibliothek(eigene: []))?.name == "Himbeere")
}

// MARK: - Sicherung

@MainActor @Test func sicherungMitBestandFotosWuenschenUndSteckbriefen() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    let rose = try pflanze("Rose", 2, in: quelle)
    var e = PflanzeEntwurf(rose)
    e.steckbrief = "eigen"
    try quelle.sichern(e, in: rose)
    try quelle.buchen(BewegungEntwurf(zugang: true), bei: rose)
    try quelle.fotosHinzufuegen([.init(daten: Data([1, 2, 3]), aufgenommenAm: Date(timeIntervalSince1970: 1_778_000_000))], zu: rose)
    var wunsch = WunschEntwurf()
    wunsch.name = "Flieder"
    try quelle.sichern(wunsch)
    var eigen = Steckbrief(id: "eigen", name: "Strauchrose")
    (eigen.abstand, eigen.bluete) = ("80 cm", Monatsspanne(von: 6, bis: 9))
    try quelle.sichern([eigen])

    let daten = try GartenSicherung.exportieren(quelle.kontext)
    for _ in 1...2 { try GartenSicherung.wiederherstellen(daten, datenVersion: 4, in: ziel.kontext) }     // ersetzt, verdoppelt nicht
    let kopie = try #require(ziel.pflanzen().first)
    #expect(kopie.anzahl == 3 && kopie.anfangsbestand == 2 && kopie.bilder.first?.bild == Data([1, 2, 3]))
    #expect(try ziel.wuensche().map(\.name) == ["Flieder"])
    #expect(kopie.steckbrief(in: Bibliothek(eigene: try ziel.eigeneSteckbriefe())) == eigen)

    try ziel.allesLoeschen()
    #expect(try GartenSicherung.inhalt(ziel.kontext).fotos?.isEmpty == true)
    #expect(try ziel.eigeneSteckbriefe().isEmpty && ziel.wuensche().isEmpty)
}
