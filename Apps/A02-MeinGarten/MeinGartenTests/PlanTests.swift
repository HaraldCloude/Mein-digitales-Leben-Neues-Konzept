// Logik-Tests für Gartenplan und Pflanzplan, Etappe MG10. Eingaben sind erfunden.

import CoreGraphics
import Foundation
import SwiftData
import Testing
@testable import MeinGarten

@MainActor private func neuerDienst() -> GartenDienst {
    GartenDienst(kontext: ModelContext(Speicher.erstellen(nurImArbeitsspeicher: true).speicher))
}

@MainActor private func garten(_ name: String = "Testgarten", plan: (String, String)? = ("20", "10"), in dienst: GartenDienst) throws -> Garten {
    var e = GartenEntwurf()
    e.name = name
    let g = try dienst.sichern(e)
    if let plan {
        var p = PlanEntwurf()
        (p.breite, p.tiefe) = plan
        try dienst.sichern(p, in: g)
    }
    return g
}

@MainActor private func beet(_ name: String, _ groesse: String = "", in garten: Garten, _ dienst: GartenDienst) throws -> Beet {
    var e = BeetEntwurf(garten: garten.kennung)
    (e.name, e.groesse) = (name, groesse)
    return try dienst.sichern(e)
}

private func objekt(_ art: String, _ x: Double, _ y: Double, _ b: Double, _ t: Double, beet: UUID? = nil) -> Planwerte {
    var w = Planwerte(Objektart.mit(art), bei: Planpunkt(x, y))
    (w.umriss.breite, w.umriss.tiefe, w.beet) = (b, t, beet)
    return w
}

private func nah(_ a: Double, _ b: Double, _ spiel: Double = 0.01) -> Bool { abs(a - b) <= spiel }

// MARK: - Geometrie

@Test func flaechenUndUmfang() {
    let r = Umriss(form: .rechteck, x: 5, y: 5, breite: 2, tiefe: 3, drehung: 30)
    #expect(nah(r.flaeche, 6) && nah(Geometrie.flaeche(r.pfad), 6) && r.umfang == 10)          // Drehen ändert die Fläche nicht
    let k = Umriss(form: .ellipse, breite: 2, tiefe: 2)
    #expect(nah(k.flaeche, .pi) && nah(Geometrie.flaeche(k.pfad), .pi) && nah(k.umfang, 2 * .pi))
    let l = Umriss.gezeichnet([Planpunkt(1, 1), Planpunkt(5, 1), Planpunkt(5, 4), Planpunkt(3, 4), Planpunkt(3, 2), Planpunkt(1, 2)], als: .polygon)
    #expect(nah(l.flaeche, 8) && l.breite == 4 && l.tiefe == 3 && l.x == 3 && l.punkteImPlan[0] == Planpunkt(1, 1))
    let weg = Umriss.gezeichnet([Planpunkt(0, 0), Planpunkt(3, 4)], als: .linie, dicke: 1)
    #expect(nah(weg.umfang, 5) && nah(weg.flaeche, 5) && weg.masse == "5 m lang")
}

@Test func lochUndUeberlappungZaehlenRichtig() throws {
    let ring = CGMutablePath()
    ring.addRect(CGRect(x: 0, y: 0, width: 4, height: 4))
    let aussen = CGPath(rect: CGRect(x: 0, y: 0, width: 4, height: 4), transform: nil), loch = CGPath(rect: CGRect(x: 1, y: 1, width: 2, height: 2), transform: nil)
    #expect(nah(Geometrie.flaeche(aussen.subtracting(loch)), 12))
    let v = try #require(Geometrie.vereinigung([aussen, CGPath(rect: CGRect(x: 2, y: 0, width: 4, height: 4), transform: nil)]))
    #expect(nah(Geometrie.flaeche(v), 24))
    #expect(Geometrie.vereinigung([]) == nil)
}

@Test func kreuzendeSeitenFallenAuf() {
    #expect(Geometrie.kreuztSich([Planpunkt(0, 0), Planpunkt(2, 2), Planpunkt(2, 0), Planpunkt(0, 2)]))
    #expect(!Geometrie.kreuztSich([Planpunkt(0, 0), Planpunkt(2, 0), Planpunkt(2, 2), Planpunkt(0, 2)]))
    #expect(!Geometrie.kreuztSich([Planpunkt(0, 0), Planpunkt(2, 0), Planpunkt(1, 2)]))
}

@Test func verschiebenRastetEinUndBleibtImPlan() {
    let plan = CGSize(width: 10, height: 10)
    let u = Umriss(x: 1, y: 1, breite: 1, tiefe: 1)
    let neu = u.verschoben(um: 0.3, 0.6, raster: 0.25, in: plan)
    #expect(nah(neu.rahmen.minX, 0.75) && nah(neu.rahmen.minY, 1))
    #expect(nah(u.verschoben(um: 0.3, 0, raster: nil, in: plan).x, 1.3))
    let weit = u.verschoben(um: 100, -100, raster: 0.25, in: plan)
    #expect(weit.x == 10 && weit.y == 0)
    // Gedreht rastet der sichtbare Rand ein, nicht die Mitte.
    let schraeg = Umriss(x: 5, y: 5, breite: 2, tiefe: 1, drehung: 45).verschoben(um: 0.1, 0.1, raster: 0.25, in: plan).rahmen
    #expect(nah((schraeg.minX / 0.25).rounded() * 0.25, schraeg.minX, 0.0001))
}

@Test func zoomAendertKeineMasse() {
    let welt = CGSize(width: 20, height: 10), flaeche = CGSize(width: 440, height: 400)
    let a = Abbildung(welt: welt, flaeche: flaeche, ausschnitt: Ausschnitt())
    #expect(a.massstab == 20 && a.leiste == 5)
    let gezoomt = Ausschnitt().gezoomt(4, um: CGPoint(x: 50, y: 20))
    let b = Abbildung(welt: welt, flaeche: flaeche, ausschnitt: gezoomt)
    #expect(b.massstab == 80 && b.leiste == 1)
    // Der Punkt unter den Fingern bleibt stehen.
    let finger = CGPoint(x: 270, y: 220)
    #expect(a.welt(finger).abstand(zu: b.welt(finger)) < 0.0001)
    let p = Planpunkt(3, 4)
    #expect(b.welt(b.punkt(p)).abstand(zu: p) < 0.0001)
    #expect(gezoomt.gezoomt(0.01) == Ausschnitt() && Ausschnitt().gezoomt(1_000).zoom == Ausschnitt.stufen.upperBound)
}

@Test func planBleibtImBild() {
    let welt = CGSize(width: 20, height: 10), flaeche = CGSize(width: 440, height: 400)
    #expect(Ausschnitt(zoom: 1, verschiebung: CGSize(width: 300, height: 0)).begrenzt(welt: welt, flaeche: flaeche) == Ausschnitt())
    let weit = Ausschnitt(zoom: 4, verschiebung: CGSize(width: 9_000, height: -9_000)).begrenzt(welt: welt, flaeche: flaeche)
    #expect(weit.verschiebung == CGSize(width: (1_600 - 440) / 2 + 60, height: -((800 - 400) / 2 + 60)))
}

// MARK: - Bibliothek und Ebenen

@Test func bibliothekIstVollstaendig() {
    let alle = Objektart.alle
    #expect(alle.count == 64 && Set(alle.map(\.id)).count == 64 && Set(alle.map(\.name)).count == 64)
    #expect(Set(alle.map(\.gruppe)) == Set(Objektgruppe.allCases))
    #expect(alle.allSatisfy { $0.breite > 0 && $0.tiefe > 0 && nah(Planwerte($0, bei: Planpunkt(5, 5)).umriss.flaeche, $0.form == .ellipse ? .pi / 4 * $0.breite * $0.tiefe : $0.breite * $0.tiefe) })
    #expect(Objektart.mit("gibtesnicht") == .eigenes && Objektart.mit("teich").passt(zu: "TEICH") && !Objektart.mit("teich").passt(zu: "Haus"))
}

@MainActor @Test func ebenenOrdnenUndVerbergen() throws {
    let dienst = neuerDienst(), g = try garten(in: dienst)
    #expect(g.ebenen == Planebene.standard && g.ebenen.count == 14)
    var liste = g.ebenen
    liste.append(Planebene(id: "eigen1", name: "Beleuchtung"))
    liste.removeAll { $0.id == "technik" }                                            // als hätte eine ältere Version sie nicht gekannt
    try dienst.sichern(liste, in: g)
    #expect(g.ebenen.map(\.id).suffix(2) == ["eigen1", "technik"])

    var leuchte = objekt("leuchte", 1, 1, 0.25, 0.25)
    leuchte.ebene = "eigen1"
    let haus = objekt("haus", 5, 5, 4, 4), rasen = objekt("rasen", 5, 5, 8, 8)
    try dienst.anwenden(Aenderung(vorher: [], nachher: [leuchte, haus, rasen]), in: g)
    #expect(g.planwerte.map(\.art) == ["rasen", "haus", "leuchte"])                   // von unten nach oben
    try dienst.ebeneLoeschen(try #require(g.ebenen.first { $0.id == "eigen1" }), in: g)
    #expect(!g.ebenen.contains { $0.id == "eigen1" } && g.planwerte.first { $0.art == "leuchte" }?.ebene == "technik")
    try dienst.ebeneLoeschen(Planebene(id: "beete"), in: g)                           // mitgelieferte bleiben
    #expect(g.ebenen.contains { $0.id == "beete" })
}

// MARK: - Ändern und zurücknehmen

@MainActor @Test func rueckgaengigUndWiederholen() throws {
    let dienst = neuerDienst(), g = try garten(in: dienst), b = try beet("Beet A", in: g, dienst)
    var verlauf = Planverlauf<Planwerte>()
    func tun(_ a: Aenderung<Planwerte>) throws { try dienst.anwenden(a, in: g); verlauf.merken(a) }
    func schritt(_ welcher: (inout Planverlauf<Planwerte>) -> Aenderung<Planwerte>?) throws {
        let a = welcher(&verlauf)
        try dienst.anwenden(try #require(a), in: g)
    }
    let eins = objekt("gemuesebeet", 2, 2, 1, 2, beet: b.kennung)
    try tun(Aenderung(vorher: [], nachher: [eins]))
    var zwei = eins
    zwei.umriss.x = 4
    try tun(Aenderung(vorher: [eins], nachher: [zwei]))
    try tun(Aenderung(vorher: [zwei], nachher: [zwei]))                               // keine Änderung, kein Schritt
    #expect(verlauf.getan.count == 2 && b.planobjekt?.werte.umriss.x == 4)
    try tun(Aenderung(vorher: [zwei], nachher: []))
    #expect(g.planwerte.isEmpty && b.planobjekt == nil)

    try schritt { $0.zurueck() }                        // gelöschtes Beet ist wieder verknüpft
    #expect(b.planobjekt?.werte.umriss.x == 4)
    // Inzwischen woanders eingefügt: bleibt beim Zurücknehmen erhalten.
    try dienst.anwenden(Aenderung(vorher: [], nachher: [objekt("haus", 5, 5, 2, 2)]), in: g)
    try schritt { $0.zurueck() }
    #expect(b.planobjekt?.werte.umriss.x == 2 && g.planwerte.count == 2)
    try schritt { $0.wiederholen() }
    #expect(b.planobjekt?.werte.umriss.x == 4 && verlauf.zurueckgenommen.count == 1)
    verlauf.merken(Aenderung(vorher: [zwei], nachher: [eins]))
    #expect(verlauf.zurueckgenommen.isEmpty)
}

@MainActor @Test func beetStehtNurEinmalImPlan() throws {
    let dienst = neuerDienst(), g = try garten(in: dienst), b = try beet("Beet A", in: g, dienst)
    try dienst.anwenden(Aenderung(vorher: [], nachher: [objekt("gemuesebeet", 2, 2, 1, 2, beet: b.kennung)]), in: g)
    try dienst.anwenden(Aenderung(vorher: [], nachher: [objekt("gemuesebeet", 6, 2, 1, 2, beet: b.kennung)]), in: g)
    #expect(b.planobjekte?.count == 1 && g.planwerte.filter { $0.beet != nil }.count == 1)
    #expect(throws: (any Error).self) { try dienst.masseEintragen(Umriss(), herkunft: .gemessen, fuer: b) }
    #expect(g.planwerte.first { $0.beet != nil }?.bezeichnung == "Beet A")
    try dienst.archivieren(b, true)
    #expect(g.planwerte.count == 1)                                                    // im Archiv nicht zu sehen
    try dienst.archivieren(b, false)
    #expect(g.planwerte.count == 2)
}

@Test func formularAendertNurWasNeuIst() throws {
    var w = objekt("rasen", 3.333, 4.444, 2.005, 3)
    w.umriss.drehung = 12.345
    #expect(ObjektEntwurf(w).werte() == w)                                             // gerundete Anzeige ändert nichts
    var e = ObjektEntwurf(w)
    (e.name, e.breite, e.links) = (" Spielwiese ", "4", "1,5")
    let neu = try #require(e.werte())
    #expect(neu.name == "Spielwiese" && neu.umriss.breite == 4 && nah(neu.umriss.rahmen.minX, 1.5, 0.0001) && neu.umriss.drehung == 12.345)
    e.breite = "0"
    #expect(!e.gueltig && e.werte() == nil)

    var weg = ObjektEntwurf(Planwerte(Objektart.mit("weg"), bei: Planpunkt(5, 5)))
    #expect(weg.tiefe == "4" && weg.breite == "1")
    (weg.tiefe, weg.breite) = ("6", "0,8")
    let lang = try #require(weg.werte())
    #expect(nah(lang.umriss.umfang, 6) && lang.umriss.breite == 0.8 && lang.umriss.x == 5)
    var eck = Planwerte(Objektart.mit("rasen"), bei: Planpunkt(0, 0))
    eck.umriss = .gezeichnet([Planpunkt(0, 0), Planpunkt(2, 0), Planpunkt(0, 2)], als: .polygon)
    var ee = ObjektEntwurf(eck)
    ee.breite = "4"
    #expect(nah(try #require(ee.werte()).umriss.flaeche, 4))                            // Umriss wächst mit
}

// MARK: - Flächenübersicht

@Test func bilanzZaehltNichtsDoppelt() {
    let plan = CGSize(width: 20, height: 10)
    var baum = objekt("laubbaum", 5, 5, 4, 4)
    baum.name = "Linde"
    let b = Flaechenbilanz([objekt("rasen", 5, 5, 10, 10), objekt("gemuesebeet", 2, 2, 2, 2), objekt("haus", 20, 5, 4, 4), baum], plan: plan)
    #expect(!b.mitGrenze && nah(b.gesamt, 200) && nah(b.belegt, 108) && nah(b.frei, 92) && nah(b.ueberlappt, 4))
    #expect(b.zeilen.map(\.art) == [.gebaeude, .beete, .gruen] && nah(b.zeilen[0].flaeche, 8))   // nur was im Plan liegt
    let g = Flaechenbilanz([objekt("grundstueck", 5, 5, 10, 10), objekt("rasen", 10, 5, 4, 4)], plan: plan)
    #expect(g.mitGrenze && nah(g.gesamt, 100) && nah(g.belegt, 8))
    let leer = Flaechenbilanz([], plan: plan)
    #expect(leer.zeilen.isEmpty && leer.belegt == 0 && leer.frei == 200)
    #expect(!Flaechenbilanz.weichtAb(100.5, 100) && Flaechenbilanz.weichtAb(3, 2.5) && !Flaechenbilanz.weichtAb(3, nil))
}

@MainActor @Test func groesseNurAufWunsch() throws {
    let dienst = neuerDienst(), g = try garten(in: dienst), b = try beet("Beet", "2", in: g, dienst)
    try dienst.anwenden(Aenderung(vorher: [], nachher: [objekt("gemuesebeet", 2, 2, 1.5, 2, beet: b.kennung)]), in: g)
    #expect(b.groesse == 2)
    try dienst.groesseUebernehmen(3.0000001, fuer: b)
    #expect(b.groesse == 3)
    let v = BeetmassEntwurf.vorschlag(groesse: 2.4), klein = BeetmassEntwurf.vorschlag(groesse: 0.25), leer = BeetmassEntwurf.vorschlag(groesse: nil)
    #expect(v.breite == 1.2 && v.tiefe == 2 && klein.breite == 0.5 && klein.tiefe == 0.5 && leer.flaeche > 0)
}

// MARK: - Beete und Gärten löschen, kopieren, umziehen

@MainActor @Test func zeichnungBleibtOhneBeet() throws {
    let dienst = neuerDienst(), g = try garten(in: dienst), b = try beet("Altes Beet", in: g, dienst)
    try dienst.masseEintragen(Umriss(breite: 1, tiefe: 2), herkunft: .gemessen, fuer: b)
    try dienst.anwenden(Aenderung(vorher: [], nachher: [Pflanzwerte(name: "Salat", jahr: 2026, plaetze: [Planpunkt(0, 0)])]), in: b)
    try dienst.loeschen(b)
    #expect(g.planwerte.map(\.bezeichnung) == ["Altes Beet"] && g.planwerte[0].beet == nil)
    #expect(try dienst.pflanzgruppen().isEmpty)
    try dienst.loeschen(g)
    #expect(try dienst.planobjekte().isEmpty)
}

@MainActor @Test func planLoeschenLaesstPflanzplaene() throws {
    let dienst = neuerDienst(), g = try garten(in: dienst), b = try beet("Beet", in: g, dienst)
    try dienst.anwenden(Aenderung(vorher: [], nachher: [objekt("haus", 5, 5, 2, 2), objekt("gemuesebeet", 18, 9, 1, 2, beet: b.kennung)]), in: g)
    try dienst.planLoeschen(g)
    #expect(g.planGroesse == nil && g.planobjekte?.count == 1 && b.planobjekt?.werte.umriss.breite == 1)
    // Ein neuer, kleinerer Plan holt das Beet in den sichtbaren Teil.
    var p = PlanEntwurf()
    (p.breite, p.tiefe) = ("8", "6")
    try dienst.sichern(p, in: g)
    #expect(b.planobjekt?.werte.umriss.rahmen == CGRect(x: 0, y: 0, width: 1, height: 2))
}

@MainActor @Test func kopieUndUmzug() throws {
    let dienst = neuerDienst(), g = try garten(in: dienst), b = try beet("Beet", in: g, dienst), weg = try beet("Archiviert", in: g, dienst)
    try dienst.anwenden(Aenderung(vorher: [], nachher: [objekt("haus", 5, 5, 2, 2), objekt("gemuesebeet", 18, 9, 1, 2, beet: b.kennung),
                                                        objekt("gemuesebeet", 10, 9, 1, 2, beet: weg.kennung)]), in: g)
    try dienst.archivieren(weg, true)
    let kopie = try dienst.duplizieren(g)
    #expect(kopie.planGroesse == g.planGroesse && kopie.planobjekte?.count == 2 && g.planobjekte?.count == 3)
    let neuesBeet = try #require(kopie.beete?.first)
    #expect(neuesBeet.planobjekt?.werte.umriss.x == 18 && neuesBeet.planobjekt?.kennung != b.planobjekt?.kennung)

    let klein = try garten("Balkon", plan: ("3", "2"), in: dienst)
    var e = BeetEntwurf(b)
    e.garten = klein.kennung
    try dienst.sichern(e, in: b)
    #expect(klein.planwerte.count == 1 && g.planwerte.count == 1 && klein.planwerte[0].umriss.rahmen.minX == 0)
}

// MARK: - Pflanzplan

@Test func kapazitaetNachFormel() {
    #expect(Pflanzmuster.anzahl(laenge: 120, rand: 15, abstand: 30) == 4 && Pflanzmuster.anzahl(laenge: 30, rand: 15, abstand: 30) == 1)
    #expect(Pflanzmuster.anzahl(laenge: 29, rand: 15, abstand: 30) == 0 && Pflanzmuster.anzahl(laenge: 120, rand: 0, abstand: 0) == 0)
    #expect(Pflanzmuster.anzahl(laenge: 1.1 * 100, rand: 10, abstand: 10) == 10)        // glatte Maße ohne Rundungsfehler
    let beet = Umriss(breite: 1.2, tiefe: 2)
    var m = Pflanzmuster(pflanzabstand: 30, reihenabstand: 40, rand: 15)
    #expect(m.plaetze(in: beet).count == 4 * 5 && m.plaetze(in: beet)[0] == Planpunkt(-45, -85))
    m.laengs = true
    #expect(m.plaetze(in: beet).count == 6 * 3)
    m = Pflanzmuster(pflanzabstand: 30, reihenabstand: 30, rand: 15, versetzt: true)
    let versetzt = m.plaetze(in: beet)
    #expect(versetzt.count == 3 * 4 + 3 * 3 && versetzt[4] == Planpunkt(-30, -55))
    #expect(Pflanzmuster(pflanzabstand: 1, reihenabstand: 1, rand: 0).plaetze(in: beet).count == Pflanzmuster.hoechstens)
}

@Test func plaetzeLiegenImUmriss() {
    let kreis = Umriss(form: .ellipse, breite: 2, tiefe: 2)
    let p = Pflanzmuster(pflanzabstand: 20, reihenabstand: 20, rand: 20).plaetze(in: kreis)
    #expect(!p.isEmpty && p.count < 81 && p.allSatisfy { hypot($0.x, $0.y) <= 80.5 })
    let l = Umriss.gezeichnet([Planpunkt(0, 0), Planpunkt(2, 0), Planpunkt(2, 1), Planpunkt(1, 1), Planpunkt(1, 2), Planpunkt(0, 2)], als: .polygon)
    let q = Pflanzmuster(pflanzabstand: 25, reihenabstand: 25, rand: 10).plaetze(in: l)
    #expect(!q.isEmpty && !q.contains { $0.x > 0 && $0.y > 0 })                         // nichts in der fehlenden Ecke
}

@Test func belegtePlaetzeBleibenFrei() {
    let beet = Umriss(breite: 1.2, tiefe: 2)
    let m = Pflanzmuster(pflanzabstand: 30, reihenabstand: 30, rand: 15)
    let tomate = Pflanzwerte(name: "Tomate", abstand: 50, jahr: 2026, plaetze: m.freiePlaetze(in: beet, neben: [], hoechstens: 2))
    #expect(tomate.plaetze.count == 2)
    let frei = m.freiePlaetze(in: beet, neben: [tomate])
    #expect(frei.count == 24 - 2 - 3 - 0 && frei.allSatisfy { f in tomate.plaetze.allSatisfy { $0.abstand(zu: f) >= 39.5 } })
    let salat = Pflanzwerte(name: "Salat", abstand: 30, jahr: 2026, plaetze: frei)
    #expect(Pflanzpruefung([salat], in: beet).leer)
}

@Test func pruefungMeldetEngeUndUnbekanntes() throws {
    let beet = Umriss(breite: 1, tiefe: 1)
    let a = Pflanzwerte(name: "Salat", abstand: 30, jahr: 2026, plaetze: [Planpunkt(0, 0), Planpunkt(20, 0), Planpunkt(80, 0)])
    let b = Pflanzwerte(name: "Kohl", abstand: 50, jahr: 2026, plaetze: [Planpunkt(0, 30)])
    let c = Pflanzwerte(name: "Dill", jahr: 2026, plaetze: [Planpunkt(0, 1)])
    let p = Pflanzpruefung([a, b, c], in: beet)
    #expect(p.ausserhalb == ["Salat"] && p.ohneAbstand == ["Dill"] && p.zuEng.count == 2)
    let salat = try #require(p.zuEng.first { $0.a == $0.b })
    #expect(salat.stellen == 1 && salat.text == "Salat steht an einer Stelle zu eng: 20 statt 30 cm.")
    let kohl = try #require(p.zuEng.first { $0.b == "Kohl" })
    #expect(kohl.stellen == 2 && kohl.noetig == 40 && nah(kohl.abstand, 30))
}

@Test func mehrjaehrigesGiltWeiter() {
    let einjaehrig = Pflanzwerte(name: "Salat", jahr: 2026), staude = Pflanzwerte(name: "Rhabarber", jahr: 2026, mehrjaehrig: true)
    #expect(einjaehrig.gilt(2026) && !einjaehrig.gilt(2027) && staude.gilt(2030) && !staude.gilt(2025))
}

@Test func abstandAusSteckbrief() {
    func cm(_ text: String?) -> Double? {
        var s = Steckbrief(id: "x", name: "X", botanisch: "")
        s.abstand = text
        return s.abstandInCm
    }
    #expect(cm("30 cm") == 30 && cm("30–40 cm") == 40 && cm("25 x 30 cm") == 30 && cm("1,5 m") == 150 && cm("20 bis 25cm") == 25)
    #expect(cm(nil) == nil && cm("weit") == nil && cm("30") == nil && cm("30 cm, in der Reihe 10 cm") == nil)
}

@MainActor @Test func pflanzplanAendertKeinenBestand() throws {
    let dienst = neuerDienst(), g = try garten(plan: nil, in: dienst), b = try beet("Beet", in: g, dienst)
    let o = try dienst.masseEintragen(Umriss(breite: 1.2, tiefe: 2), herkunft: .gemessen, fuer: b)
    #expect(g.planGroesse == nil && o.werte.umriss.rahmen.minX == 0)                    // geht auch ohne Gartenplan
    var e = PflanzgruppeEntwurf()
    e.name = "Salat"
    #expect(!e.gueltig)                                                                // Reihen brauchen einen Abstand
    e.anordnung = .einzeln
    #expect(e.gueltig && e.plaetze(in: o.werte.umriss, neben: []) == [Planpunkt(0, 0)])
    (e.anordnung, e.abstand, e.anzahl) = (.reihen, "30", "5")
    let w = e.werte(jahr: 2026, plaetze: e.plaetze(in: o.werte.umriss, neben: []))
    try dienst.anwenden(Aenderung(vorher: [], nachher: [w]), in: b)
    #expect(b.pflanzwerte == [w] && w.plaetze.count == 5 && w.abstand == 30)
    #expect(try dienst.pflanzen().isEmpty && dienst.anbauten().isEmpty)
    var aendern = PflanzgruppeEntwurf(w)
    aendern.abstand = "25"
    let neu = aendern.werte(jahr: 2030, plaetze: [])
    #expect(neu.id == w.id && neu.plaetze == w.plaetze && neu.jahr == 2026 && neu.abstand == 25)
}

// MARK: - Sicherung

@MainActor @Test func sicherungMitPlaenen() throws {
    let quelle = neuerDienst(), ziel = neuerDienst()
    Beispielgarten.anlegen(in: quelle.kontext)
    let haus = try #require(try quelle.gaerten().first { $0.planGroesse != nil })
    try quelle.sichern(haus.ebenen + [Planebene(id: "eigen", name: "Licht", sichtbar: false)], in: haus)
    let daten = try GartenSicherung.exportieren(quelle.kontext)
    for _ in 1...2 { try GartenSicherung.wiederherstellen(daten, datenVersion: GartenSicherung.datenVersion, in: ziel.kontext) }
    let neu = try #require(try ziel.gaerten().first { $0.kennung == haus.kennung })
    #expect(neu.planGroesse == haus.planGroesse && neu.planNord == 20 && neu.ebenen == haus.ebenen)
    let nachId: ([Planwerte]) -> [Planwerte] = { $0.sorted { $0.id.uuidString < $1.id.uuidString } }
    #expect(nachId(neu.planwerte) == nachId(haus.planwerte) && neu.planwerte.count == 13)
    #expect(try ziel.pflanzgruppen().count == 3 && ziel.pflanzgruppen().allSatisfy { $0.beet?.name == "Hochbeet Süd" || $0.beet != nil })
    #expect(try ziel.planobjekte().filter { $0.beet != nil }.count == 2)

    // Eine Sicherung aus MG9 kennt keine Pläne.
    var alt = try #require(JSONSerialization.jsonObject(with: daten) as? [String: Any])
    alt["planobjekte"] = nil
    alt["pflanzgruppen"] = nil
    alt["gaerten"] = (alt["gaerten"] as? [[String: Any]])?.map { $0.filter { !$0.key.hasPrefix("plan") } }
    try GartenSicherung.wiederherstellen(JSONSerialization.data(withJSONObject: alt), datenVersion: 7, in: ziel.kontext)
    #expect(try ziel.planobjekte().isEmpty && ziel.pflanzgruppen().isEmpty && ziel.gaerten().allSatisfy { $0.planGroesse == nil })

    try quelle.allesLoeschen()
    #expect(try quelle.planobjekte().isEmpty && quelle.pflanzgruppen().isEmpty)
}

/// Datenmodell von MG9, soweit es sich mit MG10 ändert.
private enum StandMG9 {
    @Model final class Garten {
        var kennung: UUID = UUID()
        var name: String = ""
        @Relationship(deleteRule: .nullify, inverse: \Beet.garten) var beete: [Beet]?
        init() {}
    }

    @Model final class Beet {
        var kennung: UUID = UUID()
        var name: String = ""
        var garten: Garten?
        init() {}
    }
}

@MainActor @Test func datenAusMG9BleibenErhalten() throws {
    let ordner = FileManager.default.temporaryDirectory.appending(path: "GartenMG9-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: ordner) }
    let datei = ordner.appending(path: "Test.store")
    do {
        let schema = Schema([StandMG9.Garten.self, StandMG9.Beet.self], version: Schema.Version(1, 0, 0))
        let kontext = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: datei, cloudKitDatabase: .none)))
        let g = StandMG9.Garten(), b = StandMG9.Beet()
        kontext.insert(g); kontext.insert(b)
        (g.name, b.name, b.garten) = ("Alter Garten", "Altes Beet", g)
        try kontext.save()
    }
    let schema = Schema(versionedSchema: Speicher.EigeneDatenV1.self)
    let dienst = GartenDienst(kontext: ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: datei, cloudKitDatabase: .none))))
    let g = try #require(dienst.gaerten().first), b = try #require(g.beete?.first)
    #expect(g.name == "Alter Garten" && b.name == "Altes Beet" && g.planGroesse == nil && g.ebenen == Planebene.standard && b.pflanzwerte.isEmpty)
    try dienst.masseEintragen(Umriss(breite: 1, tiefe: 2), herkunft: .gemessen, fuer: b)
    #expect(b.planobjekt != nil)
}
